# =============================================================================
# VPN GATEWAY + LOCAL NETWORK GATEWAY - Hybridation securisee Lyon
# Repond a l'Exigence 2 (Securite en transit) et Pratique C (R21, R25 ANSSI)
# Remplace le tunnel GRE en clair par un VPN IPsec/IKEv2
# Garantit : Confidentialite (AES-256) + Integrite (SHA-256) + Auth forte
# =============================================================================

# IP publique pour la VPN Gateway
resource "azurerm_public_ip" "vpngw" {
  name                = "${var.project_prefix}-pip-vpngw"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"] # Obligatoire pour les SKU AZ
  tags                = var.tags
}

# Azure VPN Gateway (SKU VpnGw1 = entree de gamme, suffisant pour le PoC)
resource "azurerm_virtual_network_gateway" "main" {
  name                = "${var.project_prefix}-vpngw"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  type     = "Vpn"
  vpn_type = "RouteBased"
  sku      = "VpnGw1AZ" # SKU zone-redundant (VpnGw1 non-AZ deprece)

  ip_configuration {
    name                          = "vpngw-ipconfig"
    public_ip_address_id          = azurerm_public_ip.vpngw.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.hub["GatewaySubnet"].id
  }
}

# Local Network Gateway = representation de l'agence de Lyon dans Azure
resource "azurerm_local_network_gateway" "lyon" {
  name                = "${var.project_prefix}-lgw-lyon"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  # IP publique du boitier VPN a Lyon (simulee pour le PoC)
  gateway_address = "1.2.3.4"

  # Plage reseau du LAN de Lyon
  address_space = [var.lyon_onprem_cidr] # 192.168.1.0/24
}

# Connexion VPN Site-to-Site IPsec/IKEv2
resource "azurerm_virtual_network_gateway_connection" "lyon" {
  name                       = "${var.project_prefix}-vpn-lyon"
  location                   = data.azurerm_resource_group.main.location
  resource_group_name        = data.azurerm_resource_group.main.name
  tags                       = var.tags

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.main.id
  local_network_gateway_id   = azurerm_local_network_gateway.lyon.id

  # Pre-Shared Key (PSK) forte pour l'authentification IKEv2
  shared_key = "Cl0udSh1eld-VPN-2024!SecureK3y"

  # Politique IPsec/IKE personnalisee pour conformite ANSSI
  ipsec_policy {
    sa_lifetime      = 3600           # Renouvellement SA toutes les heures
    sa_datasize      = 102400000      # 100 Go avant renouvellement
    ipsec_encryption = "AES256"       # Chiffrement AES-256
    ipsec_integrity  = "SHA256"       # Integrite SHA-256
    ike_encryption   = "AES256"       # IKE Phase 1 : AES-256
    ike_integrity    = "SHA256"       # IKE Phase 1 : SHA-256
    dh_group         = "DHGroup14"    # Diffie-Hellman groupe 14 (2048 bits)
    pfs_group        = "PFS2048"      # Perfect Forward Secrecy
  }
}
