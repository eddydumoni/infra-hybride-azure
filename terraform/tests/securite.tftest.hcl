# Vérifie les choix de sécurité sans compte Azure, grâce à un fournisseur simulé.
mock_provider "azurerm" {}
mock_provider "local" {}

variables {
  abonnement_id    = "00000000-0000-0000-0000-000000000000"
  email_budget     = "test@example.com"
  cle_ssh_publique = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFrZWtleWZvcnRlc3RzMDAwMDAwMDAwMDAwMDAwMDAw test"
}

run "ssh_ferme_par_defaut" {
  command = plan
  assert {
    condition     = !contains([for r in azurerm_network_security_group.passerelle.security_rule : r.destination_port_range], "22")
    error_message = "Le port SSH ne doit pas être ouvert par défaut."
  }
}

run "ssh_ouvert_a_une_seule_adresse" {
  command = plan
  variables {
    ssh_admin_cidr = "203.0.113.5/32"
  }
  assert {
    condition     = one([for r in azurerm_network_security_group.passerelle.security_rule : r.source_address_prefix if r.destination_port_range == "22"]) == "203.0.113.5/32"
    error_message = "SSH doit être limité à l'adresse indiquée."
  }
}

run "ssh_ouvert_a_tous_refuse" {
  command = plan
  variables {
    ssh_admin_cidr = "0.0.0.0/0"
  }
  expect_failures = [var.ssh_admin_cidr]
}

run "serveur_web_isole" {
  command = plan
  assert {
    condition     = azurerm_network_interface.web.ip_configuration[0].public_ip_address_id == null
    error_message = "Le serveur web ne doit pas avoir d'adresse publique."
  }
  assert {
    condition     = azurerm_subnet.serveurs.default_outbound_access_enabled == false
    error_message = "Le sous-réseau des serveurs doit rester privé."
  }
  assert {
    condition     = one(azurerm_route_table.serveurs.route).next_hop_in_ip_address == "10.20.0.4"
    error_message = "Le trafic des serveurs doit passer par la passerelle."
  }
}

run "passerelle_routeur" {
  command = plan
  assert {
    condition     = azurerm_network_interface.passerelle.ip_forwarding_enabled
    error_message = "La passerelle doit pouvoir router le trafic."
  }
}
