# Conditional Access plan

Require MFA for John Smith's AVD feed and session host sign-in. Terraform targets John's verified Entra object ID directly. The dedicated `P21-AVD-Users` group grants desktop access. Start with two matching report-only policies for the two sign-in stages. [Microsoft AVD MFA guidance](https://learn.microsoft.com/en-us/azure/virtual-desktop/set-up-mfa)

The initial desktop deployment keeps Security Defaults enabled and excludes both policies. After the separately approved tenant migration, set `deploy_conditional_access_policies = true` and leave `conditional_access_state` at its report-only default for the first policy plan. Complete that migration before the manual block-and-restore test.

| Policy | Target resource | Grant | Initial status |
| --- | --- | --- | --- |
| P21-Azure-Virtual-Desktop-MFA | Azure Virtual Desktop · `9cdead84-a844-4324-93f2-b2e6bb768d07` | Require multifactor authentication | Report-only |
| P21-Windows-Cloud-Login-MFA | Windows Cloud Login · `270efc09-cd0d-444b-a71f-39af4910ec45` | Require multifactor authentication | Report-only |

Both policies include only John Smith and apply across client types. Leave session controls at their defaults for the first test. Confirm the selected enterprise apps by application ID, since Azure Virtual Desktop may still appear as Windows Virtual Desktop in the tenant.

## Preflight

**Tenant licensing check** · On December 16, 2026, a read-only Microsoft Graph check found Entra ID P1 or P2 coverage for all 22 enabled member accounts and found zero enabled guest accounts. The check evaluated assigned licenses and disabled service plans. Tenant baseline design, emergency access, and migration approval are still pending. [Microsoft Entra licensing](https://learn.microsoft.com/en-us/entra/fundamentals/licensing) · [Move from Security Defaults to Conditional Access](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults#move-from-security-defaults-to-conditional-access)

1. Verify John Smith's Entra member account in the selected tenant, its AVD entitlement and Entra ID P1 or P2 license, and an enrolled MFA method. Confirm John is the only member of the lab group.
2. Check that an administrator has the Conditional Access Administrator role and review existing policies affecting the two target apps, including policies scoped to all resources. Check tenant Security Defaults and John's legacy per-user MFA state. If a conflict would require a tenant-wide change such as replacing Security Defaults, record it for a separate tenant review before proceeding. [Microsoft AVD MFA prerequisites](https://learn.microsoft.com/en-us/azure/virtual-desktop/set-up-mfa)
3. Verify both target apps exist in the tenant and configure Microsoft Entra single sign-on on the host pool for Windows Cloud Login. [Configure AVD single sign-on](https://learn.microsoft.com/en-us/azure/virtual-desktop/configure-single-sign-on)

## Validation and rollout

1. Use Conditional Access What If to evaluate John against both apps. Check an account outside the lab group to confirm the two lab policies are out of scope for that account.
2. After the host registers and is assigned, use Windows App as John to open the published desktop. Check the Entra sign-in logs for both Azure Virtual Desktop and Windows Cloud Login. A report-only success means the sign-in already met the policy requirements. A report-only result of User action required means MFA would be required if the policy were on. [Report-only results](https://learn.microsoft.com/en-us/entra/identity/conditional-access/concept-conditional-access-report-only)
3. Once the report-only results and baseline connection are understood, set `conditional_access_state = "enabled"`, review and apply the Terraform plan, and repeat the connection in a fresh Windows App session. Confirm that John can open the desktop and that both policies applied successfully with MFA satisfied. An existing MFA claim can satisfy the requirement. Check the sign-in log's Authentication Details and Conditional Access tabs. Verify a user outside the group has no desktop assignment and neither lab policy applies to that user.
4. If enforcement disrupts the connection, set `conditional_access_state = "enabledForReportingButNotEnforced"` and apply that change. Verify the baseline connection and capture the affected application and sign-in log result before retrying. Setting `deploy_conditional_access_policies = false` after Terraform has created the policies would plan their removal.
