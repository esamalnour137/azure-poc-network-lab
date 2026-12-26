moved {
    from = azurerm_linux_virtual_machine.web
    to = azurerm_linux_virtual_machine.app_server
}

moved {
    from = azurerm_linux_virtual_machine.web
    to = azurerm_linux_virtual_machine.app_server
}

moved {
    from = azurerm_network_interface.web
    to = azurerm_network_interface.app_server
}

moved {
    from = azurerm_network_interface_security_group_association.web
    to = azurerm_network_interface_security_group_association.app_server
}