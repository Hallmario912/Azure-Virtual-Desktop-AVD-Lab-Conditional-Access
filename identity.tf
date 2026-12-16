data "azuread_user" "john" {
  user_principal_name = var.john_upn

  lifecycle {
    postcondition {
      condition     = self.display_name == "John Smith" && self.account_enabled && self.user_type == "Member"
      error_message = "The supplied UPN must resolve to the enabled John Smith member account."
    }
  }
}

resource "azuread_group" "lab_users" {
  display_name     = "P21-AVD-Users"
  description      = "Desktop access for the Project 21 lab tester."
  security_enabled = true
  members          = [data.azuread_user.john.object_id]
}

resource "azuread_conditional_access_policy" "avd_mfa" {
  for_each = var.deploy_conditional_access_policies ? {
    Azure-Virtual-Desktop = "9cdead84-a844-4324-93f2-b2e6bb768d07"
    Windows-Cloud-Login   = "270efc09-cd0d-444b-a71f-39af4910ec45"
  } : {}

  display_name = "P21-${each.key}-MFA"
  state        = var.conditional_access_state

  conditions {
    client_app_types = ["all"]

    applications {
      included_applications = [each.value]
    }

    users {
      included_users = [data.azuread_user.john.object_id]
    }
  }

  grant_controls {
    operator          = "OR"
    built_in_controls = ["mfa"]
  }
}
