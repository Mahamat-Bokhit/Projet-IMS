#!/usr/bin/env bash
# Étape 1.1 — Paquets de base (à lancer en root)
set -euo pipefail
hostnamectl set-hostname ims
apt update && apt upgrade -y
apt install -y git build-essential bison flex pkg-config make \
  libmysqlclient-dev libxml2-dev libssl-dev libcurl4-openssl-dev \
  libpcre2-dev libsctp-dev libmnl-dev libjansson-dev libevent-dev \
  libunistring-dev uuid-dev \
  mariadb-server bind9 dnsutils redis-server \
  python3-venv python3-dev sip-tester sngrep tshark \
  curl   # absent de la fiche, nécessaire à l'étape 7
