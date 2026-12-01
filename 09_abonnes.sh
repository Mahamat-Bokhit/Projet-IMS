#!/usr/bin/env bash
# Étape 7.1 — Provisionnement d'Alice et Bob dans PyHSS par l'API REST
# Ki / OPc : valeurs de TEST uniquement
set -euo pipefail
source "$(dirname "$0")/ims.env"

A=http://$IP:8080
j() { curl -s -X PUT "$A/$1" -H 'Content-Type: application/json' -d "$2"; echo; }

j apn/ '{"apn":"internet","apn_ambr_dl":0,"apn_ambr_ul":0}'
j apn/ '{"apn":"ims","apn_ambr_dl":0,"apn_ambr_ul":0}'

# abonne <n°> <IMSI> <MSISDN> <Ki> <OPc>
abonne() {
  j auc/ "{\"imsi\":\"$2\",\"ki\":\"$4\",\"opc\":\"$5\",\"amf\":\"8000\",\"sqn\":1}"
  j subscriber/ "{\"imsi\":\"$2\",\"enabled\":true,\"auc_id\":$1,\"default_apn\":1,\"apn_list\":\"1,2\",\"msisdn\":\"$3\",\"ue_ambr_dl\":0,\"ue_ambr_ul\":0}"
  j ims_subscriber/ "{\"imsi\":\"$2\",\"msisdn\":\"$3\",\"msisdn_list\":\"[$3]\",\"ifc_path\":\"default_ifc.xml\",\"scscf\":\"sip:scscf.$DOMAINE:6060\",\"scscf_realm\":\"$DOMAINE\",\"scscf_peer\":\"scscf.$DOMAINE\"}"
}

abonne 1 001010000010001 10001 5BAD8598D1F631E3ED76F9333B8AA26F BA5205DDC6FCA1DF6B83A1CC69859514   # Alice
abonne 2 001010000010002 10002 465B5CE8B199B49FAA5F0A2EE238A6BC E8ED289DEBA952E4283B54E88E6183CA   # Bob
