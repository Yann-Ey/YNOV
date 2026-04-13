# =============================================================================
# APPLICATION SECURITY GROUPS (ASG)
# Repond a l'Exigence 3c (Contrainte d'elasticite)
# Les ASG permettent de creer des regles NSG basees sur des groupes logiques
# au lieu d'adresses IP statiques -> scalabilite sans modifier les regles
# =============================================================================

# ASG pour le tier Presentation (Web/Nginx)
resource "azurerm_application_security_group" "web" {
  name                = "${var.project_prefix}-asg-web"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags
}

# ASG pour le tier Traitement (App)
resource "azurerm_application_security_group" "app" {
  name                = "${var.project_prefix}-asg-app"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags
}

# ASG pour le tier Stockage (DB/MySQL)
resource "azurerm_application_security_group" "db" {
  name                = "${var.project_prefix}-asg-db"
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  tags                = var.tags
}
