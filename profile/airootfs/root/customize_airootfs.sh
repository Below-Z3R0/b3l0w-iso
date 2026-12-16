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

# Dotfiles del liveuser: la sesión live es Umbriel + Noctalia (barra), igual
# que el sistema instalado. Sin esto umbriel arranca con la config default
# (sin autostart de noctalia → sin barra ni fondo).
dot=/usr/share/b3l0w/dotfiles
if [[ -d "$dot" ]] && id liveuser >/dev/null 2>&1; then
	install -d -o liveuser -g liveuser -m 700 /home/liveuser/.config
	for d in fish noctalia umbriel fastfetch kitty; do
		[[ -d "$dot/$d" ]] || continue
		install -d -o liveuser -g liveuser "/home/liveuser/.config/$d"
		cp -a "$dot/$d/." "/home/liveuser/.config/$d/"
	done
	chown -R liveuser:liveuser /home/liveuser/.config
fi
