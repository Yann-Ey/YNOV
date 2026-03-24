# Phase 5 - UDR (User Defined Routes) : Routage forcé vers le Firewall
# Tout le trafic des Spokes passe par le Firewall du Hub avant de sortir

# ─── ROUTE TABLE ─────────────────────────────────────────────────────────────

resource "azurerm_route_table" "spoke_to_hub" {
  name                          = "rt-spoke-to-hub"
  location                      = azurerm_resource_group.main.location
  resource_group_name           = azurerm_resource_group.main.name
  disable_bgp_route_propagation = false
}

# Route 0.0.0.0/0 → IP privée du Firewall (force tout le trafic vers le FW)
resource "azurerm_route" "force_to_firewall" {
  name                   = "force-to-firewall"
  resource_group_name    = azurerm_resource_group.main.name
  route_table_name       = azurerm_route_table.spoke_to_hub.name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = azurerm_firewall.main.ip_configuration[0].private_ip_address
}

# ─── ASSOCIATIONS : Route Table → Subnets applicatifs des Spokes ─────────────

# /!\ SubnetWeb n'a PAS d'UDR : App Gateway v2 ne supporte pas next-hop VirtualAppliance
# L'App Gateway est le point d'entrée, elle n'a pas besoin de transiter par le Firewall

resource "azurerm_subnet_route_table_association" "prod_app" {
  subnet_id      = azurerm_subnet.prod_app.id
  route_table_id = azurerm_route_table.spoke_to_hub.id
}

resource "azurerm_subnet_route_table_association" "data_db" {
  subnet_id      = azurerm_subnet.data_db.id
  route_table_id = azurerm_route_table.spoke_to_hub.id
}
