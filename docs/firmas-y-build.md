# Firmas en el build de la ISO

Cómo hacer que la ISO se construya con **verificación de firmas real**
cuando el contenedor no tiene TTY.

> Contexto: `pacman` fallaba con `missing required signature` sobre
> ~139 de 230 paquetes. No era un bug de pacman 7.1: era el
> `pacman.conf` del profile. Este documento explica el diagnóstico y el
> patrón que usan Arch, CachyOS y Manjaro.

## El síntoma

```
error: python-xlib: missing required signature
:: File /var/cache/pacman/pkg/python-xlib-0.33-7-any.pkg.tar.zst is corrupted
   (invalid or corrupted package (PGP signature)).
error: failed to commit transaction (invalid or corrupted package (PGP signature))
```

Confuso, porque:

- `gpg --verify` sobre **cada** `.sig` decía `Good signature`
- el keyring tenía las claves de Arch, CachyOS y b3l0w
- `pacman -Sw` (una transacción por paquete) **funcionaba**

El foro de Arch aclara el mensaje: *"missing required signature"* significa
**falta el archivo `.sig`**, no *"la clave no es de confianza"*. pacman no
estaba asociando el `.sig` en la transacción masiva.

## Causa 1 — el `pacman.conf` (comparado con las distros upstream)

| | Arch (`archlinux/archiso`, `configs/releng/`) | CachyOS (`CachyOS-Live-ISO`) | Manjaro (`manjaro-iso-action`) | ❌ antes | ✅ ahora |
|---|---|---|---|---|---|
| `ParallelDownloads` | 5 | 10 | 4 | **`1`** | **10** |
| `DownloadUser` | — | comentado | — | **`alpm`** | **comentado** |
| `DisableSandbox` | — | activo | — | **comentado** | **activo** |
| `SigLevel` | `Required DatabaseOptional` | `Required DatabaseOptional` | `Required` | `Required` | `Required` |

Las tres combinaban **descargas en paralelo + sin sandbox de usuario**.
Con `ParallelDownloads = 1` + `DownloadUser = alpm` + sandbox activo en un
contenedor sin TTY, el sandbox baja los paquetes con un usuario sin
permisos y las firmas se pierden en la transacción.

## Causa 2 — `pacman-key --populate` cuelga en un contenedor

`populate` no solo importa: lee `/usr/bin/pacman-key` y después de importar
el `.gpg` hace:

```
populate → lsign_keys → gpg --lsign-key <fingerprint>
```

`--lsign-key` firma localmente la clave y para eso necesita la **parte
privada** de la master key y su **passphrase**. En el contenedor:

- no hay TTY → el `gpg-agent` queda esperando un pinentry que nunca llega
- el comando **se cuelga** (medido: >4 min sin salir)
- después, todas las verificaciones fallan con
  `GPGME error: Inappropriate ioctl for device` en cascada

CachyOS y Manjaro **sí** usan `--lsign-key`, pero porque reciben la clave
del keyserver (`--recv-key`), que trae la parte pública completa y
verificable. No es lo mismo que tener un `.gpg` local.

### Solución: importar con gpg directo, ownertrust ultimate

```bash
gpg --quiet --import b3l0w.gpg
echo '9AE2C00AD3A9A64706A4335CC6E1D74A07833042:6:' | gpg --quiet --import-ownertrust
```

El `6` es *ultimate* en el formato de ownertrust de gpg. Marca la clave
como confiada **sin** necesidad de firmarla: mismo efecto que `populate`,
sin el `lsign` que cuelga.

El archivo `-trusted` (formato `FINGERPRINT:4:`) es el mecanismo oficial de
Arch para repos de terceros, pero `:4:` (marginal) no basta sin cadena de
confianza: hay que usar `:6:`.

## El patrón final del build

```bash
# 1. keyring
pacman-key --init
pacman-key --populate archlinux
install -Dm644 cachyos.gpg     /usr/share/pacman/keyrings/cachyos.gpg
install -Dm644 cachyos-trusted /usr/share/pacman/keyrings/cachyos-trusted
pacman-key --populate cachyos
gpg --quiet --import b3l0w.gpg
echo '<FPR>:6:' | gpg --quiet --import-ownertrust

# 2. descargar (una transacción por paquete: nunca es masiva)
pacman -Sy --config profile/pacman.conf      # las DBs del PROFILE, no las del contenedor
for p in $(grep -v '^#' profile/packages.x86_64 | grep -v '^$'); do
	pacman -Sw --noconfirm --config profile/pacman.conf "$p"
done

# 3. verificar CADA firma con gpg — el build aborta si algo falla
for sig in /var/cache/pacman/pkg/*.sig; do
	pkg="${sig%.sig}"
	gpg --verify "$sig" "$pkg" || { echo "FIRMA INVALIDA: $pkg"; exit 1; }
done

# 4. construir
mkarchiso -v -C pacman-build.conf -w work -o out profile/
```

Resultado del último build: **1024 firmas verificadas, 0 malas**.

El `pacman-build.conf` apaga la verificación **de pacman** solo para la
fase 4 (instalar desde el cache ya verificado). El sistema **instalado**
conserva `SigLevel = Required`: lo aporta el paquete `filesystem` del
target, no ese conf.

