# =============================================================================
# APPLICATION GATEWAY + WAF v2 - Protection des flux entrants
# Repond a l'Exigence 4a (Flux Entrants) et Pratique A (R23 ANSSI)
# Reverse proxy L7 + Web Application Firewall (OWASP 3.2)
# Seul point d'entree depuis Internet vers l'application
# =============================================================================

# IP publique pour l'Application Gateway (point d'entree Internet)
resource "azurerm_public_ip" "appgw" {
  name                = "${var.project_prefix}-pip-appgw"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# Application Gateway avec WAF v2
resource "azurerm_application_gateway" "main" {
  name                = "${var.project_prefix}-appgw"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags

  sku {
    name     = "WAF_v2"
    tier     = "WAF_v2"
    capacity = 1 # 1 instance pour le PoC (minimum)
  }

  gateway_ip_configuration {
    name      = "appgw-ip-config"
    subnet_id = azurerm_subnet.hub["Snet-WAF"].id
  }

  # Frontend : IP publique exposee sur Internet
  frontend_ip_configuration {
    name                 = "appgw-frontend-ip"
    public_ip_address_id = azurerm_public_ip.appgw.id
  }

  # Port d'ecoute HTTP (80) - en production : HTTPS 443 avec certificat TLS
  frontend_port {
    name = "http-port"
    port = 80
  }

  # Listener HTTP - ecoute les requetes entrantes
  http_listener {
    name                           = "http-listener"
    frontend_ip_configuration_name = "appgw-frontend-ip"
    frontend_port_name             = "http-port"
    protocol                       = "Http"
  }

  # Backend pool : pointe vers les VMs Web du Spoke Prod (Snet-Web)
  backend_address_pool {
    name = "prod-web-backend"
  }

  # Parametres HTTP du backend
  backend_http_settings {
    name                  = "http-settings"
    cookie_based_affinity = "Disabled"
    port                  = 80
    protocol              = "Http"
    request_timeout       = 30
  }

  # Regle de routage : listener -> backend
  request_routing_rule {
    name                       = "rule-http"
    priority                   = 1
    rule_type                  = "Basic"
    http_listener_name         = "http-listener"
    backend_address_pool_name  = "prod-web-backend"
    backend_http_settings_name = "http-settings"
  }

  # ==========================================================================
  # WAF Configuration - OWASP 3.2
  # Mode Prevention : bloque activement les attaques (SQLi, XSS, CSRF...)
  # ==========================================================================
  waf_configuration {
    enabled          = true
    firewall_mode    = "Prevention" # Bloque les attaques (pas juste Detection)
    rule_set_type    = "OWASP"
    rule_set_version = "3.2"
  }

  # Politique TLS moderne (exigee par Azure, versions deprecees refusees)
  ssl_policy {
    policy_type = "Predefined"
    policy_name = "AppGwSslPolicy20220101"
  }
}
