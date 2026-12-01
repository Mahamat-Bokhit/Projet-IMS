#!/usr/bin/env bash
# Étape 1.2 à 1.4 — Sources 6.1, compilation avec les modules IMS, utilisateur kamailio
set -euo pipefail
source "$(dirname "$0")/ims.env"

mkdir -p /usr/local/src && cd /usr/local/src
[ -d kamailio ] || git clone --depth 1 -b 6.1 https://github.com/kamailio/kamailio
cd kamailio
ls misc/examples/ims          # icscf ims_dnszone pcscf scscf

make cfg prefix=/usr/local include_modules="db_mysql cdp cdp_avp \
  ims_auth ims_charging ims_dialog ims_icscf ims_ipsec_pcscf ims_isc ims_qos \
  ims_registrar_pcscf ims_registrar_scscf ims_usrloc_pcscf ims_usrloc_scscf \
  presence pua xmlrpc tls websocket sctp db_cluster dispatcher enum \
  siptrace rtpengine sqlops statistics outbound"
make -j"$(nproc)" all
make install
kamailio -v

id kamailio >/dev/null 2>&1 || \
  adduser --quiet --system --group --disabled-password --no-create-home kamailio
mkdir -p /var/run/kamailio_pcscf /var/run/kamailio_icscf /var/run/kamailio_scscf
chown kamailio:kamailio /var/run/kamailio_*

echo "Modules ims_* installés : $(ls /usr/local/lib64/kamailio/modules | grep -c '^ims_') (11 attendus)"