## Bugs del profile que se encontraron en el camino

| # | Bug | Impacto |
|---|---|---|
| 1 | `ParallelDownloads = 1` | firmas perdidas en transacción masiva |
| 2 | `DownloadUser = alpm` + sandbox | ídem |
| 3 | `post_install` como **función** en `b3l0w-keyring` | `.INSTALL` vacío → la clave nunca se importaba |
| 4 | `[cachyos] SigLevel = Optional TrustAll` en `airootfs/etc/pacman.conf` | **el sistema instalado no verificaba firmas de CachyOS** |
| 5 | `cachyos-mirrorlist` inexistente en `airootfs` | repos de CachyOS rotos en el target |
| 6 | `cachyos-v3-mirrorlist` inexistente | ídem |
| 7 | faltaba `pacman -Sy --config profile/pacman.conf` | DBs vacías → `pacman -Sw` fallaba |
| 8 | `pacman-key --populate b3l0w` colgaba el agente | verificación rota |

### Sobre el bug #3

`makepkg` solo genera el `.INSTALL` a partir de la forma **array**:

```bash
post_install=(          # ✅ genera .INSTALL
	pacman-key --populate b3l0w
)

post_install() {       # ❌ .INSTALL sale VACÍO
	pacman-key --populate b3l0w
}
```

El `.INSTALL` vacío es **silencioso**: el paquete se instala bien, la clave
nunca se importa, y el síntoma aparece mucho después como `missing
required signature`. Verificalo siempre:

```bash
bsdtar -xOf <paquete>.pkg.tar.zst .INSTALL
```

### Sobre el bug #4

`SigLevel = Optional TrustAll` en un repo del `airootfs/etc/pacman.conf`
(es decir, el conf del **sistema instalado**) desactiva la verificación de
firmas de esa distro sin que nada lo marque. El `profile/pacman.conf` (el
del live) puede ser más permisivo; el del target no.

## Repos `x86_64_v3`

`cachyos-v3`, `cachyos-extra-v3` y `cachyos-core-v3` sirven paquetes con
`Architecture = x86_64_v3`. pacman **no los puede instalar** en un build
genérico:

```
error: package alacritty-0.17.0-1.2-x86_64_v3 does not have a valid architecture
```

Por eso los repos v3 están **solo en el `airootfs`** (el target, que se
instala en hardware moderno) y **no** en el `profile/pacman.conf` (el
live, que tiene que ser genérico `x86_64`). El live usa la versión
`x86_64` de `[extra]`.

## Cómo lo hacen las distros

### Arch (`archlinux/archiso`)

```
configs/releng/pacman.conf:
  ParallelDownloads = 5
  SigLevel = Required DatabaseOptional
  (sin DownloadUser, sin DisableSandbox)
```

Instalador: **`archinstall`** (propio, Python) + `arch-install-scripts`, no
Calamares. El profile **no** trae `/etc/calamares`.

### CachyOS (`CachyOS/CachyOS-Live-ISO`)

```yaml
container: { image: archlinux:base-devel, options: --privileged }
- pacman-key --init
- pacman-key --recv-keys F3B607488DB35A47 --keyserver keyserver.ubuntu.com
- pacman-key --lsign-key F3B607488DB35A47
- pacman -Syu --noconfirm archiso cachyos-keyring mkinitcpio-archiso squashfs-tools grub
- useradd builder -m
- sudo -H -E -u builder ./buildiso.sh     # build como usuario, NO root
```

Su `archiso/pacman.conf`: `ParallelDownloads = 10`, `DownloadUser`
comentado, `DisableSandbox` activo.

Instalador: Calamares, y el **paquete** provee `/etc/calamares` — el
profile no debe duplicar ese árbol (si lo hace: `netinstall.yaml exists in
filesystem`).

### Manjaro (`manjaro/manjaro-iso-action`)

```yaml
- install-keyrings:
    wget manjaro.gpg manjaro-revoked manjaro-trusted → /usr/share/pacman/keyrings/
    wget archlinux-keyring → extraer usr/share/pacman/keyrings/*
    pacman-key --init
    pacman-key --populate archlinux manjaro
    for gpg_key in ${{ inputs.additional-trusted-gpg }}:
      pacman-key --recv-key $gpg_key
      pacman-key --lsign-key $gpg_key
- image-build: sudo buildiso -p $EDITION -b $BRANCH -k $KERNEL
```

Su conf: `ParallelDownloads = 4`, `SigLevel = PackageRequired` por repo.

### Dotfiles

**Ninguna distro upstream distribuye dotfiles.** Arch usa `/etc/skel/`;
Manjaro y CachyOS instalan el sistema y listo. El merge 3-way de
`b3l0w sync` (hashes base/local/remote, `.new` sin sobrescritura
silenciosa) es más ambitious que cualquier upstream — no hay patrón que
copiar, y no hace falta.

## Referencias

- `archlinux/archiso` — `configs/releng/`
- `CachyOS/CachyOS-Live-ISO` — `.github/workflows/build.yml`
- `manjaro/manjaro-iso-action` — `action.yml`
- Skill `archiso-image-build` — §6b, §6c, §6d
