variable "subscription_id" {
  description = "Azure subscription for the AVD lab."
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant for both providers."
  type        = string
}

variable "john_upn" {
  description = "Verified user principal name for the existing John Smith account."
  type        = string
}

variable "deploy_conditional_access_policies" {
  description = "Create the lab MFA policies after the tenant moves from Security Defaults to Conditional Access."
  type        = bool
  default     = false
}

variable "conditional_access_state" {
  description = "State of both John Smith AVD MFA policies."
  type        = string
  default     = "enabledForReportingButNotEnforced"

  validation {
    condition     = contains(["enabledForReportingButNotEnforced", "enabled", "disabled"], var.conditional_access_state)
    error_message = "Use enabledForReportingButNotEnforced, enabled, or disabled."
  }
}
