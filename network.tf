resource "azurerm_resource_group" "network" {
  name     = "rg-poc-network-cc-01"
  location = "canadacentral"

  tags = {
    Environment = "POC"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-poc-hub-cc-01"
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = ["10.10.0.0/16"]

  tags = {
    Environment = "POC"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_subnet" "workload" {
  name                 = "snet-workload-01"
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.1.0/24"]
}

resource "azurerm_subnet" "bastion" {
  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.network.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = ["10.10.250.0/26"]
}

resource "azurerm_network_security_group" "workload" {
  name                = "nsg-snet-workload-01"
  location            = azurerm_resource_group.network.location
  resource_group_name = azurerm_resource_group.network.name

  security_rule {
    name                       = "AllowSSHFromBastion"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.10.250.0/26"
    destination_address_prefix = "10.10.1.0/24"
  }

  tags = {
    Environment = "POC"
    ManagedBy   = "Terraform"
  }
}

resource "azurerm_subnet_network_security_group_association" "workload" {
  subnet_id                 = azurerm_subnet.workload.id
  network_security_group_id = azurerm_network_security_group.workload.id
}

import {
  to = azurerm_resource_group.existing
  id = "/subscriptions/9705c91f-9ee9-469b-a959-9cf5ccecacb3/resourceGroups/existing"
}

resource "azurerm_resource_group" "existing" {
  name     = "existing"
  location = "canadacentral"
}