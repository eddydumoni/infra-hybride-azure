#!/usr/bin/env bash
# Crée les deux sites dans Docker. Usage : creer.sh tout | azure
set -euo pipefail
cd "$(dirname "$0")"
QUOI="${1:-tout}"

machine() { # nom, réseau, adresse
  docker run -d --name "$1" --hostname "$1" --privileged --cgroupns=host \
    -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /run/lock \
    --network "$2" --ip "$3" hybride-debian >/dev/null
}
route() { docker exec "$1" ip route replace default via "$2"; }

site_azure() {
  machine passerelle-azure internet 198.51.100.20
  docker network connect --ip 10.20.1.254 azure-serveurs passerelle-azure
  route passerelle-azure 198.51.100.1
  machine web-azure azure-serveurs 10.20.1.4
  route web-azure 10.20.1.254
}

if [ "$QUOI" = tout ]; then
  docker build -q -t hybride-debian . >/dev/null
  docker network create --subnet 198.51.100.0/24 internet >/dev/null
  docker network create --subnet 10.10.10.0/24 site-local >/dev/null
  docker network create --subnet 10.20.1.0/24 azure-serveurs >/dev/null
  machine passerelle-locale internet 198.51.100.10
  docker network connect --ip 10.10.10.254 site-local passerelle-locale
  route passerelle-locale 198.51.100.1
  machine poste-local site-local 10.10.10.50
  route poste-local 10.10.10.254
fi
site_azure
sleep 5
