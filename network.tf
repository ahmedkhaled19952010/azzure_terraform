#5)VM scaling rule 
#5-a)(NSG, attach NSG to subnet)
#Configure network security group
resource "azurerm_network_security_group" "game-NSG" {
  name                = "game-NSG"
  location            = azurerm_resource_group.game-rg.location
  resource_group_name = azurerm_resource_group.game-rg.name
  dynamic "security_rule" {
    for_each = local.nsg_rules
    content {
      name                       = security_rule.key
      priority                   = security_rule.value.priority
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = security_rule.value.destination_port_range
      source_address_prefix      = "*"
      destination_address_prefix = "*"
      description                = security_rule.value.description
    }

  }

}
#Associate the NSG to the network
resource "azurerm_subnet_network_security_group_association" "game-NSG" {
  subnet_id                 = azurerm_subnet.game-subnet.id
  network_security_group_id = azurerm_network_security_group.game-NSG.id
}
#5-b)Loadbalancer (public IP,LB,pool,route rule,probe for health)
# A public IP address for the load balancer
resource "azurerm_public_ip" "game-loadbalancer-public-ip" {
  name                = "game-loadbalancer-public-ip"
  location            = azurerm_resource_group.game-rg.location
  resource_group_name = azurerm_resource_group.game-rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1", "2", "3"] #Multiple zones to avoid if one zone is down
  domain_name_label   = "game-${azurerm_resource_group.game-rg.name}"
}
# A load balancer with a frontend IP configuration and a backend address pool
resource "azurerm_lb" "game-loadbalancer" {
  name                = "game-loadbalancer"
  location            = azurerm_resource_group.game-rg.location
  resource_group_name = azurerm_resource_group.game-rg.name
  sku                 = "Standard"
  frontend_ip_configuration {
    name                 = "game-loadbalancer-public-ip"
    public_ip_address_id = azurerm_public_ip.game-loadbalancer-public-ip.id #connect Loadbalancer with public IP (to be reachable of anyone)
  }
}
#Pool is group of resources that load blancer will distrbute traffice over it
resource "azurerm_lb_backend_address_pool" "bepool" {
  name            = "myBackendAddressPool"
  loadbalancer_id = azurerm_lb.game-loadbalancer.id
}

#set up load balancer rule from azurerm_lb.example frontend ip to azurerm_lb_backend_address_pool.bepool backend ip port 80 to port 80
resource "azurerm_lb_rule" "lb-rule" {
  name                           = "http"
  loadbalancer_id                = azurerm_lb.game-loadbalancer.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "game-loadbalancer-public-ip"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.bepool.id]
  probe_id                       = azurerm_lb_probe.game-lb-probe.id
}

#set up load balancer probe to check if the backend is up
resource "azurerm_lb_probe" "game-lb-probe" {
  name            = "http-probe"
  loadbalancer_id = azurerm_lb.game-loadbalancer.id
  protocol        = "Http"
  port            = 80
  request_path    = "/"
}
#5-c)Create Nat gateway for VMSS to update (nat rule,public-ip,NAT gateway,subnet-association,pubilc-ip association)
#add lb nat rules to allow ssh access to the backend instances
resource "azurerm_lb_nat_rule" "ssh" {
  name                           = "ssh"
  resource_group_name            = azurerm_resource_group.game-rg.name
  loadbalancer_id                = azurerm_lb.game-loadbalancer.id
  protocol                       = "Tcp"
  frontend_port_start            = 50000
  frontend_port_end              = 50119
  backend_port                   = 22
  frontend_ip_configuration_name = "game-loadbalancer-public-ip"
  backend_address_pool_id        = azurerm_lb_backend_address_pool.bepool.id
}

resource "azurerm_public_ip" "natgwpip" {
  name                = "natgw-publicIP"
  location            = azurerm_resource_group.game-rg.location
  resource_group_name = azurerm_resource_group.game-rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = ["1"]
}

#add nat gateway to enable outbound traffic from the backend instances
resource "azurerm_nat_gateway" "game-nat-gateway" {
  name                    = "nat-Gateway"
  location                = azurerm_resource_group.game-rg.location
  resource_group_name     = azurerm_resource_group.game-rg.name
  sku_name                = "Standard"
  idle_timeout_in_minutes = 10
  zones                   = ["1"]
}

resource "azurerm_subnet_nat_gateway_association" "game-subnet-gateway" {
  subnet_id      = azurerm_subnet.game-subnet.id
  nat_gateway_id = azurerm_nat_gateway.game-nat-gateway.id
}

# add nat gateway public ip association
resource "azurerm_nat_gateway_public_ip_association" "example" {
  public_ip_address_id = azurerm_public_ip.natgwpip.id
  nat_gateway_id       = azurerm_nat_gateway.game-nat-gateway.id
}

