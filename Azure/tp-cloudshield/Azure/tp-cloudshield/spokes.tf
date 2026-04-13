# =============================================================================
# SPOKE VNETS - Environnements metier isoles
# Repond a l'Exigence 1 (Topologie) et Exigence 3 (Micro-Segmentation)
# Chaque Spoke contient 4 sous-reseaux : Web, App, DB, PrivEnd
# =============================================================================

# -----------------------------------------------------------------------------
# Definition des Spokes en local pour eviter la repetition
# -----------------------------------------------------------------------------
locals {
  spokes = {
    "prod" = {
      cidr = var.spoke_prod_vnet_cidr
      name = "${var.project_prefix}-vnet-spoke-prod"
      base = "10.3"
    }
    "devqa" = {
      cidr = var.spoke_devqa_vnet_cidr
      name = "${var.project_prefix}-vnet-spoke-devqa"
      base = "10.1"
    }
    "preprod" = {
      cidr = var.spoke_preprod_vnet_cidr
      name = "${var.project_prefix}-vnet-spoke-preprod"
      base = "10.2"
    }
  }

  # Generation de tous les sous-reseaux pour tous les Spokes
  spoke_subnets = flatten([
    for spoke_key, spoke in local.spokes : [
      for subnet_name, offset in var.spoke_subnets_offset : {
        key         = "${spoke_key}-${subnet_name}"
        spoke_key   = spoke_key
        subnet_name = subnet_name
        cidr        = "${spoke.base}.${offset}.0/24"
      }
    ]
  ])
}

# -----------------------------------------------------------------------------
# VNets Spoke
# -----------------------------------------------------------------------------
resource "azurerm_virtual_network" "spokes" {
  for_each = local.spokes

  name                = each.value.name
  location            = data.azurerm_resource_group.main.location
  resource_group_name = data.azurerm_resource_group.main.name
  address_space       = [each.value.cidr]
  tags                = var.tags
}

# -----------------------------------------------------------------------------
# Sous-reseaux Spoke (Web, App, DB, PrivEnd pour chaque environnement)
# -----------------------------------------------------------------------------
resource "azurerm_subnet" "spokes" {
  for_each = { for s in local.spoke_subnets : s.key => s }

  name                 = each.value.subnet_name
  resource_group_name  = data.azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.spokes[each.value.spoke_key].name
  address_prefixes     = [each.value.cidr]
}
