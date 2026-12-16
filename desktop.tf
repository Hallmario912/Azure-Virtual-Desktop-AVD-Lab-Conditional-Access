resource "azurerm_virtual_desktop_host_pool" "lab" {
  name                             = "hp-p21-avd"
  location                         = azurerm_resource_group.lab.location
  resource_group_name              = azurerm_resource_group.lab.name
  type                             = "Personal"
  load_balancer_type               = "Persistent"
  personal_desktop_assignment_type = "Direct"
  custom_rdp_properties            = "enablerdsaadauth:i:1;"
  tags                             = local.tags
}

resource "azurerm_virtual_desktop_workspace" "lab" {
  name                = "ws-p21-avd"
  friendly_name       = "Project 21 AVD"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags
}

resource "azurerm_virtual_desktop_application_group" "desktop" {
  name                = "dag-p21-avd"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  type                = "Desktop"
  host_pool_id        = azurerm_virtual_desktop_host_pool.lab.id
  tags                = local.tags
}

resource "azurerm_virtual_desktop_workspace_application_group_association" "desktop" {
  workspace_id         = azurerm_virtual_desktop_workspace.lab.id
  application_group_id = azurerm_virtual_desktop_application_group.desktop.id
}

resource "azurerm_role_assignment" "desktop_user" {
  scope                = azurerm_virtual_desktop_application_group.desktop.id
  role_definition_name = "Desktop Virtualization User"
  principal_id         = azuread_group.lab_users.object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "vm_user" {
  scope                = azurerm_windows_virtual_machine.host.id
  role_definition_name = "Virtual Machine User Login"
  principal_id         = azuread_group.lab_users.object_id
  principal_type       = "Group"
}

resource "azurerm_virtual_desktop_host_pool_registration_info" "lab" {
  hostpool_id     = azurerm_virtual_desktop_host_pool.lab.id
  expiration_date = timeadd(plantimestamp(), "24h")

  lifecycle {
    ignore_changes = [expiration_date]
  }
}
