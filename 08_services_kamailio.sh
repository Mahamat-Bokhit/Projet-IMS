#!/usr/bin/env bash
# Étape 6.3 — Les trois CSCF en services systemd (ordre : I-CSCF, S-CSCF, P-CSCF)
set -euo pipefail
source "$(dirname "$0")/ims.env"

# Arrêter d'éventuelles instances lancées à la main (sinon : address already in use)
pkill -f 'kamailio -DD' || true
sleep 2

cp "$DEPOT/config/systemd/kamailio-ims@.service" /etc/systemd/system/
systemctl daemon-reload
for x in icscf scscf pcscf; do systemctl enable --now kamailio-ims@$x; sleep 2; done

echo "--- Contrôles"
systemctl is-active kamailio-ims@icscf kamailio-ims@scscf kamailio-ims@pcscf
for x in icscf scscf pcscf; do echo -n "$x : "; systemctl show -p NRestarts kamailio-ims@$x; done
ss -lun | grep -E ':(4060|5060|6060)'
ss -tnp | grep ':3868' | grep kamailio    # deux sessions ESTAB : I-CSCF et S-CSCF
