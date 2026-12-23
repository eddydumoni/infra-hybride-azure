locals {
  reseau_azure = "10.20.0.0/16"
  passerelle   = { reseau = "10.20.0.0/24", ip = "10.20.0.4" }
  serveurs     = { reseau = "10.20.1.0/24", ip = "10.20.1.4" }
  tunnel       = "10.99.0.0/30"
  internes     = concat(var.reseaux_locaux, [local.tunnel])
}

resource "azurerm_resource_group" "site" {
  name     = "rg-${var.prefixe}"
  location = var.region
}

# --- Réseau -----------------------------------------------------------------

resource "azurerm_virtual_network" "site" {
  name                = "vnet-${var.prefixe}"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name
  address_space       = [local.reseau_azure]
}

resource "azurerm_subnet" "passerelle" {
  name                 = "snet-passerelle"
  resource_group_name  = azurerm_resource_group.site.name
  virtual_network_name = azurerm_virtual_network.site.name
  address_prefixes     = [local.passerelle.reseau]
}

# Sous-réseau privé : aucune sortie directe vers Internet.
resource "azurerm_subnet" "serveurs" {
  name                            = "snet-serveurs"
  resource_group_name             = azurerm_resource_group.site.name
  virtual_network_name            = azurerm_virtual_network.site.name
  address_prefixes                = [local.serveurs.reseau]
  default_outbound_access_enabled = false
}

# Tout le trafic des serveurs passe par la passerelle.
resource "azurerm_route_table" "serveurs" {
  name                = "rt-serveurs"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name

  route {
    name                   = "vers-passerelle"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = local.passerelle.ip
  }
}

resource "azurerm_subnet_route_table_association" "serveurs" {
  subnet_id      = azurerm_subnet.serveurs.id
  route_table_id = azurerm_route_table.serveurs.id
}

# --- Filtrage ---------------------------------------------------------------

resource "azurerm_network_security_group" "passerelle" {
  name                = "nsg-passerelle"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name

  security_rule {
    name                       = "wireguard"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "51820"
  }

  # Trafic des serveurs en transit vers Internet ou le site local.
  security_rule {
    name                       = "transit-serveurs"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = local.serveurs.reseau
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }

  # Trafic du site local en transit vers les serveurs.
  security_rule {
    name                         = "transit-site-local"
    priority                     = 100
    direction                    = "Outbound"
    access                       = "Allow"
    protocol                     = "*"
    source_address_prefixes      = local.internes
    source_port_range            = "*"
    destination_address_prefix   = local.serveurs.reseau
    destination_port_range       = "*"
  }

  # Règle présente uniquement pendant l'installation.
  dynamic "security_rule" {
    for_each = var.ssh_admin_cidr == null ? [] : [var.ssh_admin_cidr]
    content {
      name                       = "ssh-installation"
      priority                   = 120
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_address_prefix      = security_rule.value
      source_port_range          = "*"
      destination_address_prefix = "*"
      destination_port_range     = "22"
    }
  }
}

resource "azurerm_network_security_group" "serveurs" {
  name                = "nsg-serveurs"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name

  security_rule {
    name                       = "services-internes"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefixes    = concat(local.internes, [local.passerelle.reseau])
    source_port_range          = "*"
    destination_address_prefix = local.serveurs.reseau
    destination_port_ranges    = ["22", "80", "9100"]
  }

  security_rule {
    name                       = "ping-interne"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Icmp"
    source_address_prefixes    = concat(local.internes, [local.passerelle.reseau])
    source_port_range          = "*"
    destination_address_prefix = local.serveurs.reseau
    destination_port_range     = "*"
  }

  security_rule {
    name                       = "refuser-le-reste"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_address_prefix      = "*"
    source_port_range          = "*"
    destination_address_prefix = "*"
    destination_port_range     = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "passerelle" {
  subnet_id                 = azurerm_subnet.passerelle.id
  network_security_group_id = azurerm_network_security_group.passerelle.id
}

resource "azurerm_subnet_network_security_group_association" "serveurs" {
  subnet_id                 = azurerm_subnet.serveurs.id
  network_security_group_id = azurerm_network_security_group.serveurs.id
}

# --- Machines ---------------------------------------------------------------

resource "azurerm_public_ip" "passerelle" {
  name                = "pip-passerelle"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "passerelle" {
  name                  = "nic-passerelle"
  location              = azurerm_resource_group.site.location
  resource_group_name   = azurerm_resource_group.site.name
  ip_forwarding_enabled = true

  ip_configuration {
    name                          = "principale"
    subnet_id                     = azurerm_subnet.passerelle.id
    private_ip_address_allocation = "Static"
    private_ip_address            = local.passerelle.ip
    public_ip_address_id          = azurerm_public_ip.passerelle.id
  }
}

resource "azurerm_network_interface" "web" {
  name                = "nic-web"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name

  ip_configuration {
    name                          = "principale"
    subnet_id                     = azurerm_subnet.serveurs.id
    private_ip_address_allocation = "Static"
    private_ip_address            = local.serveurs.ip
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  for_each = {
    passerelle = azurerm_network_interface.passerelle.id
    web        = azurerm_network_interface.web.id
  }

  name                  = "vm-${each.key}"
  location              = azurerm_resource_group.site.location
  resource_group_name   = azurerm_resource_group.site.name
  size                  = var.taille_vm
  admin_username        = var.utilisateur
  network_interface_ids = [each.value]

  admin_ssh_key {
    username   = var.utilisateur
    public_key = var.cle_ssh_publique
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Debian"
    offer     = "debian-13"
    sku       = "13-gen2"
    version   = "latest"
  }
}

# --- Maîtrise des coûts -----------------------------------------------------

resource "azurerm_dev_test_global_vm_shutdown_schedule" "soir" {
  for_each = azurerm_linux_virtual_machine.vm

  virtual_machine_id    = each.value.id
  location              = azurerm_resource_group.site.location
  enabled               = true
  daily_recurrence_time = "2300"
  timezone              = "Romance Standard Time"

  notification_settings {
    enabled = false
  }
}

resource "azurerm_consumption_budget_resource_group" "site" {
  name              = "budget-${var.prefixe}"
  resource_group_id = azurerm_resource_group.site.id
  amount            = var.budget_mensuel
  time_grain        = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00Z", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThan"
    threshold_type = "Actual"
    contact_emails = [var.email_budget]
  }

  lifecycle {
    ignore_changes = [time_period]
  }
}
