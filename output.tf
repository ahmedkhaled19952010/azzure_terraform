output "location" {
  value = var.location

}
output "modified_at" {
  value = azurerm_resource_group.game-rg.tags

}
output "rg" {
  value = azurerm_resource_group.game-rg.name

}