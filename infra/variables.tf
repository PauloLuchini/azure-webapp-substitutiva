variable "resource_group_name" {
  description = "Nome do Resource Group da aplicação"
  type        = string
  default     = "rg-substitutiva-webapp"
}

variable "location" {
  description = "Região da Azure"
  type        = string
  default     = "brazilsouth"
}

variable "app_name" {
  description = "Nome do Web App (precisa ser único globalmente: vira <app_name>.azurewebsites.net)"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{2,60}$", var.app_name))
    error_message = "Use apenas letras minúsculas, números e hífen (2 a 60 caracteres)."
  }
}

variable "sku_name" {
  description = "Plano do App Service (F1 = gratuito; use B1 se a assinatura não tiver cota de F1)"
  type        = string
  default     = "F1"
}

variable "tags" {
  description = "Tags aplicadas aos recursos"
  type        = map(string)
  default = {
    projeto    = "avaliacao-substitutiva"
    gerenciado = "terraform"
  }
}
