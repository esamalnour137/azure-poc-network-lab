terraform {
  required_version = ">= 1.5.0"

  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "tfstatei6hvkc"
    container_name       = "tfstate"
    key                  = "prod.terraform.tfstate"
    use_azuread_auth     = true
  }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }

  }
}

provider "azurerm" {
  features {}
}

# 1. Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-d2sv7-demo1307"
  location = "canadaeast"
}

# 2. Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "vnet-d2sv7-demo"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
}

# 3. Subnet
resource "azurerm_subnet" "main" {
  name                 = "snet-web"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4. Network Security Group (Allows SSH)
resource "azurerm_network_security_group" "vm" {
  name                = "nsg-vm-d2sv7"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name                       = "AllowSSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*" # Replace with your public IP CIDR (e.g., "203.0.113.10/32") for production
    destination_address_prefix = "*"
  }
}

# 5. Generate SSH Key Pair
resource "tls_private_key" "ssh" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_file" "private_key" {
  content         = tls_private_key.ssh.private_key_pem
  filename        = "${path.module}/id_rsa_d2sv7.pem"
  file_permission = "0600"
}

# 6. Original VM Networking & Compute (vm-d2sv7-01)
resource "azurerm_public_ip" "vm" {
  name                = "pip-vm-d2sv7"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-vm-d2sv7"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm.id
  }
}

resource "azurerm_network_interface_security_group_association" "vm" {
  network_interface_id      = azurerm_network_interface.vm.id
  network_security_group_id = azurerm_network_security_group.vm.id
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                            = "vm-d2sv7-01"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  size                            = "Standard_D2s_v7"
  admin_username                  = "azureuser"
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.vm.id,
  ]

  admin_ssh_key {
    username   = "azureuser"
    public_key = tls_private_key.ssh.public_key_openssh
  }

  os_disk {
    name                 = "osdisk-vm-d2sv7-01"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  tags = {
    environment = "terraform.workspace"
    managed_by  = "terraform"
  }
}

# 7. Cloned VM Networking & Compute (vm-d2sv7-clone)
resource "azurerm_public_ip" "vm_clone" {
  name                = "vm-d2sv7-clonePublicIP"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_network_interface" "vm_clone" {
  name                = "vm-d2sv7-cloneVMNic"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  ip_configuration {
    name                          = "ipconfigvm-d2sv7-clone"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.vm_clone.id
  }
}

resource "azurerm_network_interface_security_group_association" "vm_clone" {
  network_interface_id      = azurerm_network_interface.vm_clone.id
  network_security_group_id = azurerm_network_security_group.vm.id
}


# 8. Outputs
output "vm_public_ip" {
  description = "Public IP address of the original VM"
  value       = azurerm_public_ip.vm.ip_address
}

output "ssh_command" {
  description = "Command to SSH into the original VM"
  value       = "ssh -i id_rsa_d2sv7.pem azureuser@${azurerm_public_ip.vm.ip_address}"
}

output "vm_clone_public_ip" {
  description = "Public IP address of the cloned VM"
  value       = azurerm_public_ip.vm_clone.ip_address
}

output "ssh_clone_command" {
  description = "Command to SSH into the cloned VM"
  value       = "ssh -i id_rsa_d2sv7.pem azureuser@${azurerm_public_ip.vm_clone.ip_address}"
}

module "server" {
  source              = "./server"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  source_image_reference = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  subnet_id                 = azurerm_subnet.main.id
  network_security_group_id = azurerm_network_security_group.vm.id
  admin_ssh_public_key      = tls_private_key.ssh.public_key_openssh
}

resource "azurerm_resource_group" "auto" {
  location   = "canadaeast"
  managed_by = null
  name       = "Test-Import-Auto-Block"
  tags       = {}
}
