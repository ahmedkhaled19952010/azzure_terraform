locals {
  formated_date = formatdate("YYYY-MM-DD", timestamp())

  nsg_rules = {
    "allow_http" = {
      priority               = 100
      destination_port_range = "80"
      description            = "Allow HTTP"
    }
    "allow_https" = {
      priority               = 101
      destination_port_range = "443"
      description            = "Allow HTTPS"
    }
    "allow_ssh" = {
      priority               = 102
      destination_port_range = "22"
      description            = "Allow SSH"
    }
  }
}
