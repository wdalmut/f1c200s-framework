#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Copyright (C) 2026 Corley S.r.l.
#
# Post-build EGARE. Buildroot lo chiama con $1 = TARGET_DIR (gli argomenti
# successivi sono BR2_ROOTFS_POST_SCRIPT_ARGS, pensati per genimage: qui si
# ignorano).
#
# Scrive in /var/lib/fakeclock la data della build: e' il punto di partenza
# di /etc/init.d/S00fakeclock su una board appena flashata, che altrimenti
# partirebbe dal 1970 finche' ntpd non si sincronizza. Con una build
# riproducibile vale SOURCE_DATE_EPOCH, che Buildroot esporta.

set -eu

TARGET_DIR="$1"

mkdir -p "$TARGET_DIR/var/lib"
echo "${SOURCE_DATE_EPOCH:-$(date -u +%s)}" >"$TARGET_DIR/var/lib/fakeclock"
