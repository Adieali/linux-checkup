#!/usr/bin/env bash
# AC du lab (incident 15) : une racine, un intermédiaire, et le certificat du site signé par l'intermédiaire,
# comme chez une vraie autorité. Lancé sur le contrôleur ; les clés restent dans .credentials/, hors de git.
# Usage : lab-ca.sh <dossier> <nom du site> <adresse du site>
set -euo pipefail
dir=$1 name=$2 address=$3
mkdir -p "$dir"
cd "$dir"
umask 077

key() { openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$1"; }

if [[ ! -f racine.pem ]]; then
  key racine.key
  openssl req -x509 -new -key racine.key -out racine.pem -days 3650 -subj "/CN=linux-checkup, racine du lab" \
    -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign,cRLSign
fi

if [[ ! -f intermediaire.pem ]]; then
  key intermediaire.key
  openssl req -new -key intermediaire.key -subj "/CN=linux-checkup, intermediaire" |
    openssl x509 -req -CA racine.pem -CAkey racine.key -CAcreateserial -days 1825 -out intermediaire.pem \
      -extfile <(printf 'basicConstraints=critical,CA:TRUE,pathlen:0\nkeyUsage=critical,keyCertSign,cRLSign\n')
fi

# 90 jours, comme une AC publique : l'alerte d'expiration a de quoi servir.
if [[ ! -f site.pem ]]; then
  key site.key
  openssl req -new -key site.key -subj "/CN=$name" |
    openssl x509 -req -CA intermediaire.pem -CAkey intermediaire.key -CAcreateserial -days 90 -out site.crt \
      -extfile <(printf 'subjectAltName=DNS:%s,IP:%s\nextendedKeyUsage=serverAuth\nbasicConstraints=CA:FALSE\n' "$name" "$address")
  # Ce que sert HAProxy : le certificat suivi de son intermédiaire (la chaîne complète), puis la clé.
  cat site.crt intermediaire.pem site.key > site.pem
fi
