#!/usr/bin/env bash
# Étape 3 — Bases MariaDB des trois CSCF
set -euo pipefail
source "$(dirname "$0")/ims.env"

mysql -e "CREATE DATABASE IF NOT EXISTS pcscf; CREATE DATABASE IF NOT EXISTS scscf; CREATE DATABASE IF NOT EXISTS icscf;"
cd $KAM_SRC/utils/kamctl/mysql
# standard-create.sql d'abord : il crée la table version
for f in standard presence ims_usrloc_pcscf ims_dialog;              do mysql pcscf < $f-create.sql; done
for f in standard presence ims_usrloc_scscf ims_dialog ims_charging; do mysql scscf < $f-create.sql; done
for f in standard ims_icscf;                                          do mysql icscf < $f-create.sql; done

mysql < "$DEPOT/config/mariadb/01_icscf_donnees.sql"
mysql < "$DEPOT/config/mariadb/02_comptes.sql"

echo "--- Contrôles"
mysql -e "SHOW TABLES" icscf
mysql -u scscf -pheslo -h 127.0.0.1 -e "SELECT COUNT(*) FROM version" scscf
mysql -u icscf -pheslo -e "SELECT * FROM s_cscf" icscf
