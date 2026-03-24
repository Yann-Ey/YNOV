# Phase 3 - Network Security Groups
# Règles avec ASG comme source/destination = micro-segmentation Zero Trust
# Note : les règles avec ASG doivent être des ressources séparées (pas inline)

# ─── NSG WEB (SubnetWeb) ─────────────────────────────────────────────────────

resource "azurerm_network_security_group" "web" {
  name                = "nsg-web"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# Règle 100 : Autoriser HTTPS (443) depuis Internet vers asg-web
resource "azurerm_network_security_rule" "web_allow_https" {
  name                        = "Allow-HTTPS-Internet"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "Internet"
  destination_application_security_group_ids = [azurerm_application_security_group.web.id]
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Règle 200 : Autoriser TCP 8080 depuis asg-app vers asg-web
resource "azurerm_network_security_rule" "web_allow_8080_from_app" {
  name                       = "Allow-8080-from-App"
  priority                   = 200
  direction                  = "Inbound"
  access                     = "Allow"
  protocol                   = "Tcp"
  source_port_range          = "*"
  destination_port_range     = "8080"
  source_application_security_group_ids      = [azurerm_application_security_group.app.id]
  destination_application_security_group_ids = [azurerm_application_security_group.web.id]
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Règle 4000 : Bloquer TOUT le trafic entrant (Deny Any to Any)
resource "azurerm_network_security_rule" "web_deny_all_inbound" {
  name                        = "Deny-All-Inbound"
  priority                    = 4000
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# ── Règles supplémentaires requises par Application Gateway v2 ───────────────

# Health probes de l'App Gateway (ports de gestion Azure)
resource "azurerm_network_security_rule" "web_allow_appgw_probes" {
  name                        = "Allow-AppGW-GatewayManager"
  priority                    = 300
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "65200-65535"
  source_address_prefix       = "GatewayManager"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Health probes du Load Balancer Azure
resource "azurerm_network_security_rule" "web_allow_alb" {
  name                        = "Allow-AzureLoadBalancer"
  priority                    = 310
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "AzureLoadBalancer"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.web.name
}

# Association NSG Web → SubnetWeb
resource "azurerm_subnet_network_security_group_association" "web" {
  subnet_id                 = azurerm_subnet.prod_web.id
  network_security_group_id = azurerm_network_security_group.web.id
}

# ─── NSG DATA / DB (SubnetDB - CDE PCI-DSS) ──────────────────────────────────

resource "azurerm_network_security_group" "db" {
  name                = "nsg-db"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# Règle Inbound 100 : Autoriser UNIQUEMENT PostgreSQL (5432) depuis asg-app
resource "azurerm_network_security_rule" "db_allow_postgres" {
  name                       = "Allow-PostgreSQL-from-App"
  priority                   = 100
  direction                  = "Inbound"
  access                     = "Allow"
  protocol                   = "Tcp"
  source_port_range          = "*"
  destination_port_range     = "5432"
  source_application_security_group_ids      = [azurerm_application_security_group.app.id]
  destination_application_security_group_ids = [azurerm_application_security_group.db.id]
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.db.name
}

# Règle Inbound 4000 : Bloquer tout le trafic entrant
resource "azurerm_network_security_rule" "db_deny_all_inbound" {
  name                        = "Deny-All-Inbound"
  priority                    = 4000
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.db.name
}

# Règle Outbound 100 : Bloquer tout trafic sortant vers Internet (Service Tag)
resource "azurerm_network_security_rule" "db_deny_internet_outbound" {
  name                        = "Deny-Internet-Outbound"
  priority                    = 100
  direction                   = "Outbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "Internet"
  resource_group_name         = azurerm_resource_group.main.name
  network_security_group_name = azurerm_network_security_group.db.name
}

# Association NSG DB → SubnetDB
resource "azurerm_subnet_network_security_group_association" "db" {
  subnet_id                 = azurerm_subnet.data_db.id
  network_security_group_id = azurerm_network_security_group.db.id
}
