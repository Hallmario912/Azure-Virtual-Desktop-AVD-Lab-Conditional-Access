resource "azurerm_network_interface" "host" {
  name                = "nic-p21-avd-01"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags

  ip_configuration {
    name                          = "private"
    subnet_id                     = azurerm_subnet.host.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "random_password" "local_admin" {
  length           = 24
  min_lower        = 2
  min_upper        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "!#%*-_"
}

resource "azurerm_windows_virtual_machine" "host" {
  name                  = "p21-avd-01"
  location              = azurerm_resource_group.lab.location
  resource_group_name   = azurerm_resource_group.lab.name
  size                  = "Standard_D2s_v6"
  license_type          = "Windows_Client"
  admin_username        = "p21localadmin"
  admin_password        = random_password.local_admin.result
  network_interface_ids = [azurerm_network_interface.host.id]
  secure_boot_enabled   = true
  vtpm_enabled          = true
  tags                  = local.tags

  identity {
    type = "SystemAssigned"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 128
  }

  source_image_reference {
    publisher = "MicrosoftWindowsDesktop"
    offer     = "windows-11"
    sku       = "win11-25h2-ent"
    version   = "latest"
  }

  depends_on = [
    azurerm_subnet_nat_gateway_association.host,
    azurerm_subnet_network_security_group_association.host,
  ]
}

resource "azurerm_virtual_machine_extension" "entra_join" {
  name                       = "AADLoginForWindows"
  virtual_machine_id         = azurerm_windows_virtual_machine.host.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADLoginForWindows"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  tags                       = local.tags

  depends_on = [azurerm_virtual_machine_extension.avd_registration]
}

resource "azurerm_virtual_machine_extension" "avd_registration" {
  name                       = "AVDSessionHostRegistration"
  virtual_machine_id         = azurerm_windows_virtual_machine.host.id
  publisher                  = "Microsoft.Powershell"
  type                       = "DSC"
  type_handler_version       = "2.73"
  auto_upgrade_minor_version = true
  tags                       = local.tags

  settings = jsonencode({
    modulesUrl            = "https://wvdportalstorageblob.blob.core.windows.net/galleryartifacts/Configuration_1.0.03419.1309.zip"
    configurationFunction = "Configuration.ps1\\AddSessionHost"
    properties = {
      HostPoolName             = azurerm_virtual_desktop_host_pool.lab.name
      aadJoin                  = true
      UseAgentDownloadEndpoint = true
    }
  })

  protected_settings = jsonencode({
    properties = {
      registrationInfoToken = azurerm_virtual_desktop_host_pool_registration_info.lab.token
    }
  })
}
