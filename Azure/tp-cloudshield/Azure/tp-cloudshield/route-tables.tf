# =============================================================================
# ROUTE TABLES (UDR) - Forced Tunneling vers Azure Firewall
# Repond a l'Exigence 4b (Flux Sortants / Egress)
# et a la Pratique E (Filtrage sortant ouvert) - Regles ANSSI R19, R22
#
# Principe : remplacer la route systeme 0.0.0.0/0 -> Internet
# par une UDR 0.0.0.0/0 -> Azure Firewall (10.0.1.4)
# Ainsi, tout le trafic sortant des Spokes passe par le pare-feu centralise
# =============================================================================

# -----------------------------------------------------------------------------
# Route Table pour les sous-reseaux du Spoke Production
# -----------------------------------------------------------------------------
resource "azurerm_route_table" "spoke_prod" {
  name                          = "${var.project_prefix}-rt-spoke-prod"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
  tags                          = var.tags

  # Desactiver la propagation BGP pour garder le controle total du routage
  bgp_route_propagation_enabled = false

  # Route par defaut : tout le trafic Internet -> Azure Firewall
  # Le routage vers le Hub (10.0.0.0/16) est gere automatiquement par le VNet Peering
  route {
    name                   = "Route-to-Firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.0.1.4" # IP privee de l'Azure Firewall
  }
}

# -----------------------------------------------------------------------------
# Route Table pour les sous-reseaux du Spoke Dev/QA
# -----------------------------------------------------------------------------
resource "azurerm_route_table" "spoke_devqa" {
  name                          = "${var.project_prefix}-rt-spoke-devqa"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
  tags                          = var.tags
  bgp_route_propagation_enabled = false

  route {
    name                   = "Route-to-Firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.0.1.4"
  }
}

# -----------------------------------------------------------------------------
# Route Table pour les sous-reseaux du Spoke PreProd
# -----------------------------------------------------------------------------
resource "azurerm_route_table" "spoke_preprod" {
  name                          = "${var.project_prefix}-rt-spoke-preprod"
  location                      = data.azurerm_resource_group.main.location
  resource_group_name           = data.azurerm_resource_group.main.name
  tags                          = var.tags
  bgp_route_propagation_enabled = false

  route {
    name                   = "Route-to-Firewall"
    address_prefix         = "0.0.0.0/0"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.0.1.4"
  }
}

# =============================================================================
# Association Route Tables -> Sous-reseaux Spoke Prod
# On associe la UDR a chaque sous-reseau applicatif (Web, App, DB)
# =============================================================================
resource "azurerm_subnet_route_table_association" "prod_web" {
  subnet_id      = azurerm_subnet.spokes["prod-Snet-Web"].id
  route_table_id = azurerm_route_table.spoke_prod.id
}

resource "azurerm_subnet_route_table_association" "prod_app" {
  subnet_id      = azurerm_subnet.spokes["prod-Snet-App"].id
  route_table_id = azurerm_route_table.spoke_prod.id
}

resource "azurerm_subnet_route_table_association" "prod_db" {
  subnet_id      = azurerm_subnet.spokes["prod-Snet-DB"].id
  route_table_id = azurerm_route_table.spoke_prod.id
}

# =============================================================================
# Association Route Tables -> Sous-reseaux Spoke Dev/QA
# =============================================================================
resource "azurerm_subnet_route_table_association" "devqa_web" {
  subnet_id      = azurerm_subnet.spokes["devqa-Snet-Web"].id
  route_table_id = azurerm_route_table.spoke_devqa.id
}

resource "azurerm_subnet_route_table_association" "devqa_app" {
  subnet_id      = azurerm_subnet.spokes["devqa-Snet-App"].id
  route_table_id = azurerm_route_table.spoke_devqa.id
}

resource "azurerm_subnet_route_table_association" "devqa_db" {
  subnet_id      = azurerm_subnet.spokes["devqa-Snet-DB"].id
  route_table_id = azurerm_route_table.spoke_devqa.id
}

# =============================================================================
# Association Route Tables -> Sous-reseaux Spoke PreProd
# =============================================================================
resource "azurerm_subnet_route_table_association" "preprod_web" {
  subnet_id      = azurerm_subnet.spokes["preprod-Snet-Web"].id
  route_table_id = azurerm_route_table.spoke_preprod.id
}

resource "azurerm_subnet_route_table_association" "preprod_app" {
  subnet_id      = azurerm_subnet.spokes["preprod-Snet-App"].id
  route_table_id = azurerm_route_table.spoke_preprod.id
}

resource "azurerm_subnet_route_table_association" "preprod_db" {
  subnet_id      = azurerm_subnet.spokes["preprod-Snet-DB"].id
  route_table_id = azurerm_route_table.spoke_preprod.id
}
