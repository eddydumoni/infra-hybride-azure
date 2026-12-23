output "ip_publique_passerelle" {
  description = "Adresse publique de la passerelle Azure."
  value       = azurerm_public_ip.passerelle.ip_address
}

# Inventaire Ansible généré à partir des adresses réelles.
resource "local_file" "inventaire" {
  filename        = "${path.module}/../ansible/inventaire/production.yml"
  file_permission = "0600"
  content = templatefile("${path.module}/inventaire.yml.tftpl", {
    ip_publique = azurerm_public_ip.passerelle.ip_address
    ip_web      = local.serveurs.ip
    utilisateur = var.utilisateur
  })
}
