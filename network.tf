locals {
  location = "eastus2"
  tags     = { Project = "21-AVD" }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-p21-avd-eus2"
  location = local.location
  tags     = local.tags
}

resource "azurerm_virtual_network" "lab" {
  name                = "vnet-p21-avd-eus2"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  address_space       = ["10.21.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "host" {
  name                            = "snet-session-host"
  resource_group_name             = azurerm_resource_group.lab.name
  virtual_network_name            = azurerm_virtual_network.lab.name
  address_prefixes                = ["10.21.1.0/24"]
  default_outbound_access_enabled = false
}

resource "azurerm_network_security_group" "host" {
  name                = "nsg-p21-avd-host"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  tags                = local.tags

  security_rule {
    name                       = "DenyInboundRdp"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "host" {
  subnet_id                 = azurerm_subnet.host.id
  network_security_group_id = azurerm_network_security_group.host.id
}

resource "azurerm_public_ip" "nat" {
  name                = "pip-p21-avd-nat"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.tags
}

resource "azurerm_nat_gateway" "lab" {
  name                = "nat-p21-avd"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  sku_name            = "Standard"
  tags                = local.tags
}

resource "azurerm_nat_gateway_public_ip_association" "lab" {
  nat_gateway_id       = azurerm_nat_gateway.lab.id
  public_ip_address_id = azurerm_public_ip.nat.id
}

resource "azurerm_subnet_nat_gateway_association" "host" {
  subnet_id      = azurerm_subnet.host.id
  nat_gateway_id = azurerm_nat_gateway.lab.id

  depends_on = [azurerm_nat_gateway_public_ip_association.lab]
}
