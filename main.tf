terraform {
  required_version = ">= 1.0"
  
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.50"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }
}

provider "azurerm" {
  features {}
  
  subscription_id = var.azure_subscription_id
  client_id       = var.azure_client_id
  client_secret   = var.azure_client_secret
  tenant_id       = var.azure_tenant_id
}

provider "random" {}

# ========================================
# 1. RESOURCE GROUP
# ========================================
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = merge(
    var.common_tags,
    {
      "Created" = timestamp()
    }
  )
}

# ========================================
# 2. VIRTUAL NETWORK & SUBNET
# ========================================
resource "azurerm_virtual_network" "main" {
  name                = var.vnet_name
  address_space       = [var.vnet_address_space]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = var.common_tags
}

resource "azurerm_subnet" "main" {
  name                 = var.subnet_name
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_address_prefix]
}

# ========================================
# 3. PUBLIC IP FOR LOAD BALANCER
# ========================================
resource "azurerm_public_ip" "lb" {
  name                = "${var.lb_name}-pip"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = lower("${var.lb_name}-${random_string.unique_id.result}")

  tags = var.common_tags

  depends_on = [azurerm_resource_group.main]
}

# Random string for unique naming
resource "random_string" "unique_id" {
  length  = 6
  special = false
  upper   = false
}

# ========================================
# 4. LOAD BALANCER
# ========================================
resource "azurerm_lb" "main" {
  name                = var.lb_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "Standard"
  sku_tier            = "Regional"

  frontend_ip_configuration {
    name                 = "PublicIPAddress"
    public_ip_address_id = azurerm_public_ip.lb.id
  }

  tags = var.common_tags

  depends_on = [azurerm_public_ip.lb]
}

# ========================================
# 5. BACKEND ADDRESS POOL
# ========================================
resource "azurerm_lb_backend_address_pool" "main" {
  loadbalancer_id = azurerm_lb.main.id
  name            = "BackendPool"
}

# ========================================
# 6. HEALTH PROBE
# ========================================
resource "azurerm_lb_probe" "main" {
  loadbalancer_id     = azurerm_lb.main.id
  name                = "HTTPProbe"
  protocol            = "Http"
  port                = 80
  request_path        = "/"
  interval_in_seconds = 15
  number_of_probes    = 2
}

# ========================================
# 7. LOAD BALANCER RULE
# ========================================
resource "azurerm_lb_rule" "main" {
  loadbalancer_id                = azurerm_lb.main.id
  name                           = "HTTPRule"
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "PublicIPAddress"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.main.id]
  probe_id                       = azurerm_lb_probe.main.id
  idle_timeout_in_minutes        = 15
  enable_floating_ip             = false
  disable_outbound_snat          = false

  depends_on = [azurerm_lb_probe.main]
}

# ========================================
# 8. NETWORK SECURITY GROUP
# ========================================
resource "azurerm_network_security_group" "main" {
  name                = "${var.vmss_name}-nsg"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name                       = "AllowHTTP"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowHTTPS"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowRDP"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = var.common_tags

  depends_on = [azurerm_resource_group.main]
}

# ========================================
# 9. NSG ASSOCIATION WITH SUBNET
# ========================================
resource "azurerm_subnet_network_security_group_association" "main" {
  subnet_id                 = azurerm_subnet.main.id
  network_security_group_id = azurerm_network_security_group.main.id
}

