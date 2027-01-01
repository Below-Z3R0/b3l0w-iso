# b3l0w-iso

Perfil de la ISO de **b3l0wz3r0-os** sobre CachyOS.

## Descarga

**Google Drive** (cualquiera con el enlace puede abrirlo):

https://drive.google.com/file/d/1fjSe0krsxE3GAGlX6nZlJYMSLOONoVGL/view?usp=sharing

| | |
| --- | --- |
| Archivo | `b3l0w-2027.01.01-x86_64.iso` |
| Tamaño | 3.226.517.504 bytes (3,23 GB) |
| SHA256 | `08bd85d2061380f780be9378b41b658604714a4c1c46d8d89407894deee818f4` |

Verificar la descarga:

```bash
sha256sum b3l0w-2027.01.01-x86_64.iso                    # Linux
certutil -hashfile b3l0w-2027.01.01-x86_64.iso SHA256    # Windows
```

Drive avisa "No se puede analizar en busca de virus" por el tamaño: hay que
tocar "Descargar de todos modos". El espejo por GitHub Releases (partes)
esta en [Publicar](#publicar).

Instalar: pendrive con Ventoy (copiar el `.iso` a la particion Ventoy), o
Rufus en modo DD / `dd` en Linux; arranque UEFI (Secure Boot desactivado si
no arranca) y el instalador de Calamares. El primer arranque corre
`b3l0w-firstboot` con internet.

## Estructura

- `profile/` — perfil archiso (fork de `CachyOS-Live-ISO/archiso`)
- `calamares/` — configuracion del instalador (fork de `CachyOS/calamares-config`)
- `dotfiles/` — copia de `b3l0w/dotfiles`
- `docs/` — documentacion tecnica del build
- `.upstream/` — repos originales (gitignored, solo referencia)

## Build

El build **nunca** corre `mkarchiso` sobre el host: satura RAM e I/O y
puede dejar corrupto el ESP. Va en un contenedor podman con limites
(4 GB RAM / 10 CPU), con el host como red.

```bash
bash ~/Documents/Github/Manteiner/b3l0w-manteiner/scripts/vm/build-iso.sh
```

El script:

1. prepara el keyring con el patron oficial de Arch/CachyOS/Manjaro
2. descarga cada paquete por separado (`pacman -Sw`)
3. **verifica cada firma con `gpg --verify`** — el build aborta si alguna
   falla
4. construye el squashfs

Ultimo build: **1024 firmas verificadas, 0 malas**.

## Probar en VM

```bash
bash ~/Documents/Github/Manteiner/b3l0w-manteiner/scripts/vm/run-vm.sh --reset     # instalacion limpia
bash ~/Documents/Github/Manteiner/b3l0w-manteiner/scripts/vm/run-vm.sh --no-iso    # sistema ya instalado
```

## Publicar

La ISO pesa ~3.0 GB y GitHub Releases acepta 2 GiB por asset, asi que se
parte en trozos:

```bash
bash ~/Documents/Github/Manteiner/b3l0w-manteiner/scripts/release/iso-publish.sh Below-Z3R0/b3l0w-iso v2026.12.17
```

Se publica en https://github.com/Below-Z3R0/b3l0w-iso (release `v2026.12.17`:
`part00`, `part01`, `SHA256SUMS`, `SHA256SUMS.asc`). El usuario la reune con
`cat b3l0w-*.iso.part* > b3l0w.iso` y verifica
con `SHA256SUMS` + `SHA256SUMS.asc`.

## Documentacion

- [`docs/firmas-y-build.md`](docs/firmas-y-build.md) — por que el build
  necesita el patron de keyring de upstream, los 8 bugs del profile que
  se encontraron, y como lo hacen Arch, CachyOS y Manjaro.

## Notas importantes

- **No** usar `sudo mkarchiso -v -w work/ -o out/ profile/` directamente:
  es lo que colgo la maquina una vez.
- El live **no** lleva Limine: su hook (`limine-mkinitcpio-hook`) mueve
  los kernels a `/boot/efi` y `mkarchiso` no los encuentra. El target
  instalado si lo lleva, via el `netinstall.yaml` de Calamares.
- Los repos `x86_64_v3` van solo en el `airootfs` (target), no en el
  `profile` (live): pacman no puede instalar paquetes `x86_64_v3` en un
  build generico.
