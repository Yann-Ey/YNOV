# Phase 2 - VPN Gateways BGP, Local Network Gateways & Connexions IPsec (IKEv2)
# /!\ Le déploiement des gateways prend 25 à 40 minutes

# ─── IPs PUBLIQUES ──────────────────────────────────────────────────────────

resource "azurerm_public_ip" "vpngw_hub" {
  name                = "pip-vpngw-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "vpngw_onprem" {
  name                = "pip-vpngw-onprem"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# ─── VPN GATEWAYS ───────────────────────────────────────────────────────────

# Gateway Hub - AS BGP 65001
resource "azurerm_virtual_network_gateway" "hub" {
  name                = "vpngw-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  type                = "Vpn"
  vpn_type            = "RouteBased"
  sku                 = "VpnGw1"
  enable_bgp          = true

  bgp_settings {
    asn = 65001
  }

  ip_configuration {
    name                          = "ipconfig-vpngw-hub"
    public_ip_address_id          = azurerm_public_ip.vpngw_hub.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.hub_gateway.id
  }
}

# Gateway OnPrem simulé - AS BGP 65002
resource "azurerm_virtual_network_gateway" "onprem" {
  name                = "vpngw-onprem"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  type                = "Vpn"
  vpn_type            = "RouteBased"
  sku                 = "VpnGw1"
  enable_bgp          = true

  bgp_settings {
    asn = 65002
  }

  ip_configuration {
    name                          = "ipconfig-vpngw-onprem"
    public_ip_address_id          = azurerm_public_ip.vpngw_onprem.id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = azurerm_subnet.onprem_gateway.id
  }
}

# ─── LOCAL NETWORK GATEWAYS ─────────────────────────────────────────────────
# Représentation logique de l'autre site (comme un routeur Cisco physique)

# Du point de vue du Hub → représente le site OnPrem
resource "azurerm_local_network_gateway" "lng_onprem" {
  name                = "lng-onprem"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  gateway_address     = azurerm_public_ip.vpngw_onprem.ip_address
  address_space       = ["10.10.0.0/16"]

  bgp_settings {
    asn                 = 65002
    bgp_peering_address = tolist(azurerm_virtual_network_gateway.onprem.bgp_settings[0].peering_addresses)[0].default_addresses[0]
  }
}

# Du point de vue du OnPrem → représente le Hub Azure
resource "azurerm_local_network_gateway" "lng_hub" {
  name                = "lng-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  gateway_address     = azurerm_public_ip.vpngw_hub.ip_address
  address_space       = ["10.0.0.0/16"]

  bgp_settings {
    asn                 = 65001
    bgp_peering_address = tolist(azurerm_virtual_network_gateway.hub.bgp_settings[0].peering_addresses)[0].default_addresses[0]
  }
}

# ─── CONNEXIONS IPsec IKEv2 avec BGP ────────────────────────────────────────
# Clé PSK : Z3r0Tru5t@Ynov2025!

resource "azurerm_virtual_network_gateway_connection" "hub_to_onprem" {
  name                = "conn-hub-to-onprem"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.hub.id
  local_network_gateway_id   = azurerm_local_network_gateway.lng_onprem.id
  shared_key                 = "Z3r0Tru5t@Ynov2025!"
  enable_bgp                 = true

  ipsec_policy {
    ike_encryption   = "AES256"
    ike_integrity    = "SHA256"
    dh_group         = "DHGroup14"
    ipsec_encryption = "AES256"
    ipsec_integrity  = "SHA256"
    pfs_group        = "PFS14"
    sa_lifetime      = 3600
    sa_datasize      = 102400000
  }
}

resource "azurerm_virtual_network_gateway_connection" "onprem_to_hub" {
  name                = "conn-onprem-to-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  type                       = "IPsec"
  virtual_network_gateway_id = azurerm_virtual_network_gateway.onprem.id
  local_network_gateway_id   = azurerm_local_network_gateway.lng_hub.id
  shared_key                 = "Z3r0Tru5t@Ynov2025!"
  enable_bgp                 = true

  ipsec_policy {
    ike_encryption   = "AES256"
    ike_integrity    = "SHA256"
    dh_group         = "DHGroup14"
    ipsec_encryption = "AES256"
    ipsec_integrity  = "SHA256"
    pfs_group        = "PFS14"
    sa_lifetime      = 3600
    sa_datasize      = 102400000
  }
}
