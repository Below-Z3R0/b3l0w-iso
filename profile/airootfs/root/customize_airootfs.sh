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

src=/usr/share/b3l0w/calamares-config
if [[ -d "$src" ]]; then
	install -d /etc/calamares
	cp -a "$src"/. /etc/calamares/
fi

# Config de usuario del liveuser (dotfiles + Noctalia + plugins + wallpaper).
# La sesión live es Umbriel + Noctalia (barra), igual que el sistema instalado.
# Si no, umbriel arranca con la config default y noctalia sin config ni plugins.
if id liveuser >/dev/null 2>&1; then
	b3l0w-user-config liveuser
	# Autostart del instalador en la live (antes lo hacía cachyos-hello).
	install -d -o liveuser -g liveuser /home/liveuser/.config/autostart
	cp /usr/share/applications/b3l0w-installer.desktop \
		/home/liveuser/.config/autostart/b3l0w-installer.desktop
	chown liveuser:liveuser /home/liveuser/.config/autostart/b3l0w-installer.desktop
fi
