# Phase 1 - Subnets

# ─── HUB ────────────────────────────────────────────────────────────────────
# Noms EXACTS imposés par Azure pour ses services managés

resource "azurerm_subnet" "hub_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.6.0/27"]
}

resource "azurerm_subnet" "hub_bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.5.0/26"]
}

resource "azurerm_subnet" "hub_firewall" {
  name                 = "AzureFirewallSubnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.0.0/26"]
}

resource "azurerm_subnet" "hub_mgmt" {
  name                 = "SubnetMgmt"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.0.4.0/24"]
}

# ─── SPOKE PRODUCTION ───────────────────────────────────────────────────────

resource "azurerm_subnet" "prod_web" {
  name                 = "SubnetWeb"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spoke_prod.name
  address_prefixes     = ["10.1.1.0/24"]
}

resource "azurerm_subnet" "prod_app" {
  name                 = "SubnetApp"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spoke_prod.name
  address_prefixes     = ["10.1.2.0/24"]
}

resource "azurerm_subnet" "prod_mgmt" {
  name                 = "SubnetMgmt"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spoke_prod.name
  address_prefixes     = ["10.1.3.0/24"]
}

# ─── SPOKE DATA (CDE PCI-DSS) ───────────────────────────────────────────────

resource "azurerm_subnet" "data_db" {
  name                 = "SubnetDB"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spoke_data.name
  address_prefixes     = ["10.2.1.0/24"]
}

resource "azurerm_subnet" "data_mgmt" {
  name                 = "SubnetMgmt"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spoke_data.name
  address_prefixes     = ["10.2.2.0/24"]
}

# ─── ON-PREMISE SIMULÉ ──────────────────────────────────────────────────────

resource "azurerm_subnet" "onprem_gateway" {
  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.onprem_sim.name
  address_prefixes     = ["10.10.6.0/27"]
}

resource "azurerm_subnet" "onprem_srv" {
  name                 = "SubnetSrv"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.onprem_sim.name
  address_prefixes     = ["10.10.1.0/24"]
}
