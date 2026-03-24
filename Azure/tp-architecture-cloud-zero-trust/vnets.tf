# Phase 1 - Etape 2/3/4/5 : Virtual Networks

# Hub
resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.0.0.0/16"]
}

# Spoke Production
resource "azurerm_virtual_network" "spoke_prod" {
  name                = "vnet-spoke-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.1.0.0/16"]
}

# Spoke Data (CDE PCI-DSS)
resource "azurerm_virtual_network" "spoke_data" {
  name                = "vnet-spoke-data"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.2.0.0/16"]
}

# On-Premise simulé
resource "azurerm_virtual_network" "onprem_sim" {
  name                = "vnet-onprem-sim"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.10.0.0/16"]
}
