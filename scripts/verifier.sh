#!/usr/bin/env bash
# Contrôle l'infrastructure réelle depuis la passerelle locale. Ne modifie rien.
# shellcheck disable=SC2329
set -uo pipefail
IP_PUBLIQUE="${1:?Usage : verifier.sh ADRESSE_PUBLIQUE_AZURE}"
WEB=10.20.1.4
ECHECS=0
controle() {
  local nom="$1"; shift
  if "$@" >/dev/null 2>&1; then printf '\033[32m[ OK ]\033[0m %s\n' "$nom"
  else printf '\033[31m[FAIL]\033[0m %s\n' "$nom"; ECHECS=$((ECHECS + 1)); fi
}
refuse() { ! "$@"; }
controle "Tunnel WireGuard actif"               ping -c 2 -W 2 10.99.0.1
controle "Serveur web joignable par le VPN"     ping -c 2 -W 2 "$WEB"
controle "Portail interne affiché"              curl -sf -m 5 "http://$WEB"
controle "Métriques du serveur web"             curl -sf -m 5 "http://$WEB:9100/metrics"
controle "Portail fermé depuis Internet"        refuse curl -s -m 5 "http://$IP_PUBLIQUE"
controle "SSH fermé depuis Internet"            refuse timeout 5 bash -c "exec 3<>/dev/tcp/$IP_PUBLIQUE/22"
echo "Échecs : $ECHECS"
exit "$ECHECS"
