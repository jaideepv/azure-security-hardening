# Azure Cloud Security Hardening Pipeline

## Overview

Automated Azure security baseline enforcement using Azure Policy, Terraform, and GitHub Actions. Hardens Azure resources against CIS Benchmarks and SOC 2 controls.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    GitHub Actions CI/CD                         │
│  ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────────┐  │
│  │  PR/Merge │──▶│ Terraform │──▶│  Azure    │──▶│ Security    │  │
│  │  Trigger  │   │   Plan    │   │  Policy   │   │  Report     │  │
│  └──────────┘   └──────────┘   └──────────┘   └──────────────┘  │
│                         │                    │                   │
│                   terraform.drift           │                   │
│                   detection + auto           │                   │
│                   remediation                │                   │
└─────────────────────────────────────────────────────────────────┘
```

## Features

- **Azure Policy Enforcement**: Auto-deploys 12 CIS-aligned policies at subscription scope
- **Drift Detection**: Compares live Azure state vs Terraform state every 6 hours
- **Security Score Dashboard**: JSON-based scoring exported to GitHub Pages
- **Alert Routing**: Security findings routed to webhook (Slack/PagerDuty compatible)

## Quick Start

```bash
# Authenticate to Azure
az login --tenant <tenant-id>
az account set --subscription <subscription-id>

# Initialize Terraform
cd terraform
terraform init

# Plan deployment
terraform plan -var-file="vars/dev.tfvars"

# Apply security baseline
terraform apply -var-file="vars/dev.tfvars" -auto-approve
```

## Project Structure

```
azure-security-hardening/
├── terraform/
│   ├── main.tf              # Root module
│   ├── modules/
│   │   ├── policy-defs/     # Custom Azure Policy definitions
│   │   ├── resource-group/  # Secured resource group
│   │   └── log-analytics/  # Log Analytics workspace config
│   └── vars/
│       └── dev.tfvars
├── policies/
│   ├── audit-storage.https.json
│   ├── enforce-nsg-rules.json
│   ├── require-keyvault-soft-delete.json
│   └── README.md
├── scripts/
│   ├── security-scan.sh     # Runs all audit policies
│   ├── drift-check.sh       # Terraform drift detection
│   └── score-report.sh      # Generates security score JSON
├── .github/
│   └── workflows/
│       ├── deploy.yml       # Main CI/CD pipeline
│       └── drift-check.yml  # Scheduled drift detection
├── SECURITY.md
└── README.md
```

## Security Controls Enforced

| Policy | CIS Ref | Description |
|--------|---------|-------------|
| Storage HTTPS Only | 3.1 | Deny storage accounts without HTTPS |
| NSG Deny All Inbound | 3.5 | Default deny all inbound traffic |
| KeyVault Soft Delete | 3.9 | Require soft delete on Key Vault |
| VM Encryption | 7.1 | Require encryption on VMs |
| SQL TLS 1.2 | 4.1 | Enforce TLS 1.2 on SQL servers |
| Monitor Security Center | 2.1 | Enable Security Center auto-provisioning |

## Metrics

- **Coverage**: 12 Azure resource types hardened
- **Policy Evaluation Time**: ~45 seconds for full scan
- **Drift Detection**: Hourly via GitHub Actions scheduled workflow
- **Security Score**: 0-100 generated per run

## Sample Output

```json
{
  "scan_timestamp": "2026-04-10T12:00:00Z",
  "subscription_id": "xxxx",
  "security_score": 87,
  "total_resources": 24,
  "non_compliant_resources": 3,
  "policies_evaluated": 12,
  "policies_passed": 9,
  "policies_failed": 3,
  "findings": [
    {
      "resource_id": "/subscriptions/.../storageAccounts/unsafe-store",
      "policy": "storage-https-only",
      "status": "NON_COMPLIANT",
      "remediation": "Enable HTTPS on storage account"
    }
  ]
}
```

## Requirements

- Azure subscription with Owner or Security Admin role
- Terraform >= 1.5.0
- Azure CLI >= 2.50.0
- GitHub repository with Actions enabled

## License

MIT
