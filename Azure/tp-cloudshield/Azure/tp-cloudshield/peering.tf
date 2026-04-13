# =============================================================================
# VNET PEERING - Connexion Hub <-> Spokes
# Repond a l'Exigence 1 (Topologie & Centralisation)
# Le peering est bidirectionnel : il faut creer les deux sens
# allow_gateway_transit sur le Hub permet le partage de la VPN Gateway
# =============================================================================

# -----------------------------------------------------------------------------
# Peering Hub -> Spokes
# allow_gateway_transit = true : le Hub partage sa VPN Gateway avec les Spokes
# Les Spokes peuvent communiquer avec Lyon via le tunnel VPN du Hub
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network_peering" "hub_to_spokes" {
  for_each = local.spokes

  name                         = "peer-hub-to-${each.key}"
  resource_group_name          = data.azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.hub.name
  remote_virtual_network_id    = azurerm_virtual_network.spokes[each.key].id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = true

  depends_on = [azurerm_virtual_network_gateway.main]
}

# -----------------------------------------------------------------------------
# Peering Spokes -> Hub
# use_remote_gateways = true : les Spokes utilisent la VPN Gateway du Hub
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network_peering" "spokes_to_hub" {
  for_each = local.spokes

  name                         = "peer-${each.key}-to-hub"
  resource_group_name          = data.azurerm_resource_group.main.name
  virtual_network_name         = azurerm_virtual_network.spokes[each.key].name
  remote_virtual_network_id    = azurerm_virtual_network.hub.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  use_remote_gateways          = true

  depends_on = [azurerm_virtual_network_gateway.main]
}
