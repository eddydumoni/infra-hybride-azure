# Architecture et choix techniques

Deux passerelles Debian relient les sites par un tunnel WireGuard. Toutes les communications entre le site local et Azure passent par ce tunnel.

## Plan d'adressage

| Réseau | Adresses | Usage |
| --- | --- | --- |
| Serveurs locaux | 10.10.10.0/24 | Machines du site local |
| Lab existant | 172.20.10.0/28 | ESXi et serveur de supervision |
| Passerelle Azure | 10.20.0.0/24 | VM passerelle : 10.20.0.4 |
| Serveurs Azure | 10.20.1.0/24 | Serveur web : 10.20.1.4 |
| Tunnel | 10.99.0.0/30 | Azure : 10.99.0.1, site local : 10.99.0.2 |

## Flux autorisés

| Source | Destination | Service |
| --- | --- | --- |
| Internet | Passerelle Azure | WireGuard, UDP 51820 |
| Site local, par le VPN | Serveurs Azure | SSH, HTTP, métriques, ping |
| Serveur web | Internet | Mises à jour, par la passerelle |
| Tout le reste | | Refusé |

Le filtrage est double : groupes de sécurité dans Azure, puis nftables sur chaque machine.

## Pourquoi ces choix ?

**WireGuard plutôt qu'IPsec.** Le lab est derrière un partage de connexion, sans adresse publique. Avec WireGuard, le site local ouvre lui-même le tunnel vers Azure, sans redirection de port.

**Une VM passerelle plutôt que la passerelle VPN managée.** Le but est de limiter le coût et de maîtriser le routage. En contrepartie, cette VM est un point de panne unique : une entreprise en mettrait deux ou prendrait le service managé.

**Un sous-réseau privé.** Le serveur web n'a pas d'adresse publique. Depuis le 31 mars 2026, les nouveaux réseaux virtuels Azure sont [privés par défaut](https://learn.microsoft.com/azure/virtual-network/ip-services/default-outbound-access) et exigent une méthode de sortie explicite : ici, la passerelle.

**Deux outils complémentaires.** Terraform crée les ressources Azure et produit l'inventaire. Ansible configure ensuite l'intérieur des machines.

**Des clés qui ne voyagent pas.** Chaque passerelle crée sa clé privée sur place. Seule la clé publique est échangée.
