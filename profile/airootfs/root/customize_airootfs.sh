#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
#
# mkarchiso lo ejecuta dentro del chroot después de instalar los paquetes y
# antes de armar el squashfs (y lo borra al terminar).
#
# Pone la config de Calamares de b3l0w-iso en /etc/calamares. No se puede
# llevar directo en profile/airootfs/etc/calamares: el paquete
# b3l0w-calamares ya instala modules/netinstall.yaml y pacstrap aborta por
# "exists in filesystem".
set -euo pipefail

# os-release propio de b3l0wz3r0-os. El paquete cachyos-release lo pisa en
# pacstrap (los paquetes se instalan después del overlay del perfil), así que
# se re-aplica acá, ya en el chroot y antes del squashfs.
install -Dm644 /usr/share/b3l0w/os-release /etc/os-release

src=/usr/share/b3l0w/calamares-config
if [[ -d "$src" ]]; then
	install -d /etc/calamares
	cp -a "$src"/. /etc/calamares/
	# Los scripts tienen que quedar ejecutables: el repo los tiene 755 pero
	# el cp del contenedor llega 644 y pacstrap muere en
	# /etc/calamares/scripts/pacstrap_calamares con PermissionError.
	for f in /etc/calamares/scripts/*; do
		case "$f" in
		*.hook) chmod 644 "$f" ;;
		*) chmod 755 "$f" ;;
		esac
	done
fi

# Config de usuario del liveuser (dotfiles + Noctalia + plugins + wallpaper).
# La sesión live es Umbriel + Noctalia (barra), igual que el sistema instalado.
# Si no, umbriel arranca con la config default y noctalia sin config ni plugins.
# El instalador se abre solo al entrar: umbriel lo arranca por el autostart de
# dotfiles/umbriel/config.toml (no lee .desktop de autostart).
if id liveuser >/dev/null 2>&1; then
	b3l0w-user-config liveuser
fi
