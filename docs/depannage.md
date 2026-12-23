# Dépannage

Avancer dans l'ordre du trajet : tunnel, routage, filtrage, puis service.

| Symptôme | Commande de contrôle | Cause probable |
| --- | --- | --- |
| Pas de `latest handshake` | `wg show` sur les deux passerelles | Port UDP 51820 bloqué ou mauvaise clé publique |
| Tunnel actif, serveur web injoignable | `ip route` et `sysctl net.ipv4.ip_forward` | Routage inactif ou route absente |
| Ping correct, page web absente | `nft list ruleset`, puis `nginx -t` | Port filtré ou nginx arrêté |
| Le serveur web ne se met pas à jour | `ip route get 1.1.1.1` sur le serveur web | Table de routage Azure non associée |
| Ansible ne joint pas Azure | `ssh adminlab@ADRESSE_PUBLIQUE` | Adresse publique changée : mettre à jour `ssh_admin_cidr` |
| Taille de VM refusée | `az vm list-skus -l francecentral --size Standard_B -o table` | Taille indisponible : changer `taille_vm` |

Sous Azure, le routage exige deux réglages : `ip_forwarding_enabled` sur la carte réseau, et `net.ipv4.ip_forward` dans Debian.
