┌─────────────────────────────────────────────┐
│         Azure (East US)                     │
├─────────────────────────────────────────────┤
│                                             │
│  ┌──────────────────────────────────────┐  │
│  │  Public IP & Load Balancer           │  │
│  │  (Distributes requests)              │  │
│  └──────────────┬───────────────────────┘  │
│                 │                          │
│  ┌──────────────▼───────────────────────┐  │
│  │  Virtual Network (10.0.0.0/16)       │  │
│  │  └─ Subnet (10.0.1.0/24)            │  │
│  │     └─ NSG (Firewall)               │  │
│  │        └─ VM Scale Set              │  │
│  │           ├─ Instance 1 (Windows)   │  │
│  │           ├─ Instance 2 (Windows)   │  │
│  │           └─ Instance 3 (Windows)   │  │
│  │              [IIS Running]          │  │
│  └──────────────────────────────────────┘  │
│                                             │
│  Auto-Scaling: CPU 80% ↑ / CPU 20% ↓     │
│  Monitoring: Azure Monitor Metrics        │
└─────────────────────────────────────────────┘



# Azure VM Scale Set with Auto-Scaling - Terraform

Complete, production-ready Terraform configuration for deploying a highly available, auto-scaling Windows Server infrastructure on Azure.

## 📋 What Gets Deployed

✅ **Virtual Network** - 10.0.0.0/16  
✅ **Subnet** - 10.0.1.0/24  
✅ **Load Balancer** - Azure Standard Load Balancer  
✅ **VM Scale Set** - Windows Server 2019 (1-3 instances)  
✅ **Auto-Scaling** - CPU-based (scale up at 80%, down at 20%)  
✅ **IIS Web Server** - Pre-installed on all VMs  
✅ **Monitoring** - Diagnostics, metrics, logging  
✅ **Security** - Network Security Group with firewall rules  
✅ **Managed Identity** - For Azure service access  

## 🔑 Your Azure Credentials