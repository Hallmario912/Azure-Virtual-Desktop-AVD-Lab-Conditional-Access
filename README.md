# Project 21 AVD

![Project 21 Azure Virtual Desktop and Conditional Access lab](project-21-avd-thumbnail.jpg)

Azure Virtual Desktop lab for John Smith. The first milestone is the FinOps review. The deployment design uses Terraform, consistent with Project 18.

[GitHub repository](https://github.com/Hallmario912/Azure-Virtual-Desktop-AVD-Lab-)

## Lab design

| Component | Proposed configuration |
| --- | --- |
| Region | East US 2 for the first estimate, consistent with Project 20 |
| Resource group | `rg-p21-avd-eus2` contains the desktop services, session host, and networking |
| Desktop | One personal host pool, one Windows 11 Enterprise single-session VM, and a desktop application group published to an AVD workspace |
| Session host | `Standard_D2s_v6` with one 128 GiB Standard SSD OS disk for a light sign-in and desktop test |
| Identity | John Smith is an active Microsoft Entra member with Microsoft 365 Business Premium and Entra ID P1 enabled. Resolve his object ID before assigning the desktop. |
| Assignment | Use a dedicated `P21-AVD-Users` security group with John as the sole member. Grant it Desktop Virtualization User on the desktop application group and Virtual Machine User Login on the session host VM. Set the personal host pool to Direct assignment and assign the registered host to John individually. |
| Authentication | Microsoft Entra joined host with the supported VM sign-in extension and Entra single sign-on. The initial deployment uses the tenant's existing Security Defaults. |
| Network | Dedicated private subnet, NSG, and Standard NAT Gateway with a Standard public IPv4 address for outbound traffic. The VM has a private address and uses AVD reverse connect. |
| Profiles and evidence | Local profile for the single-host test. Use Entra sign-in logs and Azure Cost Management for evidence. |

[Personal desktop assignment](https://learn.microsoft.com/en-us/azure/virtual-desktop/configure-host-pool-personal-desktop-assignment-type) · [Entra-joined session hosts](https://learn.microsoft.com/en-us/azure/virtual-desktop/azure-ad-joined-session-hosts) · [Required network endpoints](https://learn.microsoft.com/en-us/azure/virtual-desktop/required-fqdn-endpoint)

## Sequence

1. Review the [FinOps evaluation](finops.md) and confirm the planned runtime, subscription region and offer, VM quota, and image availability.
2. Confirm the tenant prerequisites and review the Terraform plan for the proposed Azure resources, role assignments, and Entra changes before applying it.
3. Deploy the desktop with Security Defaults enabled and the lab Conditional Access policies excluded. Assign the registered personal desktop to John and test access with Windows App.
4. Handle the [Conditional Access migration](conditional-access.md) separately before the manual block-and-restore test.
5. Record the sign-in results and runtime. Have John sign out, clean up the lab after the authorized testing, and reconcile actual Azure usage when billing data posts.

## Prepare the Terraform plan

Use Terraform 1.10 or later. Sign in to the intended tenant and select the lab subscription. Create a local `terraform.tfvars` with `subscription_id`, `tenant_id`, and `john_upn`. Use an account with permission to create the lab resources, assign Azure roles, and create the Entra group. Terraform generates a local VM administrator password and a short-lived host registration token. Keep the state, variable values, and any saved plan private.

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

The Azure CLI confirmed `Microsoft.DesktopVirtualization` is registered in the selected subscription. Both target enterprise apps have been located. After Windows Cloud Login was enabled in the Entra portal, a read-only Microsoft Graph check confirmed `isRemoteDesktopProtocolEnabled = true`. Terraform sets the host pool SSO property. The Windows Cloud Login protocol setting is managed separately because it applies at the tenant level. [Configure AVD SSO](https://learn.microsoft.com/en-us/azure/virtual-desktop/configure-single-sign-on)

**Initial deployment** · Security Defaults were enabled at deployment. Terraform skipped its two lab MFA policies with `deploy_conditional_access_policies = false`. Tenant baseline changes and the manual block-and-restore test are tracked below.

![Microsoft Entra Security Defaults set to Enabled, with the tenant confirmation banner](screenshots/security-defaults-enabled.png)

**Conditional Access baseline** · Security Defaults were manually disabled in the Microsoft Entra admin center as part of the migration to Conditional Access. A read-only Microsoft Graph check found four enabled policies covering MFA for all users, MFA for selected admins, MFA for Azure management, and blocking legacy authentication. The two baseline template policies shown in the earlier screenshot remained in **Report-only** as separate policies. Policy scope and live emergency sign-in still need validation. [Earlier report-only policies](screenshots/baseline-policies-report-only.png) · [Evidence of the manual Security Defaults cutover](screenshots/security-defaults-disabled.png) · [Microsoft's baseline guidance](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults#move-from-security-defaults-to-conditional-access)

**Block-and-restore test** · **AVD – Block John Smith Access** was first staged in **Report-only**. During the block phase, the access-denied screenshot shows that John authenticated successfully and was denied access to the resource. Microsoft Graph confirmed the block policy was enabled at the time of verification. No matching Entra sign-in log entry was captured for this attempt. A successful fresh sign-in after restoration is still pending. [Report-only policy](screenshots/john-avd-block-policy-report-only.png) · [Access-denied evidence](screenshots/john-avd-access-denied-redacted.png)

**What If result** · The simulation for John's AVD sign-in matched the all-users MFA policy and the John-specific AVD block policy. Both were in **Report-only** mode. **Block legacy authentication** did not match the modern-authentication client. What If listed **Client app** as the reason. [Matching policies](screenshots/john-conditional-access-what-if-report-only.png) · [Legacy authentication result](screenshots/john-what-if-legacy-auth-not-applied.png)

**Emergency admin access** · The Microsoft Entra portal shows two designated emergency access accounts, each with a direct, directory-wide Global Administrator role assignment. Under the simulated AVD sign-in conditions, What If showed that none of the three report-only policies applied to either account. The reason for each was **Users and groups**. Live emergency sign-in and recovery testing are still pending. [First account What If result](screenshots/emergency-admin-1-what-if-no-policies.png) · [Second account What If result](screenshots/emergency-admin-2-what-if-no-policies.png)

**Standard-user test** · John's Global Administrator assignment was removed. The Entra portal showed no directory roles, and a read-only Microsoft Graph check returned zero direct or inherited active directory role assignments. John remained a member of the AVD access group. The post-removal desktop sign-in test is pending.

![Microsoft Entra showing no directory roles assigned to John Smith](screenshots/john-no-directory-roles.png)

**MFA readiness** · The Entra portal shows John has usable Microsoft Authenticator and passkey methods. His baseline AVD sign-in passed, and the What If result is recorded above.

For a new deployment, wait for the host to become Available. In the Azure portal, open `hp-p21-avd` → **Session hosts** and assign `p21-avd-01` to John.

## Deployment verification

Terraform applied on December 16, 2026, adding 22 resources with zero changes or deletions. The deployment kept Security Defaults in place and excluded both lab Conditional Access policies.

- The host registration and Entra join extensions succeeded. The host temporarily showed **Unavailable** during setup. Once the Entra join finished and Azure refreshed host health, all seven reported checks passed and the host showed **Available**.
- The personal desktop `p21-avd-01` was assigned directly to John Smith and allows new sessions.
- Azure confirmed the desktop application group is published to the workspace. John's access group contains only John and has both the Desktop Virtualization User and Virtual Machine User Login roles. The VM reports the `Windows_Client` license type.
- John's baseline [Windows App](https://windows.cloud.microsoft/) sign-in passed. PowerShell in the desktop returned `azuread\johnsmith` from `whoami`. Azure Virtual Desktop independently showed an active desktop session for John on `p21-avd-01` starting at 06:52 UTC on December 16, 2026.

![PowerShell inside the AVD desktop showing John's Entra account as the signed-in user](screenshots/Screenshot%202026-12-16%20015836.png)

## Teardown verification

On December 16, 2026, the disconnected lab session was signed out and the session host registration was removed. Terraform destroyed all 22 managed resources. At **10:09 UTC**, Azure confirmed that `rg-p21-avd-eus2` and the `P21-AVD-Users` Entra group were gone, and Terraform state contained zero resources. The estimated infrastructure cost through teardown was **$0.78**. [FinOps closeout](finops.md#teardown-cost-estimate)

The manually managed **AVD – Block John Smith Access** policy was in **Report-only** during teardown. No successful fresh sign-in after restoration was captured before teardown.

## Troubleshooting

The quota, provider registration, and enterprise app findings below came from read-only preflight. Session host and sign-in checks are for the deployment test.

| Symptom | What to check |
| --- | --- |
| Azure rejects the VM size | Confirm the subscription and East US 2 quota. The original `Standard_D2as_v5` had zero family quota. The revised `Standard_D2s_v6` needs two vCPUs and was listed as available with ten Dsv6 vCPUs free. [FinOps evaluation](finops.md) |
| Azure reports a missing resource provider | Confirm Terraform targets the same subscription where Azure CLI reported `Microsoft.DesktopVirtualization` as Registered. Terraform leaves provider registration to the subscription administrator. |
| The session host never becomes Available | Check VM power state, the AVD registration and Entra join extension results, and outbound access from the private subnet through NAT. If the registration token expired, review a new Terraform plan with `-replace=azurerm_virtual_desktop_host_pool_registration_info.lab`. [Required network endpoints](https://learn.microsoft.com/en-us/azure/virtual-desktop/required-fqdn-endpoint) |
| John signs in but sees no desktop | Verify the workspace association, John's membership in `P21-AVD-Users`, the Desktop Virtualization User role on the application group, and John's direct assignment to the registered host. |
| The desktop appears but sign-in fails or repeats | Check the Virtual Machine User Login role on the session host and review John's Entra sign-in logs for both Azure Virtual Desktop and Windows Cloud Login. The Windows Cloud Login protocol was initially off and Microsoft Graph confirmed it was enabled after the portal change. Recheck that setting if SSO fails. [Conditional Access plan](conditional-access.md) |
| Terraform cannot delete the host pool after a partial teardown | Check for a stale session host entry. If the VM has already been removed, remove the stale entry before retrying the reviewed teardown. |
