# Installation pas à pas

Toutes les commandes se lancent sur la **passerelle locale** : une VM Debian 13 du lab, en `root`. Cette procédure n'a pas encore été exécutée sur un abonnement Azure réel.

## Prérequis

- Une VM Debian 13 avec 1 Go de RAM et un accès à Internet.
- Un abonnement Azure. L'offre [Azure for Students](https://azure.microsoft.com/free/students) convient.
- [Terraform](https://developer.hashicorp.com/terraform/install) 1.7 ou plus récent et l'[interface Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli-linux).

> **Coût :** les VMs, les disques et l'adresse publique sont facturés. Consulter les tarifs avant de commencer et supprimer le site après chaque séance (étape 7).

## 1. Préparer la passerelle locale

```bash
apt update && apt install -y git ansible-core
git clone https://github.com/eddydumoni/infra-hybride-azure.git
cd infra-hybride-azure
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

## 2. Se connecter à Azure

```bash
az login --use-device-code
az account show --query id -o tsv
curl -4 https://ifconfig.me
```

La deuxième commande donne l'identifiant de l'abonnement, la troisième l'adresse publique à autoriser pendant l'installation.

## 3. Renseigner les paramètres

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
cat ~/.ssh/id_ed25519.pub
nano terraform.tfvars
```

Compléter l'abonnement, l'adresse e-mail, la clé publique et `ssh_admin_cidr`, au format `x.x.x.x/32`.

## 4. Créer le site Azure

```bash
terraform init
terraform plan -out=plan
terraform apply plan
```

Relire le plan avant de l'appliquer. Terraform affiche ensuite l'adresse publique de la passerelle et génère l'inventaire Ansible.

*Capture à faire : la fin de `terraform apply`, puis le groupe de ressources `rg-hybride` dans le portail Azure.*

## 5. Configurer les machines

```bash
cd ../ansible
ansible-playbook site.yml
```

La ligne `PLAY RECAP` doit afficher `failed=0` pour les trois machines.

*Capture à faire : le `PLAY RECAP`, puis le résultat de `wg show`.*

## 6. Fermer SSH sur Internet et contrôler

Dans `terraform/terraform.tfvars`, remplacer la dernière ligne par `ssh_admin_cidr = null`, puis :

```bash
cd ../terraform
terraform apply
../scripts/verifier.sh "$(terraform output -raw ip_publique_passerelle)"
```

L'administration passe désormais par le VPN. Les six contrôles doivent afficher `OK`.

*Capture à faire : les six contrôles, puis le portail interne ouvert depuis le site local.*

## 7. Supprimer le site

```bash
terraform destroy
```

Pour la démonstration de reconstruction, remettre `ssh_admin_cidr`, puis reprendre aux étapes 4 et 5 en chronométrant.

## 8. Ajouter la supervision

Sur le serveur Prometheus, ajouter une route vers les deux réseaux, en remplaçant l'adresse par celle de la passerelle locale :

```bash
ip route add 10.20.0.0/16 via ADRESSE_PASSERELLE_LOCALE
ip route add 10.99.0.0/30 via ADRESSE_PASSERELLE_LOCALE
```

Ajouter ensuite le contenu de [`supervision/cibles.yml`](../supervision/cibles.yml) à la configuration de Prometheus et charger [`supervision/alertes.yml`](../supervision/alertes.yml).
