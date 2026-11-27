terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # O estado fica num Storage Account na Azure (criado pelo workflow de infra).
  # Os valores (resource group, storage account, container, key) são passados
  # no "terraform init" via -backend-config, então nada sensível fica no repositório.
  backend "azurerm" {}
}

provider "azurerm" {
  features {}

  # Credenciais vêm de variáveis de ambiente (ARM_CLIENT_ID, ARM_TENANT_ID,
  # ARM_SUBSCRIPTION_ID, ARM_USE_OIDC) definidas no GitHub Actions.
  resource_provider_registrations = "none"
  resource_providers_to_register  = ["Microsoft.Web"]
}
