variable "abonnement_id" {
  description = "Identifiant de l'abonnement Azure."
  type        = string
}

variable "email_budget" {
  description = "Adresse prévenue quand le budget approche de sa limite."
  type        = string
}

variable "budget_mensuel" {
  description = "Budget mensuel, dans la devise de l'abonnement."
  type        = number
  default     = 15
}

variable "region" {
  description = "Région Azure."
  type        = string
  default     = "francecentral"
}

variable "prefixe" {
  description = "Préfixe du nom des ressources."
  type        = string
  default     = "hybride"
}

variable "taille_vm" {
  description = "Taille des VMs. Vérifier sa disponibilité dans la région."
  type        = string
  default     = "Standard_B2ats_v2"
}

variable "utilisateur" {
  description = "Compte d'administration des VMs."
  type        = string
  default     = "adminlab"
}

variable "cle_ssh_publique" {
  description = "Contenu de la clé SSH publique."
  type        = string
}

variable "ssh_admin_cidr" {
  description = "Adresse autorisée en SSH pendant l'installation, par exemple 203.0.113.5/32. Laisser null ensuite."
  type        = string
  default     = null

  validation {
    condition     = var.ssh_admin_cidr == null ? true : can(regex("/32$", var.ssh_admin_cidr))
    error_message = "Autoriser une seule adresse, au format x.x.x.x/32."
  }
}

variable "reseaux_locaux" {
  description = "Réseaux du site local joignables par le VPN."
  type        = list(string)
  default     = ["10.10.10.0/24", "172.20.10.0/28"]
}
