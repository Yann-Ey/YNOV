# =============================================================================
# OUTPUTS - Informations utiles apres le deploiement
# =============================================================================

output "hub_vnet_id" {
  description = "ID du VNet Hub"
  value       = azurerm_virtual_network.hub.id
}

output "spoke_vnet_ids" {
  description = "IDs des VNets Spoke"
  value       = { for k, v in azurerm_virtual_network.spokes : k => v.id }
}

output "firewall_private_ip" {
  description = "IP privee du Firewall (cible des UDR)"
  value       = azurerm_firewall.main.ip_configuration[0].private_ip_address
}

output "firewall_public_ip" {
  description = "IP publique du Firewall"
  value       = azurerm_public_ip.firewall.ip_address
}

output "appgw_public_ip" {
  description = "IP publique de l'Application Gateway (point d'entree web)"
  value       = azurerm_public_ip.appgw.ip_address
}

output "vpn_gateway_public_ip" {
  description = "IP publique de la VPN Gateway (connexion Lyon)"
  value       = azurerm_public_ip.vpngw.ip_address
}

output "bastion_name" {
  description = "Nom du Bastion (acces SSH via portail Azure)"
  value       = azurerm_bastion_host.main.name
}

output "storage_account_name" {
  description = "Nom du Storage Account (sauvegardes)"
  value       = azurerm_storage_account.backups.name
}

output "private_endpoint_ip" {
  description = "IP privee du Private Endpoint Storage"
  value       = azurerm_private_endpoint.storage.private_service_connection[0].private_ip_address
}

output "log_analytics_workspace_id" {
  description = "ID du Log Analytics Workspace (journalisation centralisee)"
  value       = azurerm_log_analytics_workspace.main.id
}

# VMs - IPs privees pour les tests de connectivite
output "vm_web_private_ip" {
  description = "IP privee de la VM Web (pour tests de micro-segmentation)"
  value       = azurerm_network_interface.vm_web.private_ip_address
}

output "vm_app_private_ip" {
  description = "IP privee de la VM App"
  value       = azurerm_network_interface.vm_app.private_ip_address
}

output "vm_db_private_ip" {
  description = "IP privee de la VM DB (cible des tests d'isolation)"
  value       = azurerm_network_interface.vm_db.private_ip_address
}
