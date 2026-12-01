#!/usr/bin/env bash
# Étape 7.2 — REGISTER d'Alice avec SIPp jusqu'au 401 AKA, capture tshark
set -euo pipefail
source "$(dirname "$0")/ims.env"
cd "$DEPOT/tests"

tshark -i any -w reg.pcap -f "port 5060 or port 4060 or port 6060 or port 3868" &
TPID=$!
sleep 3
sipp -sf reg401.xml $IP:5060 -i $IP -p 5090 -m 1 -trace_msg
sleep 2
kill $TPID; sleep 1

echo "--- Défi reçu"
grep -E '401 Unauthorized|WWW-Authenticate' reg401_*_messages.log
echo "--- Chaîne SIP + Diameter Cx"
tshark -r reg.pcap -d tcp.port==3868,diameter -Y "sip || diameter"
