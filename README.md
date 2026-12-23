# Infrastructure hybride : site local et Azure

[![Tests](https://github.com/eddydumoni/infra-hybride-azure/actions/workflows/tests.yml/badge.svg)](https://github.com/eddydumoni/infra-hybride-azure/actions/workflows/tests.yml)
![Terraform](https://img.shields.io/badge/Terraform-1.7+-844FBA?logo=terraform&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-core-EE0000?logo=ansible&logoColor=white)
![Debian](https://img.shields.io/badge/Debian-13-A81D33?logo=debian&logoColor=white)
![WireGuard](https://img.shields.io/badge/VPN-WireGuard-88171A?logo=wireguard&logoColor=white)

Un site local et un site Azure reliés par un VPN chiffré, entièrement décrits par du code. Le portail interne hébergé dans Azure n'est joignable que par le VPN.

![Architecture : site local relié à Azure par WireGuard](docs/captures/architecture.png)

## État du projet

| Partie | État |
| --- | --- |
| Configuration des machines avec Ansible | Testée automatiquement, 11 tests sur 11 réussis |
| Code Terraform et règles de sécurité | Validés, 5 tests sur 5 réussis avec un fournisseur Azure simulé |
| Alertes Prometheus | Testées avec `promtool` |
| Déploiement dans un vrai abonnement Azure | À réaliser |

Les tests reproduisent les deux sites avec quatre conteneurs Debian. Le playbook Ansible utilisé est le même que pour Azure.

## Preuves

![Tests réussis dans GitHub Actions](docs/captures/tests-github.png)

| Test | Preuve relevée |
| --- | --- |
| Le trafic est chiffré par WireGuard | `latest handshake: 23 seconds ago` |
| Le portail interne s'affiche par le VPN | `Portail interne ED-Cyber` |
| Le portail est inaccessible depuis Internet | `Port 80 fermé sur l'adresse publique` |
| Relancer Ansible ne change rien | `0 modification sur les 3 machines` |
| VPN coupé : le portail devient injoignable | `Aucune fuite hors du tunnel` |
| Site Azure détruit puis reconstruit | `60 secondes, dans la simulation` |

Les 11 tests et leurs sorties sont dans la [page des tests](docs/tests.md), avec le lien vers [l'exécution](https://github.com/eddydumoni/infra-hybride-azure/actions/runs/51451430691).

## Ce que contient le projet

| Domaine | Réalisation |
| --- | --- |
| Réseau | Deux sites routés, tunnel WireGuard, plan d'adressage sans recouvrement |
| Cloud | Réseau virtuel, sous-réseau privé, table de routage et groupes de sécurité Azure |
| Système | Trois machines Debian 13, nginx, SSH par clé uniquement |
| Automatisation | Terraform crée, Ansible configure, GitHub Actions teste |
| Sécurité | Refus par défaut, SSH fermé sur Internet après l'installation, clés VPN jamais transférées |
| Supervision | Métriques des deux sites, alerte si le VPN est coupé |
| Coûts | Alerte de budget et arrêt automatique des VMs à 23 h |

## Documentation

1. [Architecture et choix techniques](docs/architecture.md)
2. [Installation pas à pas](docs/installation.md)
3. [Tests et preuves](docs/tests.md)
4. [Dépannage](docs/depannage.md)

## Essayer sans compte Azure

Sur une machine Linux avec Docker, Ansible et le module noyau WireGuard :

```bash
git clone https://github.com/eddydumoni/infra-hybride-azure.git
cd infra-hybride-azure
ansible-galaxy collection install community.docker
./simulation/creer.sh tout
(cd ansible && ansible-playbook -i inventaire/simulation.yml site.yml)
./simulation/tester.sh
```

## Prochaines étapes

- [ ] Déployer dans un abonnement Azure et mesurer le temps réel de reconstruction
- [ ] Relier la supervision à [mon projet Prometheus et Grafana](https://github.com/eddydumoni/supervision-vmware-esxi)
- [ ] Ajouter Suricata sur la passerelle locale
- [ ] Étendre l'annuaire Active Directory au site Azure

## Auteur

**Eddy Dumoni**, étudiant en Bac+3 Systèmes, Réseaux et Cloud Computing.

ED-Cyber est une entreprise fictive. Les noms et logos cités appartiennent à leurs propriétaires respectifs.
