# =============================================================================
# HUB VNET - Services reseau centralises
# Repond a l'Exigence 1 (Topologie & Centralisation)
# Contient : Firewall, VPN Gateway, Bastion, WAF
# =============================================================================

# -----------------------------------------------------------------------------
# VNet Hub (10.0.0.0/16)
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "hub" {
  name                = "${var.project_prefix}-vnet-hub"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  address_space       = [var.hub_vnet_cidr]
  tags                = var.tags
}

# -----------------------------------------------------------------------------
# Sous-reseaux du Hub
# Les noms GatewaySubnet, AzureFirewallSubnet, AzureBastionSubnet sont
# imposes par Azure pour les services managés correspondants
# -----------------------------------------------------------------------------
resource "azurerm_subnet" "hub" {
  for_each = var.hub_subnets

  name                 = each.key
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [each.value]
}

# -----------------------------------------------------------------------------
# Log Analytics Workspace - Journalisation centralisee
# Repond a la Pratique D (Tracabilite) - Regle ANSSI R36
# Retention 30 jours (PoC) - 365 jours en production pour PCI-DSS
# -----------------------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "main" {
  name                = "${var.project_prefix}-law"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}
