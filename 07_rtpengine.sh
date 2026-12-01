#!/usr/bin/env bash
# Étape 6.1 — Relais média RTPEngine (mode userspace)
set -euo pipefail
source "$(dirname "$0")/ims.env"

apt install -y rtpengine-daemon
F=/etc/rtpengine/rtpengine.conf
[ -f $F.orig ] || cp $F $F.orig
sed -i -E "s/^interface *=.*/interface = $IP/" $F
grep -qE '^listen-ng' $F || echo "listen-ng = 127.0.0.1:2223" >> $F
grep -qE '^port-min'  $F || echo "port-min = 30000" >> $F
grep -qE '^port-max'  $F || echo "port-max = 40000" >> $F
diff $F.orig $F || true

systemctl enable --now rtpengine-daemon
sleep 2
ss -lunp | grep 2223
