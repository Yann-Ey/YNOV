# Phase 1 - Etape 6 : VNet Peerings bidirectionnels (Hub & Spoke)
# Gateway Transit activé côté Hub, Use Remote Gateway côté Spoke

# ─── HUB <-> SPOKE PROD ─────────────────────────────────────────────────────

resource "azurerm_virtual_network_peering" "hub_to_spoke_prod" {
  name                         = "peer-hub-to-spoke-prod"
  resource_group_name          = azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.hub.name
  remote_virtual_network_id    = azurerm_virtual_network.spoke_prod.id

  allow_forwarded_traffic      = true
  allow_gateway_transit        = true  # Le Hub partage sa VPN Gateway
  use_remote_gateways          = false
}

resource "azurerm_virtual_network_peering" "spoke_prod_to_hub" {
  name                         = "peer-spoke-prod-to-hub"
  resource_group_name          = azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.spoke_prod.name
  remote_virtual_network_id    = azurerm_virtual_network.hub.id

  allow_forwarded_traffic      = true
  allow_gateway_transit        = false
  use_remote_gateways          = true # Spoke utilise la VPN Gateway du Hub

  depends_on = [azurerm_virtual_network_gateway.hub]
}

# ─── HUB <-> SPOKE DATA ─────────────────────────────────────────────────────

resource "azurerm_virtual_network_peering" "hub_to_spoke_data" {
  name                         = "peer-hub-to-spoke-data"
  resource_group_name          = azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.hub.name
  remote_virtual_network_id    = azurerm_virtual_network.spoke_data.id

  allow_forwarded_traffic      = true
  allow_gateway_transit        = true  # Le Hub partage sa VPN Gateway
  use_remote_gateways          = false
}

resource "azurerm_virtual_network_peering" "spoke_data_to_hub" {
  name                         = "peer-spoke-data-to-hub"
  resource_group_name          = azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.spoke_data.name
  remote_virtual_network_id    = azurerm_virtual_network.hub.id

  allow_forwarded_traffic      = true
  allow_gateway_transit        = false
  use_remote_gateways          = true # Spoke utilise la VPN Gateway du Hub

  depends_on = [azurerm_virtual_network_gateway.hub]
}
