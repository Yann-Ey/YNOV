# =============================================================================
# AZURE BASTION - Acces SSH/RDP securise sans IP publique
# Repond a la Pratique B (R28 ANSSI) - Reseau d'administration dedie
# Unique point d'entree pour administrer les VMs via le portail Azure
# =============================================================================

# IP publique dediee au Bastion
resource "azurerm_public_ip" "bastion" {
  name                = "${var.project_prefix}-pip-bastion"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# Azure Bastion (SKU Basic suffisant pour le PoC)
resource "azurerm_bastion_host" "main" {
  name                = "${var.project_prefix}-bastion"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku                 = "Basic"
  tags                = var.tags

  ip_configuration {
    name                 = "bastion-ipconfig"
    subnet_id            = azurerm_subnet.hub["AzureBastionSubnet"].id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }
}
