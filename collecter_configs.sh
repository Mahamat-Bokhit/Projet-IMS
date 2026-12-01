#!/usr/bin/env bash
# À lancer SUR LA VM (en root) depuis le dossier du dépôt cloné :
#   sudo bash outils/collecter_configs.sh
# Copie dans le dépôt les fichiers de configuration RÉELS de la VM.
set -uo pipefail
D="$(cd "$(dirname "$0")/.." && pwd)/config"
U=${SUDO_USER:-root}

# Kamailio : les trois instances (sans les fichiers .orig / sauvegardes)
for x in icscf pcscf scscf; do
  rm -rf "$D/kamailio/$x"; mkdir -p "$D/kamailio/$x"
  cp -r /etc/kamailio_$x/. "$D/kamailio/$x/"
done

# DNS
cp /etc/bind/ims.mnc001.mcc001.3gppnetwork.org /etc/bind/named.conf.local \
   /etc/bind/named.conf.options "$D/bind/"
cp /etc/systemd/resolved.conf.d/ims.conf "$D/systemd-resolved/"
cp /etc/netplan/99-ims.yaml "$D/netplan/" 2>/dev/null || true

# PyHSS : config.yaml (pas la base hss.db) + diff réel
cp /opt/pyhss/config.yaml "$D/pyhss/config.yaml"
[ -f /opt/pyhss/config.yaml.orig ] && \
  diff /opt/pyhss/config.yaml.orig /opt/pyhss/config.yaml > "$D/pyhss/config.yaml.modifications.diff"

# RTPEngine
cp /etc/rtpengine/rtpengine.conf "$D/rtpengine/rtpengine.conf"
[ -f /etc/rtpengine/rtpengine.conf.orig ] && \
  diff /etc/rtpengine/rtpengine.conf.orig /etc/rtpengine/rtpengine.conf > "$D/rtpengine/rtpengine.conf.modifications.diff"

# systemd
cp /etc/systemd/system/kamailio-ims@.service "$D/systemd/"
cp /etc/systemd/system/pyhss_*.service "$D/systemd/" 2>/dev/null || true

chown -R "$U":"$U" "$D"
echo "Configurations copiées dans $D"
find "$D" -type f | sort
