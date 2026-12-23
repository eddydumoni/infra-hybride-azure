# Tests et preuves

Les tests sont relancés par GitHub Actions à chaque modification. Les sorties ci-dessous sont recopiées telles quelles de [cette exécution](https://github.com/eddydumoni/infra-hybride-azure/actions/runs/51451430691).

![Les trois séries de tests réussies dans GitHub Actions](captures/tests-github.png)

## Simulation des deux sites

Quatre conteneurs Debian 13 remplacent les machines des deux sites. Ansible les configure avec le même playbook que pour Azure.

| Test | Résultat | Preuve relevée |
| --- | --- | --- |
| Le poste local joint le serveur Azure | ✅ Réussi | `rtt min/avg/max/mdev = 0.241/0.281/0.323/0.033 ms` |
| Le trafic est chiffré par WireGuard | ✅ Réussi | `latest handshake: 23 seconds ago` |
| Le portail interne s'affiche par le VPN | ✅ Réussi | `Portail interne ED-Cyber` |
| Le serveur web sort sur Internet par la passerelle | ✅ Réussi | `Connexion HTTPS vers deb.debian.org` |
| Le portail est inaccessible depuis Internet | ✅ Réussi | `Port 80 fermé sur l'adresse publique` |
| Les métriques remontent par le VPN | ✅ Réussi | `node_load1 2.34` |
| L'état du tunnel est mesuré | ✅ Réussi | `wireguard_dernier_echange_secondes 1.79806434e+09` |
| Relancer Ansible ne change rien | ✅ Réussi | `0 modification sur les 3 machines` |
| VPN coupé : le portail devient injoignable | ✅ Réussi | `Aucune fuite hors du tunnel` |
| VPN rétabli : le portail revient | ✅ Réussi | `Le tunnel se reconnecte` |
| Site Azure détruit puis reconstruit | ✅ Réussi | `60 secondes, dans la simulation` |

Bilan du déploiement Ansible :

```text
passerelle_azure           : ok=19   changed=16   unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
passerelle_locale          : ok=19   changed=16   unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
web_azure                  : ok=15   changed=12   unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
```

Ces tests prouvent trois choses :

- **Le service fonctionne**, uniquement par le tunnel chiffré.
- **La configuration est stable** : relancer Ansible ne modifie rien.
- **Le site se reconstruit seul** : 60 secondes après sa suppression, il répond de nouveau.

## Sécurité du code Terraform

Ces tests utilisent un fournisseur Azure simulé. Ils vérifient les choix du code, pas la création réelle des ressources.

```text
tests/securite.tftest.hcl... in progress
  run "ssh_ferme_par_defaut"... pass
  run "ssh_ouvert_a_une_seule_adresse"... pass
  run "ssh_ouvert_a_tous_refuse"... pass
  run "serveur_web_isole"... pass
  run "passerelle_routeur"... pass
tests/securite.tftest.hcl... tearing down
tests/securite.tftest.hcl... pass

Success! 5 passed, 0 failed.
```

| Test | Règle vérifiée |
| --- | --- |
| `ssh_ferme_par_defaut` | SSH n'est pas exposé |
| `ssh_ouvert_a_une_seule_adresse` | L'ouverture temporaire vise une seule adresse |
| `ssh_ouvert_a_tous_refuse` | Une ouverture à tout Internet est rejetée |
| `serveur_web_isole` | Aucune adresse publique, sortie par la passerelle |
| `passerelle_routeur` | Le routage est autorisé sur la carte réseau |

## Limites

La simulation ne teste ni les groupes de sécurité, ni la table de routage, ni les performances d'Azure. Le temps de reconstruction ne comprend pas la création des VMs Azure.

## Captures à ajouter après le déploiement Azure

- [ ] Fin de `terraform apply` et groupe de ressources dans le portail
- [ ] `PLAY RECAP` d'Ansible sur les machines réelles
- [ ] `wg show` avec un échange récent
- [ ] Les six contrôles de `verifier.sh`
- [ ] Temps réel de reconstruction
