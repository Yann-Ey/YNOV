# Phase 6 - Sanctuarisation du PaaS (Private Endpoints)
# Accès public désactivé → les services PaaS ne sont accessibles que via IP privée

# ─── STORAGE ACCOUNT ────────────────────────────────────────────────────────

resource "azurerm_storage_account" "main" {
  name                          = "stzerotrust${var.unique_suffix}"  # Doit être unique globalement
  resource_group_name           = azurerm_resource_group.main.name
  location                      = azurerm_resource_group.main.location
  account_tier                  = "Standard"
  account_replication_type      = "LRS"
  account_kind                  = "StorageV2"
  min_tls_version               = "TLS1_2"

  # Désactiver intégralement l'accès public
  public_network_access_enabled = false
  allow_nested_items_to_be_public = false
}

# ─── AZURE SQL SERVER (Serveur logique) ──────────────────────────────────────

resource "azurerm_mssql_server" "main" {
  name                          = "sql-zerotrust-${var.unique_suffix}"  # Doit être unique globalement
  resource_group_name           = azurerm_resource_group.main.name
  location                      = azurerm_resource_group.main.location
  version                       = "12.0"
  administrator_login           = var.admin_username
  administrator_login_password  = var.admin_password
  minimum_tls_version           = "1.2"

  # Désactiver intégralement l'accès public
  public_network_access_enabled = false
}

# ─── PRIVATE DNS ZONES ───────────────────────────────────────────────────────
# Permet aux VMs de résoudre le FQDN du service → IP privée au lieu de l'IP publique Microsoft

resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows.net"
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_private_dns_zone" "sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = azurerm_resource_group.main.name
}

# Lien DNS Zone → Spoke-Data (pour que vm-db puisse résoudre en IP privée)
resource "azurerm_private_dns_zone_virtual_network_link" "blob_to_spoke_data" {
  name                  = "link-blob-spoke-data"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.spoke_data.id
  registration_enabled  = false
}

resource "azurerm_private_dns_zone_virtual_network_link" "sql_to_spoke_data" {
  name                  = "link-sql-spoke-data"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.sql.name
  virtual_network_id    = azurerm_virtual_network.spoke_data.id
  registration_enabled  = false
}

# Lien DNS Zone → Hub (pour résolution depuis SubnetMgmt)
resource "azurerm_private_dns_zone_virtual_network_link" "blob_to_hub" {
  name                  = "link-blob-hub"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.blob.name
  virtual_network_id    = azurerm_virtual_network.hub.id
  registration_enabled  = false
}

resource "azurerm_private_dns_zone_virtual_network_link" "sql_to_hub" {
  name                  = "link-sql-hub"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.sql.name
  virtual_network_id    = azurerm_virtual_network.hub.id
  registration_enabled  = false
}

# ─── PRIVATE ENDPOINTS ───────────────────────────────────────────────────────
# Placés dans SubnetDB du Spoke-Data → injecte une IP privée dans 10.2.1.0/24

resource "azurerm_private_endpoint" "blob" {
  name                = "pe-blob-storage"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.data_db.id

  private_service_connection {
    name                           = "psc-blob"
    private_connection_resource_id = azurerm_storage_account.main.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  # Enregistrement automatique dans la zone DNS privée
  private_dns_zone_group {
    name                 = "dns-group-blob"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }
}

resource "azurerm_private_endpoint" "sql" {
  name                = "pe-sql-server"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.data_db.id

  private_service_connection {
    name                           = "psc-sql"
    private_connection_resource_id = azurerm_mssql_server.main.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "dns-group-sql"
    private_dns_zone_ids = [azurerm_private_dns_zone.sql.id]
  }
}
