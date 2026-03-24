# Outputs utiles pour les phases suivantes

output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "hub_vnet_id" {
  value = azurerm_virtual_network.hub.id
}

output "spoke_prod_vnet_id" {
  value = azurerm_virtual_network.spoke_prod.id
}

output "spoke_data_vnet_id" {
  value = azurerm_virtual_network.spoke_data.id
}

output "onprem_sim_vnet_id" {
  value = azurerm_virtual_network.onprem_sim.id
}

output "hub_gateway_subnet_id" {
  value = azurerm_subnet.hub_gateway.id
}

output "hub_firewall_subnet_id" {
  value = azurerm_subnet.hub_firewall.id
}

output "hub_bastion_subnet_id" {
  value = azurerm_subnet.hub_bastion.id
}

output "prod_web_subnet_id" {
  value = azurerm_subnet.prod_web.id
}

output "prod_app_subnet_id" {
  value = azurerm_subnet.prod_app.id
}

output "data_db_subnet_id" {
  value = azurerm_subnet.data_db.id
}

output "vpngw_hub_public_ip" {
  value = azurerm_public_ip.vpngw_hub.ip_address
}

output "vpngw_onprem_public_ip" {
  value = azurerm_public_ip.vpngw_onprem.ip_address
}

output "firewall_private_ip" {
  description = "IP privée du Firewall (next-hop des UDR)"
  value       = azurerm_firewall.main.ip_configuration[0].private_ip_address
}

output "vpngw_hub_bgp_asn" {
  value = azurerm_virtual_network_gateway.hub.bgp_settings[0].asn
}

output "vpngw_hub_bgp_peering_address" {
  value = tolist(azurerm_virtual_network_gateway.hub.bgp_settings[0].peering_addresses)[0].default_addresses[0]
}
