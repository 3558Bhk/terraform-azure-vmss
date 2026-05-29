# ========================================
# AZURE AUTHENTICATION VARIABLES
# ========================================
variable "azure_subscription_id" {
  description = "Azure Subscription ID"
  type        = string
  sensitive   = true
}

variable "azure_client_id" {
  description = "Azure Service Principal Client ID (App ID)"
  type        = string
  sensitive   = true
}

variable "azure_client_secret" {
  description = "Azure Service Principal Client Secret"
  type        = string
  sensitive   = true
}

variable "azure_tenant_id" {
  description = "Azure Tenant ID (Directory ID)"
  type        = string
  sensitive   = true
}

# ========================================
# RESOURCE GROUP VARIABLES
# ========================================
variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-vmss-autoscale"
}

variable "location" {
  description = "Azure region where resources will be deployed"
  type        = string
  default     = "East US"
}

# ========================================
# NETWORK VARIABLES
# ========================================
variable "vnet_name" {
  description = "Name of the virtual network"
  type        = string
  default     = "vnet-vmss"
}

variable "vnet_address_space" {
  description = "Address space for virtual network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_name" {
  description = "Name of the subnet"
  type        = string
  default     = "subnet-vmss"
}

variable "subnet_address_prefix" {
  description = "Address prefix for subnet"
  type        = string
  default     = "10.0.1.0/24"
}

# ========================================
# LOAD BALANCER VARIABLES
# ========================================
variable "lb_name" {
  description = "Name of the load balancer"
  type        = string
  default     = "lb-vmss"
}

# ========================================
# VMSS VARIABLES
# ========================================
variable "vmss_name" {
  description = "Name of the VM Scale Set"
  type        = string
  default     = "vmss-autoscale"
}

variable "vm_sku" {
  description = "SKU for the virtual machines"
  type        = string
  default     = "Standard_B2s"
}

variable "initial_instance_count" {
  description = "Initial number of VM instances"
  type        = number
  default     = 1

  validation {
    condition     = var.initial_instance_count >= 1 && var.initial_instance_count <= 3
    error_message = "Initial instance count must be between 1 and 3"
  }
}

variable "minimum_instance_count" {
  description = "Minimum number of VM instances"
  type        = number
  default     = 1

  validation {
    condition     = var.minimum_instance_count >= 1
    error_message = "Minimum instance count must be at least 1"
  }
}

variable "maximum_instance_count" {
  description = "Maximum number of VM instances"
  type        = number
  default     = 3

  validation {
    condition     = var.maximum_instance_count >= 2 && var.maximum_instance_count <= 10
    error_message = "Maximum instance count must be between 2 and 10"
  }
}

# ========================================
# ADMIN CREDENTIALS - WINDOWS ONLY
# ========================================
variable "admin_username" {
  description = "Admin username for Windows VMs"
  type        = string
  default     = "azureuser"
  sensitive   = true

  validation {
    condition     = length(var.admin_username) >= 1 && !contains(["administrator", "admin", "root"], lower(var.admin_username))
    error_message = "Admin username cannot be 'administrator', 'admin', or 'root'"
  }
}

variable "admin_password" {
  description = "Admin password for Windows VMs (minimum 12 characters, must include uppercase, lowercase, and numbers)"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.admin_password) >= 12
    error_message = "Admin password must be at least 12 characters long"
  }
}

# ========================================
# TAGS
# ========================================
variable "common_tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Environment = "Production"
    Project     = "VMSS-AutoScale"
    ManagedBy   = "Terraform"
    Owner       = "DevOps"
  }
}