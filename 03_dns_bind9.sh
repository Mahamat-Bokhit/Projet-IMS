#!/usr/bin/env bash
# Étape 2 — DNS bind9 du domaine IMS et résolveur local
set -euo pipefail
source "$(dirname "$0")/ims.env"

cp "$DEPOT/config/bind/$DOMAINE" /etc/bind/$DOMAINE
sed -i "s/192\.168\.1\.31/$IP/g" /etc/bind/$DOMAINE
# Ajout de la zone une seule fois (incident : zone déclarée deux fois)
grep -q "zone \"$DOMAINE\"" /etc/bind/named.conf.local || \
  cat "$DEPOT/config/bind/named.conf.local" >> /etc/bind/named.conf.local
sed -i 's/dnssec-validation auto;/dnssec-validation no;/' /etc/bind/named.conf.options
grep -q 'forwarders' /etc/bind/named.conf.options || \
  sed -i 's/^\tdnssec-validation no;/\tforwarders { 8.8.8.8; };\n\tdnssec-validation no;/' /etc/bind/named.conf.options

named-checkzone $DOMAINE /etc/bind/$DOMAINE
named-checkconf
systemctl restart bind9

mkdir -p /etc/systemd/resolved.conf.d
sed "s/192\.168\.1\.31/$IP/" "$DEPOT/config/systemd-resolved/ims.conf" > /etc/systemd/resolved.conf.d/ims.conf
systemctl restart systemd-resolved

echo "--- Contrôles"
for n in pcscf icscf scscf hss; do echo -n "$n : "; dig +short $n.$DOMAINE; done
dig +short SRV _sip._udp.$DOMAINE      # → 0 0 4060 icscf...
