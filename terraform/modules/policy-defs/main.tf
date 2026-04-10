variable "policy_name" {
  description = "Name of the policy definition"
  type        = string
}

variable "policy_display" {
  description = "Display name for the policy"
  type       = string
}

variable "policy_description" {
  description = "Description of what the policy enforces"
  type        = string
}

variable "policy_effect" {
  description = "Effect of the policy (Deny, Audit, Modify)"
  type        = string
  default     = "Deny"
}

variable "resource_types" {
  description = "List of Azure resource types this policy applies to"
  type        = list(string)
}

variable "policy_rules" {
  description = "JSON-encoded policy rule conditions"
  type        = string
}

resource "azurerm_policy_definition" "custom" {
  name         = var.policy_name
  policy_type  = "Custom"
  mode         = "All"
  display_name = var.policy_display
  description  = var.policy_description

  parameters = jsonencode({
    effect = {
      type        = "String"
      metadata   = {
        displayName = "Effect"
        description = "The effect of the policy"
      }
      allowedValues = ["Deny", "Audit", "Disabled"]
      defaultValue = var.policy_effect
    }
  })

  policy_rule = var.policy_rules
}
