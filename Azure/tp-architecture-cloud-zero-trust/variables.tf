variable "location" {
  description = "Région Azure"
  type        = string
  default     = "francecentral"
}

variable "resource_group_name" {
  description = "Nom du Resource Group"
  type        = string
  default     = "rg-zerotrust-prod"
}

variable "admin_username" {
  description = "Nom d'utilisateur admin des VMs"
  type        = string
  default     = "adminuser"
}

variable "admin_password" {
  description = "Mot de passe admin des VMs (doit respecter la complexité Azure)"
  type        = string
  sensitive   = true
  default     = "P@ssw0rd-Ynov2025!"
}

variable "vm_size" {
  description = "Taille des VMs (Standard_B1s = la plus petite, gratuite sur compte étudiant)"
  type        = string
  default     = "Standard_B1s"
}

variable "unique_suffix" {
  description = "Suffixe unique pour Storage Account et SQL Server (noms globaux Azure)"
  type        = string
  default     = "ynov2025"
  # /!\ Si terraform apply échoue avec 'name already taken', change ce suffixe
}
