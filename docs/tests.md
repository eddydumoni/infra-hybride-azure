# Tests et preuves

Les tests sont relancés par GitHub Actions à chaque modification. Les résultats ci-dessous viennent d'exécutions réelles, dans une **simulation** : quatre conteneurs Debian 13 à la place des machines des deux sites.

## Simulation des deux sites

![Résultats de la simulation](captures/tests-simulation.jpg)

| Test | Ce qu'il prouve |
| --- | --- |
| Le poste local joint le serveur Azure | Le routage entre les sites fonctionne |
| Le trafic est chiffré par WireGuard | Le tunnel est bien établi |
| Le portail interne s'affiche par le VPN | Le service est rendu |
| Le serveur web sort par la passerelle | Les mises à jour sont possibles sans adresse publique |
| Le portail est inaccessible depuis Internet | Le service n'est pas exposé |
| Les métriques remontent par le VPN | La supervision couvre les deux sites |
| L'état du tunnel est mesuré | Une coupure peut déclencher une alerte |
| Relancer Ansible ne change rien | La configuration est stable |
| VPN coupé, puis rétabli | Aucun autre chemin n'existe, et le service revient |
| Site détruit puis reconstruit | Le code suffit à tout recréer |

## Sécurité du code Terraform

![Tests Terraform](captures/tests-terraform.jpg)

Ces tests utilisent un fournisseur Azure simulé. Ils vérifient les choix du code, pas la création réelle des ressources.

- SSH est fermé par défaut.
- SSH ne peut être ouvert qu'à une seule adresse.
- Une ouverture à tout Internet est refusée.
- Le serveur web n'a pas d'adresse publique et sort par la passerelle.
- La passerelle peut router le trafic.

## Limites de la simulation

Elle ne teste ni les groupes de sécurité, ni la table de routage, ni les performances d'Azure. Le temps de reconstruction mesuré ne comprend pas la création des VMs Azure.

## Captures à ajouter après le déploiement Azure

- [ ] Fin de `terraform apply` et groupe de ressources dans le portail
- [ ] `PLAY RECAP` d'Ansible sur les machines réelles
- [ ] `wg show` avec un échange récent
- [ ] Les six contrôles de `verifier.sh`
- [ ] Temps réel de reconstruction
