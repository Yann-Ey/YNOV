# =============================================================================
# MAIN - Provider & Backend Configuration
# Projet Cloud Shield - FinTech Global
# =============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "c2676a69-f01f-49c0-a4b3-8c90d6ec6fe7"
}

# Le Resource Group est deja cree via le portail Azure (abonnement etudiant)
data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}
