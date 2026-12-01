#!/usr/bin/env bash
# Étape 5 — Configuration des trois CSCF à partir des exemples Kamailio 6.1
set -euo pipefail
source "$(dirname "$0")/ims.env"

SRC=$KAM_SRC/misc/examples/ims
for x in pcscf icscf scscf; do
  [ -d /etc/kamailio_$x ] || cp -r $SRC/$x /etc/kamailio_$x
  cd /etc/kamailio_$x
  for f in *.sample; do [ -e "$f" ] && mv "$f" "${f%.sample}"; done
done

# 5.2 — Adresse IP réelle
grep -rl '11\.22\.33\.44' /etc/kamailio_* | xargs -r sed -i "s/11\.22\.33\.44/$IP/g"
sed -i "s/10\.4\.128\.21/$IP/" /etc/kamailio_pcscf/pcscf.cfg
echo "Occurrences restantes de 11.22.33.44 : $(grep -rn '11\.22\.33\.44' /etc/kamailio_* | wc -l)"

# 5.4 — P-CSCF sans réseau mobile : Rx (QoS/PCRF) et IPsec désactivés
cd /etc/kamailio_pcscf
sed -i -E 's/^#!define (WITH_RX|WITH_RX_REG|WITH_RX_CALL|WITH_IPSEC)$/##!define \1/' pcscf.cfg
grep -nE '^##?!define WITH_(RX|IPSEC|NAT|TCP)|FORCE_RTPRELAY' pcscf.cfg

# 5.5 — Passerelles d'interconnexion du S-CSCF commentées
sed -i 's/^1 sip:/#1 sip:/' /etc/kamailio_scscf/dispatcher.list

# 5.6 — Tests de syntaxe
for x in icscf scscf pcscf; do
  echo "--- $x"; kamailio -c -f /etc/kamailio_$x/kamailio.cfg 2>&1 | tail -1
done
