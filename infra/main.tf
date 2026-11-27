resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_service_plan" "plan" {
  name                = "asp-${var.app_name}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  os_type             = "Linux"
  sku_name            = var.sku_name
  tags                = var.tags
}

resource "azurerm_linux_web_app" "app" {
  name                = var.app_name
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_service_plan.plan.location
  service_plan_id     = azurerm_service_plan.plan.id
  https_only          = true
  tags                = var.tags

  site_config {
    # "always_on" não é suportado no plano gratuito (F1)
    always_on        = var.sku_name == "F1" ? false : true
    app_command_line = "node server.js"
    ftps_state       = "Disabled"

    application_stack {
      node_version = "20-lts"
    }
  }

  app_settings = {
    # A aplicação não tem dependências: não precisa de build no servidor
    SCM_DO_BUILD_DURING_DEPLOYMENT = "false"
  }
}
