#1)create resource group
resource "azurerm_resource_group" "game-rg" {
  name     = "game-rg"
  location = var.location
  tags     = { modified_at = local.formated_date }
}
#2)create Vnet
resource "azurerm_virtual_network" "game-vnet" {
  resource_group_name = azurerm_resource_group.game-rg.name
  name                = "game-vnet"
  location            = var.location
  address_space       = ["10.0.0.0/16"]
  tags = {
    modified_at = local.formated_date
  }
}
#3)create subnet
resource "azurerm_subnet" "game-subnet" {
  resource_group_name  = azurerm_resource_group.game-rg.name
  name                 = "game-subnet"
  virtual_network_name = azurerm_virtual_network.game-vnet.name
  address_prefixes     = ["10.0.0.0/24"]
}