# ========================================
# 10. WINDOWS VIRTUAL MACHINE SCALE SET
# ========================================
resource "azurerm_windows_virtual_machine_scale_set" "main" {
  name                = var.vmss_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  
  sku       = var.vm_sku
  instances = var.initial_instance_count

  # Upgrade policy
  upgrade_mode = "Automatic"

  # Source image - Windows Server 2019
  source_image_reference {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-Datacenter"
    version   = "latest"
  }

  # OS Disk
  os_disk {
    storage_account_type = "Standard_LRS"
    caching              = "ReadWrite"
  }

  # Network interface configuration
  network_interface {
    name    = "nic"
    primary = true

    ip_configuration {
      name                                   = "IPConfiguration"
      subnet_id                              = azurerm_subnet.main.id
      load_balancer_backend_address_pool_ids = [azurerm_lb_backend_address_pool.main.id]
      primary                                = true
      version                                = "IPv4"
    }
  }

  # Admin credentials - NO SSH KEY NEEDED FOR WINDOWS
  admin_username = var.admin_username
  admin_password = var.admin_password

  # Disable password authentication
#   disable_password_authentication = false

  # Managed Identity
  identity {
    type = "SystemAssigned"
  }

  # Custom Script Extension to install IIS
  extension {
    name                 = "IISInstall"
    publisher            = "Microsoft.Compute"
    type                 = "CustomScriptExtension"
    type_handler_version = "1.10"

    protected_settings = jsonencode({
      commandToExecute = "powershell -ExecutionPolicy Unrestricted -Command \"Install-WindowsFeature -name Web-Server -IncludeManagementTools; $hostname = $env:computername; $html = '<html><head><title>VMSS Instance</title><style>body{font-family:Arial;margin:50px;}</style></head><body><h1>Welcome to IIS on Azure VMSS</h1><p><strong>Server Name:</strong> ' + $hostname + '</p><p><strong>Status:</strong> Instance is running successfully!</p><p><strong>Time:</strong> ' + (Get-Date).ToString() + '</p></body></html>'; Set-Content -Path C:\\inetpub\\wwwroot\\index.html -Value $html\""
    })
  }

  # Tags
  tags = var.common_tags

  # Lifecycle
  lifecycle {
    ignore_changes = [
      instances,
      tags["Created"]
    ]
  }

  depends_on = [
    azurerm_lb_rule.main,
    azurerm_subnet_network_security_group_association.main
  ]
}

# ========================================
# 11. AUTO SCALE SETTINGS
# ========================================
resource "azurerm_monitor_autoscale_setting" "main" {
  name                = "${var.vmss_name}-autoscale"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  target_resource_id  = azurerm_windows_virtual_machine_scale_set.main.id

  profile {
    name = "defaultProfile"

    capacity {
      default = var.initial_instance_count
      minimum = var.minimum_instance_count
      maximum = var.maximum_instance_count
    }

    # ========== SCALE UP RULE ==========
    # Condition: CPU > 80% for 5 minutes
    # Action: Add 1 instance
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_windows_virtual_machine_scale_set.main.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "GreaterThan"
        threshold          = 80
      }

      scale_action {
        direction = "Increase"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }

    # ========== SCALE DOWN RULE ==========
    # Condition: CPU < 20% for 5 minutes
    # Action: Remove 1 instance
    rule {
      metric_trigger {
        metric_name        = "Percentage CPU"
        metric_resource_id = azurerm_windows_virtual_machine_scale_set.main.id
        time_grain         = "PT1M"
        statistic          = "Average"
        time_window        = "PT5M"
        time_aggregation   = "Average"
        operator           = "LessThan"
        threshold          = 20
      }

      scale_action {
        direction = "Decrease"
        type      = "ChangeCount"
        value     = "1"
        cooldown  = "PT5M"
      }
    }
  }

  depends_on = [azurerm_windows_virtual_machine_scale_set.main]
}

# ========================================
# 12. STORAGE ACCOUNT FOR DIAGNOSTICS
# ========================================
resource "azurerm_storage_account" "diagnostics" {
  name                     = "diag${random_string.storage_name.result}"
  location                 = azurerm_resource_group.main.location
  resource_group_name      = azurerm_resource_group.main.name
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = var.common_tags

  depends_on = [azurerm_resource_group.main]
}

resource "random_string" "storage_name" {
  length  = 8
  special = false
  upper   = false
}

# ========================================
# 13. DIAGNOSTIC SETTINGS
# ========================================
resource "azurerm_monitor_diagnostic_setting" "vmss" {
  name               = "${var.vmss_name}-diagnostics"
  target_resource_id = azurerm_windows_virtual_machine_scale_set.main.id
  storage_account_id = azurerm_storage_account.diagnostics.id

  metric {
    category = "AllMetrics"
    enabled  = true
  }

  depends_on = [
    azurerm_windows_virtual_machine_scale_set.main,
    azurerm_storage_account.diagnostics
  ]
}