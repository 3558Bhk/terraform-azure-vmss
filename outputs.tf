# ========================================
# LOAD BALANCER OUTPUTS
# ========================================
output "load_balancer_public_ip" {
  description = "Public IP address of the load balancer"
  value       = azurerm_public_ip.lb.ip_address
}

output "load_balancer_fqdn" {
  description = "FQDN of the load balancer"
  value       = azurerm_public_ip.lb.fqdn
}

output "load_balancer_url" {
  description = "URL to access the load balancer"
  value       = "http://${azurerm_public_ip.lb.ip_address}"
}

output "load_balancer_id" {
  description = "ID of the load balancer"
  value       = azurerm_lb.main.id
}

# ========================================
# VMSS OUTPUTS
# ========================================
output "vmss_id" {
  description = "ID of the VM Scale Set"
  value       = azurerm_windows_virtual_machine_scale_set.main.id
}

output "vmss_name" {
  description = "Name of the VM Scale Set"
  value       = azurerm_windows_virtual_machine_scale_set.main.name
}

output "vmss_principal_id" {
  description = "Principal ID of the managed identity"
  value       = try(azurerm_windows_virtual_machine_scale_set.main.identity[0].principal_id, "")
}

# ========================================
# RESOURCE GROUP OUTPUTS
# ========================================
output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_id" {
  description = "ID of the resource group"
  value       = azurerm_resource_group.main.id
}

# ========================================
# NETWORK OUTPUTS
# ========================================
output "vnet_id" {
  description = "ID of the virtual network"
  value       = azurerm_virtual_network.main.id
}

output "subnet_id" {
  description = "ID of the subnet"
  value       = azurerm_subnet.main.id
}

# ========================================
# AUTO SCALE OUTPUTS
# ========================================
output "autoscale_setting_id" {
  description = "ID of the autoscale setting"
  value       = azurerm_monitor_autoscale_setting.main.id
}

# ========================================
# STORAGE OUTPUTS
# ========================================
output "storage_account_id" {
  description = "ID of the diagnostics storage account"
  value       = azurerm_storage_account.diagnostics.id
}

output "storage_account_name" {
  description = "Name of the diagnostics storage account"
  value       = azurerm_storage_account.diagnostics.name
}

# ========================================
# SUMMARY OUTPUTS
# ========================================
output "deployment_summary" {
  description = "Summary of the deployment"
  value = {
    load_balancer_url  = "http://${azurerm_public_ip.lb.ip_address}"
    resource_group     = azurerm_resource_group.main.name
    location           = azurerm_resource_group.main.location
    vmss_name          = azurerm_windows_virtual_machine_scale_set.main.name
    current_instances  = azurerm_windows_virtual_machine_scale_set.main.instances
    min_instances      = var.minimum_instance_count
    max_instances      = var.maximum_instance_count
  }
}

# ========================================
# CONNECTION INFO
# ========================================
output "access_information" {
  description = "Information to access the deployment"
  sensitive   = true
  value = {
    web_url              = "http://${azurerm_public_ip.lb.ip_address}"
    rdp_address          = azurerm_public_ip.lb.ip_address
    admin_username       = var.admin_username
    resource_group       = azurerm_resource_group.main.name
    vmss_name            = azurerm_windows_virtual_machine_scale_set.main.name
  }
}

# ========================================
# NEXT STEPS
# ========================================
output "next_steps" {
  description = "What to do next"
  sensitive   = true
  value = <<-EOT
    
    ✅ DEPLOYMENT COMPLETE!
    
    1️⃣  Access Web Application:
        Open your browser and go to:
        http://${azurerm_public_ip.lb.ip_address}
    
    2️⃣  RDP into Instances:
        IP Address: ${azurerm_public_ip.lb.ip_address}
        Username: ${var.admin_username}
        
    3️⃣  Monitor Auto-Scaling:
        Azure Portal → VM Scale Sets → vmss-autoscale
    
    4️⃣  Test Auto-Scaling - Generate CPU Load:
        RDP to instance and run in PowerShell:
        for ($i = 0; $i -lt 4; $i++) { Start-Process powershell.exe -ArgumentList "-NoExit -Command `"while(`$true){[math]::pow(2,32)}`"" }
    
    5️⃣  View outputs:
        terraform output access_information
    
    6️⃣  Cleanup when done:
        terraform destroy
  EOT
}