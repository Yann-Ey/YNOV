# =============================================================================
# STORAGE ACCOUNT + PRIVATE ENDPOINT + PRIVATE DNS
# Repond a l'Exigence 5 (Sanctuarisation des services PaaS)
# Le Storage Account n'expose AUCUN endpoint public
# Acces uniquement via Private Endpoint dans le Spoke Prod
# =============================================================================

# -----------------------------------------------------------------------------
# Storage Account pour les sauvegardes (accès public desactive)
# -----------------------------------------------------------------------------
resource "azurerm_storage_account" "backups" {
  name                     = "fintechbackups${substr(md5(data.azurerm_resource_group.main.id), 0, 6)}"
  location                 = data.azurerm_resource_group.main.location
  resource_group_name      = data.azurerm_resource_group.main.name
  account_tier             = "Standard"
  account_replication_type = "LRS" # Locally Redundant pour le PoC
  tags                     = var.tags

  # SECURITE : desactiver tout acces reseau public
  public_network_access_enabled = false

  network_rules {
    default_action = "Deny" # Deny all par defaut
  }
}

# -----------------------------------------------------------------------------
# Private Endpoint dans Snet-PrivEnd du Spoke Prod
# Cree une NIC privee (IP 10.3.4.x) connectee au Storage Account
# Le trafic ne quitte jamais le backbone prive Azure
# -----------------------------------------------------------------------------
resource "azurerm_private_endpoint" "storage" {
  name                = "${var.project_prefix}-pe-storage"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.spokes["prod-Snet-PrivEnd"].id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.project_prefix}-psc-storage"
    private_connection_resource_id = azurerm_storage_account.backups.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "storage-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }
}

# -----------------------------------------------------------------------------
# Private DNS Zone pour la resolution interne des Blob Storage
# Sans cette zone, les VMs resoudraient l'IP publique du Storage Account
# Avec cette zone : fintechbackups.blob.core.windows.net -> IP privee
# -----------------------------------------------------------------------------
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags
}

# Lier la zone DNS privee au Hub (pour que les services centralises resolvent)
resource "azurerm_private_dns_zone_virtual_network_link" "blob_hub" {
  name                  = "link-hub"
  resource_group_name   = data.azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.hub.id
  registration_enabled  = false
}

# Lier la zone DNS privee au Spoke Prod
resource "azurerm_private_dns_zone_virtual_network_link" "blob_prod" {
  name                  = "link-spoke-prod"
  resource_group_name   = data.azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.spokes["prod"].id
  registration_enabled  = false
}
