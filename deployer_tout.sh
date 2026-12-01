#!/usr/bin/env bash
# Enchaîne toutes les étapes dans l'ordre (en root, depuis le dossier du dépôt)
set -euo pipefail
cd "$(dirname "$0")"
for s in 01_paquets.sh 02_kamailio_compilation.sh 03_dns_bind9.sh 04_mariadb.sh \
         05_pyhss.sh 06_cscf_config.sh 07_rtpengine.sh 08_services_kamailio.sh \
         09_abonnes.sh 10_test_enregistrement.sh; do
  echo "================ $s"
  bash "$s"
done
