# =============================================================================
# VARIABLES - Projet Cloud Shield - FinTech Global
# Landing Zone Azure - Architecture Hub & Spoke
# =============================================================================

# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------
variable "resource_group_name" {
  description = "Nom du Resource Group existant"
  type        = string
  default     = "RG-Yann.EYHEREGARAY"
}

variable "location" {
  description = "Region Azure de deploiement"
  type        = string
  default     = "West Europe"
}

variable "project_prefix" {
  description = "Prefixe de nommage pour les ressources"
  type        = string
  default     = "cloudshield"
}

variable "tags" {
  description = "Tags communs a toutes les ressources"
  type        = map(string)
  default = {
    project  = "CloudShield"
    course   = "reseau"
    student  = "Yann.EYHEREGARAY"
    env      = "PoC"
  }
}

# -----------------------------------------------------------------------------
# Adressage reseau (IPAM) - conforme au DAT
# -----------------------------------------------------------------------------
variable "hub_vnet_cidr" {
  description = "CIDR du VNet Hub - services reseau centralises"
  type        = string
  default     = "10.0.0.0/16"
}

variable "spoke_prod_vnet_cidr" {
  description = "CIDR du VNet Spoke Production"
  type        = string
  default     = "10.3.0.0/16"
}

variable "spoke_devqa_vnet_cidr" {
  description = "CIDR du VNet Spoke Dev/QA"
  type        = string
  default     = "10.1.0.0/16"
}

variable "spoke_preprod_vnet_cidr" {
  description = "CIDR du VNet Spoke PreProd"
  type        = string
  default     = "10.2.0.0/16"
}

variable "lyon_onprem_cidr" {
  description = "CIDR du reseau On-Premise de l'agence de Lyon"
  type        = string
  default     = "192.168.1.0/24"
}

# -----------------------------------------------------------------------------
# Sous-reseaux Hub
# -----------------------------------------------------------------------------
variable "hub_subnets" {
  description = "Sous-reseaux du Hub (noms imposes par Azure pour certains)"
  type        = map(string)
  default = {
    "GatewaySubnet"        = "10.0.0.0/27"   # VPN Gateway (nom impose)
    "AzureFirewallSubnet"  = "10.0.1.0/24"   # Azure Firewall (nom impose, /26 min)
    "AzureBastionSubnet"   = "10.0.2.0/26"   # Azure Bastion (nom impose, /26 min)
    "Snet-WAF"             = "10.0.3.0/24"   # Application Gateway + WAF v2
  }
}

# -----------------------------------------------------------------------------
# Sous-reseaux Spoke (meme structure pour chaque environnement)
# -----------------------------------------------------------------------------
variable "spoke_subnets_offset" {
  description = "Mapping des sous-reseaux par tier applicatif (dernier octet du 3e byte)"
  type        = map(number)
  default = {
    "Snet-Web"     = 1   # Tier Presentation (ex: 10.3.1.0/24)
    "Snet-App"     = 2   # Tier Traitement (ex: 10.3.2.0/24)
    "Snet-DB"      = 3   # Tier Stockage (ex: 10.3.3.0/24)
    "Snet-PrivEnd" = 4   # Private Endpoints (ex: 10.3.4.0/24)
  }
}

# -----------------------------------------------------------------------------
# VMs PoC (tailles economiques pour Azure for Students)
# -----------------------------------------------------------------------------
variable "vm_size" {
  description = "Taille des VMs (B1s = la plus economique)"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "admin_username" {
  description = "Nom d'utilisateur admin (compte nominatif, pas root - R8 ANSSI)"
  type        = string
  default     = "admincloudshield"
}

variable "admin_password" {
  description = "Mot de passe admin pour le PoC (en prod: cle SSH uniquement)"
  type        = string
  default     = "CloudShield2024!"
  sensitive   = true
}

