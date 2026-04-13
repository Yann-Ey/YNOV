# =============================================================================
# VMs PoC - Spoke Production (3 tiers)
# Deploiement de 3 VMs Linux pour demontrer la micro-segmentation Zero Trust
# Taille B1s (la plus economique) pour le budget Azure for Students
#
# DEMO SOUTENANCE :
#   - Depuis VM-Web : ping VM-DB -> ECHEC (NSG Deny)
#   - Depuis VM-Web : ssh VM-DB  -> ECHEC (NSG Deny)
#   - Depuis VM-Web : curl internet -> ECHEC (UDR -> Firewall -> Deny)
# =============================================================================

# -----------------------------------------------------------------------------
# NIC + VM Web (Tier Presentation) - associee a ASG-Web
# Pas d'IP publique (R28 ANSSI) -> acces via Bastion uniquement
# -----------------------------------------------------------------------------
resource "azurerm_network_interface" "vm_web" {
  name                = "${var.project_prefix}-nic-vm-web"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.spokes["prod-Snet-Web"].id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_application_security_group_association" "vm_web" {
  network_interface_id          = azurerm_network_interface.vm_web.id
  application_security_group_id = azurerm_application_security_group.web.id
}

resource "azurerm_linux_virtual_machine" "vm_web" {
  name                            = "${var.project_prefix}-vm-web"
  location                        = data.azurerm_resource_group.main.location
  resource_group_name             = data.azurerm_resource_group.main.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  network_interface_ids           = [azurerm_network_interface.vm_web.id]
  tags                            = var.tags

  # Authentification par mot de passe pour le PoC
  # En production : authentification par cle SSH uniquement (R13 ANSSI)
  admin_password                  = var.admin_password
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}

# -----------------------------------------------------------------------------
# NIC + VM App (Tier Traitement) - associee a ASG-App
# -----------------------------------------------------------------------------
resource "azurerm_network_interface" "vm_app" {
  name                = "${var.project_prefix}-nic-vm-app"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.spokes["prod-Snet-App"].id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_application_security_group_association" "vm_app" {
  network_interface_id          = azurerm_network_interface.vm_app.id
  application_security_group_id = azurerm_application_security_group.app.id
}

resource "azurerm_linux_virtual_machine" "vm_app" {
  name                            = "${var.project_prefix}-vm-app"
  location                        = data.azurerm_resource_group.main.location
  resource_group_name             = data.azurerm_resource_group.main.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  network_interface_ids           = [azurerm_network_interface.vm_app.id]
  tags                            = var.tags

  admin_password                  = var.admin_password
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}

# -----------------------------------------------------------------------------
# NIC + VM DB (Tier Stockage) - associee a ASG-DB
# Pas d'IP publique (correction de la Pratique B de l'audit)
# -----------------------------------------------------------------------------
resource "azurerm_network_interface" "vm_db" {
  name                = "${var.project_prefix}-nic-vm-db"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.spokes["prod-Snet-DB"].id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_application_security_group_association" "vm_db" {
  network_interface_id          = azurerm_network_interface.vm_db.id
  application_security_group_id = azurerm_application_security_group.db.id
}

resource "azurerm_linux_virtual_machine" "vm_db" {
  name                            = "${var.project_prefix}-vm-db"
  location                        = data.azurerm_resource_group.main.location
  resource_group_name             = data.azurerm_resource_group.main.name
  size                            = var.vm_size
  admin_username                  = var.admin_username
  network_interface_ids           = [azurerm_network_interface.vm_db.id]
  tags                            = var.tags

  admin_password                  = var.admin_password
  disable_password_authentication = false

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }
}
