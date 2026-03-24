# Phase 8 - Application Gateway v2 avec WAF (OWASP 3.2 Prevention)
# Point d'entrée unique pour l'application web, protégé contre SQLi/XSS

# ─── IP PUBLIQUE APP GATEWAY ─────────────────────────────────────────────────

resource "azurerm_public_ip" "app_gateway" {
  name                = "pip-appgw"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# ─── WAF POLICY (OWASP 3.2 mode Prévention) ─────────────────────────────────

resource "azurerm_web_application_firewall_policy" "main" {
  name                = "waf-policy-owasp32"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  policy_settings {
    enabled                     = true
    mode                        = "Prevention"   # Bloque (ne se contente pas de détecter)
    request_body_check          = true
    file_upload_limit_in_mb     = 100
    max_request_body_size_in_kb = 128
  }

  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = "3.2"
    }
  }
}

# ─── APPLICATION GATEWAY v2 ──────────────────────────────────────────────────

locals {
  appgw_frontend_port_name         = "fp-http"
  appgw_frontend_ip_name           = "feip-public"
  appgw_backend_pool_name          = "bap-web"
  appgw_backend_http_settings_name = "bhs-web"
  appgw_listener_name              = "hl-http"
  appgw_routing_rule_name          = "rrr-web"
  appgw_ip_config_name             = "ipconfig-appgw"
}

resource "azurerm_application_gateway" "main" {
  name                = "appgw-web"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  sku {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = 1
  }

  # Associer la WAF Policy
  firewall_policy_id = azurerm_web_application_firewall_policy.main.id

  # Placé dans SubnetWeb
  gateway_ip_configuration {
    name      = local.appgw_ip_config_name
    subnet_id = azurerm_subnet.prod_web.id
  }

  frontend_port {
    name = local.appgw_frontend_port_name
    port = 80
  }

  frontend_ip_configuration {
    name                 = local.appgw_frontend_ip_name
    public_ip_address_id = azurerm_public_ip.app_gateway.id
  }

  # Backend pool → IP privée de vm-web
  backend_address_pool {
    name         = local.appgw_backend_pool_name
    ip_addresses = [azurerm_network_interface.web.private_ip_address]
  }

  backend_http_settings {
    name                  = local.appgw_backend_http_settings_name
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 60
  }

  http_listener {
    name                           = local.appgw_listener_name
    frontend_ip_configuration_name = local.appgw_frontend_ip_name
    frontend_port_name             = local.appgw_frontend_port_name
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = local.appgw_routing_rule_name
    rule_type                  = "Basic"
    priority                   = 100
    http_listener_name         = local.appgw_listener_name
    backend_address_pool_name  = local.appgw_backend_pool_name
    backend_http_settings_name = local.appgw_backend_http_settings_name
  }
}
