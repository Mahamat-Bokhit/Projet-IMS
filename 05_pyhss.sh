#!/usr/bin/env bash
# Étape 4 — HSS PyHSS (Diameter Cx + API REST), lancé en services systemd
set -euo pipefail
source "$(dirname "$0")/ims.env"

systemctl enable --now redis-server
redis-server --version

cd /opt
[ -d pyhss ] || git clone https://github.com/nickvsnetworking/pyhss
cd $PYHSS_DIR
python3 -m venv .venv
.venv/bin/pip3 install -r requirements.txt

# Les 4 modifications de config.yaml (voir config/pyhss/config.yaml.modifications.diff)
[ -f config.yaml.orig ] || cp config.yaml config.yaml.orig
sed -i "0,/bind_ip:/s|bind_ip:.*|bind_ip: [\"$IP\"]|" config.yaml                     # section hss
sed -i "s|OriginHost:.*|OriginHost: \"hss.$DOMAINE\"|" config.yaml
sed -i "s|OriginRealm:.*|OriginRealm: \"$DOMAINE\"|" config.yaml
sed -i '/^api:/,/bind_ip:/s|bind_ip:.*|bind_ip: "0.0.0.0"|' config.yaml               # section api
diff config.yaml.orig config.yaml || true

cp "$DEPOT"/config/systemd/pyhss_*.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now pyhss_hss pyhss_diameter pyhss_api
sleep 5
systemctl is-active pyhss_hss pyhss_diameter pyhss_api
ss -ltnp | grep -E '3868|8080'      # Diameter sur IP:3868, API sur 0.0.0.0:8080
