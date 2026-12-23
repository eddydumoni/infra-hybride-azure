#!/usr/bin/env bash
# Teste la simulation et écrit un rapport Markdown.
# shellcheck disable=SC2329
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
RAPPORT="${GITHUB_STEP_SUMMARY:-rapport.md}"
ECHECS=0
poste() { docker exec poste-local "$@"; }

test_ok() { # nom, preuve, commande...
  local nom="$1" preuve="$2"; shift 2
  if "$@" >/tmp/sortie 2>&1; then etat="✅ Réussi"; else etat="❌ Échec"; ECHECS=$((ECHECS + 1)); fi
  [ "$preuve" = auto ] && preuve=$(tail -n 1 /tmp/sortie | tr -d '|' | cut -c1-90)
  echo "$etat  $nom  ($preuve)"
  echo "| $nom | $etat | $preuve |" >>"$RAPPORT"
}
refuse() { ! "$@"; }
deployer() { (cd ansible && ansible-playbook -i inventaire/simulation.yml site.yml); }
attendre_web() { for _ in $(seq 40); do poste curl -sf -m 3 http://10.20.1.4 >/dev/null && return 0; sleep 1; done; return 1; }
idempotent() { deployer >/tmp/rejeu 2>&1 && ! grep -Eq 'changed=[1-9]|failed=[1-9]|unreachable=[1-9]' /tmp/rejeu; }

{
  echo "## Tests de l'infrastructure simulée"
  echo
  echo "Quatre conteneurs Debian 13 reproduisent les deux sites. Le playbook Ansible est le même que pour Azure."
  echo
  echo "| Test | Résultat | Preuve |"
  echo "| --- | --- | --- |"
} >>"$RAPPORT"

attendre_web
test_ok "Le poste local joint le serveur Azure" auto poste ping -c 3 -W 2 10.20.1.4
test_ok "Le trafic est chiffré par WireGuard" auto sh -c "docker exec passerelle-locale wg show wg0 | grep -E 'latest handshake'"
test_ok "Le portail interne s'affiche par le VPN" auto sh -c "docker exec poste-local curl -sf -m 5 http://10.20.1.4 | grep -o 'Portail interne ED-Cyber'"
test_ok "Le serveur web sort sur Internet par la passerelle" "Connexion HTTPS vers deb.debian.org" docker exec web-azure curl -sf -m 15 -o /dev/null https://deb.debian.org
test_ok "Le portail est inaccessible depuis Internet" "Port 80 fermé sur l'adresse publique" refuse docker exec passerelle-locale curl -s -m 4 http://198.51.100.20
test_ok "Les métriques remontent par le VPN" auto sh -c "docker exec poste-local curl -sf -m 5 http://10.20.1.4:9100/metrics | grep '^node_load1 '"
sleep 32
test_ok "L'état du tunnel est mesuré" auto sh -c "docker exec poste-local curl -sf -m 5 http://10.10.10.254:9100/metrics | grep -E '^wireguard_dernier_echange_secondes [1-9]'"
test_ok "Relancer Ansible ne change rien" "0 modification sur les 3 machines" idempotent

docker exec passerelle-azure systemctl stop wg-quick@wg0
test_ok "VPN coupé : le portail devient injoignable" "Aucune fuite hors du tunnel" refuse poste curl -s -m 4 http://10.20.1.4
docker exec passerelle-azure systemctl start wg-quick@wg0
test_ok "VPN rétabli : le portail revient seul" "Reconnexion automatique" attendre_web

docker rm -f passerelle-azure web-azure >/dev/null
DEBUT=$(date +%s)
reconstruire() { ./simulation/creer.sh azure && deployer && attendre_web; }
if reconstruire >/tmp/reconstruction 2>&1; then DUREE=$(($(date +%s) - DEBUT)); else DUREE=""; tail -40 /tmp/reconstruction; fi
test_ok "Site Azure détruit puis reconstruit" "${DUREE:-?} secondes, dans la simulation" test -n "$DUREE"

echo >>"$RAPPORT"
echo "Échecs : $ECHECS" | tee -a "$RAPPORT"
exit "$ECHECS"
