variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "source_image_reference" {
  type = object({
    publisher = string
    offer     = string
    sku       = string
    version   = string
  })
  default = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# Equivalent to t2.micro (1 vCPU, 1 GiB RAM)
variable "size" {
  type    = string
  default = "Standard_D2s_v7"
}

variable "subnet_id" {
  type = string
}

# Azure attaches one NSG per NIC (instead of a list like AWS)
variable "network_security_group_id" {
  type = string
}

variable "admin_ssh_public_key" {
  type = string
}

resource "azurerm_network_interface" "app_server" {
  name                = "nic-web"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "app_server" {
  network_interface_id      = azurerm_network_interface.app_server.id
  network_security_group_id = var.network_security_group_id
}

resource "azurerm_linux_virtual_machine" "app_server" {
  name                = "vm-web"
  resource_group_name = var.resource_group_name
  location            = var.location
  size                = var.size
  admin_username      = "azureuser"

  network_interface_ids = [
    azurerm_network_interface.app_server.id,
  ]

  admin_ssh_key {
    username   = "azureuser"
    public_key = var.admin_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = var.source_image_reference.publisher
    offer     = var.source_image_reference.offer
    sku       = var.source_image_reference.sku
    version   = var.source_image_reference.version
  }
}
