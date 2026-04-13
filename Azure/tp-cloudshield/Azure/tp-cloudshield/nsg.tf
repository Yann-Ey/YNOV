# =============================================================================
# NETWORK SECURITY GROUPS (NSG) - Micro-Segmentation Zero Trust
# Repond a l'Exigence 3 (Modele Zero Trust) et Regle ANSSI R19
# Politique : DENY ALL par defaut, autorisation explicite uniquement
# =============================================================================

# =============================================================================
# NSG - Spoke Production
# =============================================================================

# -----------------------------------------------------------------------------
# NSG Tier Web (Snet-Web) - Spoke Prod
# Autorise : flux entrants depuis App Gateway (WAF) + flux sortants vers App
# Refuse : tout le reste (deny all implicite + regles explicites)
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "prod_web" {
  name                = "${var.project_prefix}-nsg-prod-web"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  # Autoriser le trafic HTTPS entrant depuis le subnet WAF (App Gateway)
  security_rule {
    name                       = "Allow-WAF-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "10.0.3.0/24" # Snet-WAF du Hub
    destination_address_prefix = "10.3.1.0/24"
  }

  # Autoriser SSH depuis Azure Bastion (administration securisee - R28)
  security_rule {
    name                       = "Allow-Bastion-SSH"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.0.2.0/26" # AzureBastionSubnet
    destination_address_prefix = "10.3.1.0/24"
  }

  # Refuser tout autre trafic entrant
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Autoriser le flux Web -> App (TCP 8443) via ASG
  security_rule {
    name                                       = "Allow-Web-to-App"
    priority                                   = 100
    direction                                  = "Outbound"
    access                                     = "Allow"
    protocol                                   = "Tcp"
    source_port_range                          = "*"
    destination_port_range                     = "8443"
    source_application_security_group_ids      = [azurerm_application_security_group.web.id]
    destination_application_security_group_ids = [azurerm_application_security_group.app.id]
  }

  # ISOLATION TOTALE : Refuser Web -> DB (mouvement lateral impossible)
  security_rule {
    name                                       = "Deny-Web-to-DB"
    priority                                   = 200
    direction                                  = "Outbound"
    access                                     = "Deny"
    protocol                                   = "*"
    source_port_range                          = "*"
    destination_port_range                     = "*"
    source_application_security_group_ids      = [azurerm_application_security_group.web.id]
    destination_application_security_group_ids = [azurerm_application_security_group.db.id]
  }

  # Refuser tout acces Internet direct (force via UDR -> Firewall)
  security_rule {
    name                       = "Deny-Internet-Outbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

# -----------------------------------------------------------------------------
# NSG Tier App (Snet-App) - Spoke Prod
# Autorise : flux entrants depuis Web (8443) + flux sortants vers DB (3306)
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "prod_app" {
  name                = "${var.project_prefix}-nsg-prod-app"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  # Autoriser le flux Web -> App (TCP 8443) via ASG
  security_rule {
    name                                       = "Allow-Web-to-App"
    priority                                   = 100
    direction                                  = "Inbound"
    access                                     = "Allow"
    protocol                                   = "Tcp"
    source_port_range                          = "*"
    destination_port_range                     = "8443"
    source_application_security_group_ids      = [azurerm_application_security_group.web.id]
    destination_application_security_group_ids = [azurerm_application_security_group.app.id]
  }

  # Autoriser SSH depuis Azure Bastion
  security_rule {
    name                       = "Allow-Bastion-SSH"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.0.2.0/26"
    destination_address_prefix = "10.3.2.0/24"
  }

  # Refuser tout autre trafic entrant
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Autoriser App -> DB (TCP 3306 MySQL)
  security_rule {
    name                                       = "Allow-App-to-DB"
    priority                                   = 100
    direction                                  = "Outbound"
    access                                     = "Allow"
    protocol                                   = "Tcp"
    source_port_range                          = "*"
    destination_port_range                     = "3306"
    source_application_security_group_ids      = [azurerm_application_security_group.app.id]
    destination_application_security_group_ids = [azurerm_application_security_group.db.id]
  }

  # Refuser App -> Web (pas d'initiation de connexion inverse)
  security_rule {
    name                                       = "Deny-App-to-Web"
    priority                                   = 200
    direction                                  = "Outbound"
    access                                     = "Deny"
    protocol                                   = "*"
    source_port_range                          = "*"
    destination_port_range                     = "*"
    source_application_security_group_ids      = [azurerm_application_security_group.app.id]
    destination_application_security_group_ids = [azurerm_application_security_group.web.id]
  }

  # Refuser tout acces Internet direct
  security_rule {
    name                       = "Deny-Internet-Outbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

# -----------------------------------------------------------------------------
# NSG Tier DB (Snet-DB) - Spoke Prod
# Autorise : flux entrants depuis App (3306) uniquement
# Refuse : toute initiation de connexion sortante (DB ne contacte personne)
# -----------------------------------------------------------------------------
resource "azurerm_network_security_group" "prod_db" {
  name                = "${var.project_prefix}-nsg-prod-db"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  # Autoriser App -> DB (TCP 3306 MySQL)
  security_rule {
    name                                       = "Allow-App-to-DB"
    priority                                   = 100
    direction                                  = "Inbound"
    access                                     = "Allow"
    protocol                                   = "Tcp"
    source_port_range                          = "*"
    destination_port_range                     = "3306"
    source_application_security_group_ids      = [azurerm_application_security_group.app.id]
    destination_application_security_group_ids = [azurerm_application_security_group.db.id]
  }

  # Autoriser SSH depuis Azure Bastion
  security_rule {
    name                       = "Allow-Bastion-SSH"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.0.2.0/26"
    destination_address_prefix = "10.3.3.0/24"
  }

  # Refuser tout autre trafic entrant (Web ne peut PAS contacter la DB)
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Refuser DB -> Web (la DB ne doit jamais contacter le tier Web)
  security_rule {
    name                                       = "Deny-DB-to-Web"
    priority                                   = 100
    direction                                  = "Outbound"
    access                                     = "Deny"
    protocol                                   = "*"
    source_port_range                          = "*"
    destination_port_range                     = "*"
    source_application_security_group_ids      = [azurerm_application_security_group.db.id]
    destination_application_security_group_ids = [azurerm_application_security_group.web.id]
  }

  # Refuser DB -> App (la DB ne doit pas initier de connexions vers l'App)
  security_rule {
    name                                       = "Deny-DB-to-App"
    priority                                   = 200
    direction                                  = "Outbound"
    access                                     = "Deny"
    protocol                                   = "*"
    source_port_range                          = "*"
    destination_port_range                     = "*"
    source_application_security_group_ids      = [azurerm_application_security_group.db.id]
    destination_application_security_group_ids = [azurerm_application_security_group.app.id]
  }

  # Refuser tout acces Internet direct
  security_rule {
    name                       = "Deny-Internet-Outbound"
    priority                   = 4000
    direction                  = "Outbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }
}

# =============================================================================
# Association NSG -> Sous-reseaux (Spoke Prod)
# =============================================================================
resource "azurerm_subnet_network_security_group_association" "prod_web" {
  subnet_id                 = azurerm_subnet.spokes["prod-Snet-Web"].id
  network_security_group_id = azurerm_network_security_group.prod_web.id
}

resource "azurerm_subnet_network_security_group_association" "prod_app" {
  subnet_id                 = azurerm_subnet.spokes["prod-Snet-App"].id
  network_security_group_id = azurerm_network_security_group.prod_app.id
}

resource "azurerm_subnet_network_security_group_association" "prod_db" {
  subnet_id                 = azurerm_subnet.spokes["prod-Snet-DB"].id
  network_security_group_id = azurerm_network_security_group.prod_db.id
}
