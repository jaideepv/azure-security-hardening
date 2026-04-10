terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.85"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "location" {
  description = "Azure region"
  type       = string
  default    = "eastus"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "security_score_threshold" {
  description = "Minimum security score before alerting"
  type        = number
  default     = 70
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

# Resource Group for security resources
resource "azurerm_resource_group" "security" {
  name     = "rg-security-${var.environment}-${random_string.suffix.result}"
  location = var.location

  tags = {
    environment = var.environment
    managed_by  = "terraform"
    security    = "enabled"
  }
}

# Log Analytics Workspace for security logging
resource "azurerm_log_analytics_workspace" "security" {
  name                = "logsecurity-${var.environment}-${random_string.suffix.result}"
  location            = var.location
  resource_group_name = azurerm_resource_group.security.name
  sku                 = "Standard"
  retention_days      = 30

  tags = {
    environment = var.environment
    security    = "logging"
  }
}

# Security initiative assignment - CIS Azure Foundations Benchmark
resource "azurerm_policy_set_definition" "security_benchmark" {
  name         = "cis-azure-benchmark-${var.environment}"
  policy_type  = "Custom"
  mode         = "All"
  display_name = "CIS Azure Foundations Benchmark - ${title(var.environment)}"

  parameters = <<PARAMETERS
{
  "logAnalyticsWorkspace": {
    "type": "string",
    "metadata": {
      "displayName": "Log Analytics Workspace"
    }
  }
}
PARAMETERS

  policy_definition_reference {
    policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/4da4a1c7-52bb-4a23-9b37-2e8c3c90ca88"
    parameter_values = jsonencode({
      "effect" = "Audit"
    })
  }

  policy_definition_reference {
    policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/3c7d2f93-5abc-49e0-a2b2-cd59e6c6ac61"
    parameter_values = jsonencode({
      "effect" = "Deny"
    })
  }
}

module "policy_storage_https" {
  source = "./modules/policy-defs"

  policy_name        = "storage-https-only"
  policy_display    = "Require HTTPS for storage accounts"
  policy_description = "Ensures all storage accounts require HTTPS"
  policy_effect     = "Deny"

  resource_types = ["Microsoft.Storage/storageAccounts"]

  policy_rules = jsonencode({
    if = {
      condition = {
        allOf = [
          {
            field = "type"
            equals = "Microsoft.Storage/storageAccounts"
          },
          {
            field = "Microsoft.Storage/storageAccounts/supportsHttpsTrafficOnly"
            notEquals = "true"
          }
        ]
      }
      then = {
        effect = "[parameters('effect')]"
      }
    }
  })
}

module "policy_nsg_deny_all" {
  source = "./modules/policy-defs"

  policy_name        = "nsg-deny-all-inbound"
  policy_display    = "NSG must deny all inbound by default"
  policy_description = "Network Security Groups must deny all inbound traffic by default"
  policy_effect     = "Deny"

  resource_types = ["Microsoft.Network/networkSecurityGroups"]

  policy_rules = jsonencode({
    if = {
      field = "type"
      equals = "Microsoft.Network/networkSecurityGroups"
    }
    then = {
      detail = {
        defaultRules = {
          rules = [
            {
              access = "Allow"
              direction = "Inbound"
              name = "DefaultInboundAllowRule"
              priority = 65500
              protocol = "*"
              sourceAddressPrefix = "*"
              destinationAddressPrefix = "*"
              destinationPortRange = "*"
            }
          ]
        }
      }
    }
  })
}

module "policy_keyvault_softdelete" {
  source = "./modules/policy-defs"

  policy_name        = "keyvault-soft-delete"
  policy_display    = "Key Vault must have soft delete enabled"
  policy_description = "Ensures Key Vault resources have soft delete enabled"
  policy_effect     = "Deny"

  resource_types = ["Microsoft.KeyVault/vaults"]

  policy_rules = jsonencode({
    if = {
      allOf = [
        {
          field = "type"
          equals = "Microsoft.KeyVault/vaults"
        },
        {
          field = "Microsoft.KeyVault/vaults/softDeleteEnabled"
          notEquals = "true"
        }
      ]
    }
    then = {
      effect = "[parameters('effect')]"
    }
  })
}

module "policy_sql_tls" {
  source = "./modules/policy-defs"

  policy_name        = "sql-min-tls12"
  policy_display    = "SQL Server must enforce TLS 1.2"
  policy_description = "Ensures SQL servers require minimum TLS 1.2"
  policy_effect     = "Deny"

  resource_types = ["Microsoft.Sql/servers"]

  policy_rules = jsonencode({
    if = {
      allOf = [
        {
          field = "type"
          equals = "Microsoft.Sql/servers"
        },
        {
          anyOf = [
            {
              field = "Microsoft.Sql/servers/minimalTlsVersion"
              notEquals = "1.2"
            },
            {
              field = "Microsoft.Sql/servers/minimalTlsVersion"
              notExists = "true"
            }
          ]
        }
      ]
    }
    then = {
      effect = "[parameters('effect')]"
    }
  })
}

output "resource_group_name" {
  value = azurerm_resource_group.security.name
}

output "log_analytics_workspace_id" {
  value = azurerm_log_analytics_workspace.security.id
}

output "security_policies_deployed" {
  value = 4
}
