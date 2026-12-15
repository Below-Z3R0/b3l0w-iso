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
