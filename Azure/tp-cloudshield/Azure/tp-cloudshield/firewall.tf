# =============================================================================
# AZURE FIREWALL - Pare-feu centralise dans le Hub
# Repond a l'Exigence 4b (Flux Sortants / Egress) et Pratique E (R19, R22)
# Tout le trafic sortant des Spokes est force vers ce firewall via UDR
# =============================================================================

# IP publique dediee au Firewall
resource "azurerm_public_ip" "firewall" {
  name                = "${var.project_prefix}-pip-firewall"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# Azure Firewall (SKU Standard pour les regles applicatives L7)
resource "azurerm_firewall" "main" {
  name                = "${var.project_prefix}-fw"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  tags                = var.tags

  ip_configuration {
    name                 = "fw-ipconfig"
    subnet_id            = azurerm_subnet.hub["AzureFirewallSubnet"].id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }
}

# -----------------------------------------------------------------------------
# Regles Firewall - Collection de regles applicatives (L7 / FQDN)
# Filtrage egress en liste blanche : seules les MAJ sont autorisees
# -----------------------------------------------------------------------------
resource "azurerm_firewall_application_rule_collection" "allow_updates" {
  name                = "Allow-OS-Updates"
  azure_firewall_name = azurerm_firewall.main.name
  resource_group_name = data.azurerm_resource_group.main.name
  priority            = 100
  action              = "Allow"

  rule {
    name = "Allow-Ubuntu-Repos"
    source_addresses = [
      var.spoke_prod_vnet_cidr,
      var.spoke_devqa_vnet_cidr,
      var.spoke_preprod_vnet_cidr,
    ]
    target_fqdns = [
      "archive.ubuntu.com",
      "security.ubuntu.com",
      "*.ubuntu.com",
    ]
    protocol {
      port = "80"
      type = "Http"
    }
    protocol {
      port = "443"
      type = "Https"
    }
  }

  rule {
    name = "Allow-Windows-Update"
    source_addresses = [
      var.spoke_prod_vnet_cidr,
      var.spoke_devqa_vnet_cidr,
      var.spoke_preprod_vnet_cidr,
    ]
    target_fqdns = [
      "*.windowsupdate.com",
      "*.microsoft.com",
    ]
    protocol {
      port = "443"
      type = "Https"
    }
  }
}

# -----------------------------------------------------------------------------
# Regles Firewall - Collection de regles reseau (L3-L4)
# Deny all implicite : tout ce qui n'est pas explicitement autorise est bloque
# -----------------------------------------------------------------------------
resource "azurerm_firewall_network_rule_collection" "deny_all" {
  name                = "Deny-All-Egress"
  azure_firewall_name = azurerm_firewall.main.name
  resource_group_name = data.azurerm_resource_group.main.name
  priority            = 1000
  action              = "Deny"

  rule {
    name                  = "Deny-All-Internet"
    source_addresses      = ["10.0.0.0/8"]
    destination_addresses = ["0.0.0.0/0"]
    destination_ports     = ["*"]
    protocols             = ["Any"]
  }
}

# Activer les logs du Firewall vers Log Analytics (R36 ANSSI)
resource "azurerm_monitor_diagnostic_setting" "firewall" {
  name                       = "fw-diagnostics"
  target_resource_id         = azurerm_firewall.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "AzureFirewallApplicationRule"
  }

  enabled_log {
    category = "AzureFirewallNetworkRule"
  }

  metric {
    category = "AllMetrics"
  }
}
