# Phase 5 - Azure Firewall (SKU Standard) + Firewall Policy
# Inspection L7 : les Spokes ne sortent pas directement sur Internet

# ─── IP PUBLIQUE FIREWALL ────────────────────────────────────────────────────

resource "azurerm_public_ip" "firewall" {
  name                = "pip-firewall"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# ─── AZURE FIREWALL ──────────────────────────────────────────────────────────

resource "azurerm_firewall" "main" {
  name                = "fw-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  firewall_policy_id  = azurerm_firewall_policy.main.id

  ip_configuration {
    name                 = "ipconfig-firewall"
    subnet_id            = azurerm_subnet.hub_firewall.id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }
}

# ─── FIREWALL POLICY ─────────────────────────────────────────────────────────

resource "azurerm_firewall_policy" "main" {
  name                = "fwpolicy-hub"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "Standard"
}

# ─── RULE COLLECTION GROUP ───────────────────────────────────────────────────

resource "azurerm_firewall_policy_rule_collection_group" "main" {
  name               = "rcg-hub"
  firewall_policy_id = azurerm_firewall_policy.main.id
  priority           = 100

  # ── Règles Réseau (Layer 4) ──────────────────────────────────────────────
  network_rule_collection {
    name     = "nrc-spoke-to-data"
    priority = 100
    action   = "Allow"

    rule {
      name                  = "Allow-App-to-DB-PostgreSQL"
      protocols             = ["TCP"]
      source_addresses      = ["10.1.2.0/24"]   # SubnetApp (Spoke-Prod)
      destination_addresses = ["10.2.1.0/24"]   # SubnetDB  (Spoke-Data)
      destination_ports     = ["5432"]
    }
  }

  # ── Règles Applicatives (Layer 7 / FQDN) ────────────────────────────────
  application_rule_collection {
    name     = "arc-spoke-internet"
    priority = 200
    action   = "Allow"

    rule {
      name = "Allow-Spokes-Ubuntu-Updates"
      protocols {
        type = "Http"
        port = 80
      }
      protocols {
        type = "Https"
        port = 443
      }
      source_addresses  = ["10.1.0.0/16", "10.2.0.0/16"]  # Tous les Spokes
      destination_fqdns = ["*.ubuntu.com"]
    }

    rule {
      name = "Allow-Spokes-WindowsUpdate"
      protocols {
        type = "Http"
        port = 80
      }
      protocols {
        type = "Https"
        port = 443
      }
      source_addresses  = ["10.1.0.0/16", "10.2.0.0/16"]
      destination_fqdns = ["*.windowsupdate.com"]
    }
  }
}
