# b3l0w-iso

Perfil de la ISO de b3l0w sobre CachyOS.

## Estructura

- `profile/` — perfil archiso (fork de `CachyOS-Live-ISO/archiso`)
- `calamares/` — configuracion del instalador (fork de `CachyOS/calamares-config`)
- `dotfiles/` — copia de `b3l0w/dotfiles`
- `.upstream/` — repos originales (gitignored, solo referencia)

## Estado

- Fase 0: herramientas instaladas (archiso, squashfs-tools, grub, syslinux, cachyos-calamares-next)
- Fase 1: fork creado, pendiente branding y curaduria de paquetes

## Build

```bash
sudo mkarchiso -v -w work/ -o out/ profile/
```
