# Azure Cloud Security Hardening Pipeline

Automated Azure security baseline enforcement using Azure Policy, Terraform, and GitHub Actions.

## Architecture

```
GitHub Actions CI/CD → Terraform Plan → Azure Policy Apply → Security Report
                         │
                   Drift Detection
                   + Auto Remediation
```

## Quick Start

```bash
az login --tenant <tenant-id>
az account set --subscription <subscription-id>
cd terraform
terraform init
terraform plan -var-file="vars/dev.tfvars"
terraform apply -var-file="vars/dev.tfvars" -auto-approve
```

## Security Controls

| Policy | CIS Ref | Description |
|--------|---------|-------------|
| Storage HTTPS Only | 3.1 | Deny storage without HTTPS |
| NSG Default Deny | 3.5 | Default deny all inbound |
| KeyVault Soft Delete | 3.9 | Require soft delete |
| VM Encryption | 7.1 | Require disk encryption |
| SQL TLS 1.2 | 4.1 | Enforce TLS 1.2 |
| Security Center | 2.1 | Enable auto-provisioning |

## Metrics
- 12 resource types hardened
- ~45s policy evaluation
- Hourly drift detection
- 0-100 security score
