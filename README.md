# Project 21 AVD & Conditional Access

![Project 21 Azure Virtual Desktop and Conditional Access lab](project-21-avd-thumbnail.jpg)

Project 21 follows a Terraform deployment of one Windows 11 personal desktop for John Smith, the tenant's move from Security Defaults to Conditional Access, a live AVD access-denial test, and the lab teardown.

| Milestone | Result |
| --- | --- |
| Deployment | 22 Terraform-managed resources created in East US 2. The assigned host, `p21-avd-01`, passed all seven AVD health checks. |
| Baseline access | John opened the personal desktop in Windows App. Azure confirmed an active session on the assigned host. |
| Conditional Access | The What If simulation matched the intended policies for John. The live test captured an access denial while the block policy was enabled. |
| Restore test | The temporary block policy returned to **Report-only**. A fresh successful sign-in after restoration was not captured before teardown. |
| Teardown | All 22 managed resources were removed. The resource group and access group were gone, and Terraform state was empty. Estimated Azure cost was **$0.78**. |

[FinOps report](finops.md) · [Conditional Access plan](conditional-access.md)

[Preflight](#preflight-and-terraform-plan) · [Deployment](#deployment-verification) · [Conditional Access](#conditional-access-rollout) · [What If results](#what-if-validation) · [Live block test](#tenant-cutover-and-live-block-test) · [Teardown](#teardown-verification) · [Troubleshooting](#troubleshooting)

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

## Preflight and Terraform plan

The first VM choice, `Standard_D2as_v5`, was unavailable to the subscription and had zero Dasv5 quota in East US 2. Azure listed `Standard_D2s_v6` as available and its family had 10 vCPUs free. The new size needed two. The four-hour estimate was **$0.75**, with a **$3** planning allowance. [FinOps report](finops.md)

John had Microsoft 365 Business Premium with Entra ID P1. The authentication methods page showed usable Microsoft Authenticator and passkey methods.

<details>
<summary>John’s license and registered sign-in methods</summary>

![John Smith's Microsoft 365 Business Premium assignment with his sign-in address redacted](screenshots/john-business-premium-license.png)

![John's registered authentication methods with device details and method identifiers redacted](screenshots/john-mfa-methods-redacted.png)

</details>

Azure CLI verified that `Microsoft.DesktopVirtualization` was registered. In the Entra portal, Windows Cloud Login appeared under **Remote connection configuration** with the authentication protocol initially off.

<details>
<summary>Windows Cloud Login before SSO setup</summary>

**Remote connection settings**

![Windows Cloud Login in the Entra remote connection configuration list](screenshots/Screenshot%202026-12-16%20005524.png)

**Authentication protocol initially disabled**

![Windows Cloud Login authentication protocol set to No before it was enabled](screenshots/Screenshot%202026-12-16%20005619.png)

</details>

After the portal change, a read-only Graph check confirmed `isRemoteDesktopProtocolEnabled = true`. That verified the tenant-side protocol setting. Terraform configured SSO on the host pool. [Configure AVD SSO](https://learn.microsoft.com/en-us/azure/virtual-desktop/configure-single-sign-on)

Use Terraform 1.10 or later. Sign in to the intended tenant and select the lab subscription. Create a local `terraform.tfvars` with `subscription_id`, `tenant_id`, and `john_upn`. Use an account with permission to create the lab resources, assign Azure roles, and create the Entra group. Terraform generates a local VM administrator password and a short-lived host registration token. Keep the state, variable values, and any saved plan private.

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Security Defaults were still enabled at deployment. With `deploy_conditional_access_policies = false`, the approved plan showed **22 additions, zero changes, and zero deletions**. The two Terraform-managed lab MFA policies were deferred so the AVD deployment could proceed before the tenant migration.

<details>
<summary>Security Defaults at deployment</summary>

![Microsoft Entra Security Defaults set to Enabled, with the tenant confirmation banner](screenshots/security-defaults-enabled.png)

</details>

## Deployment verification

Terraform applied on December 16, 2026. The registration extension took about 11 minutes. Azure initially showed the host as **Unavailable**, then reported **Available** after the Entra join extension finished and host health refreshed. All seven health checks passed.

The desktop application group was published to the workspace. The Azure roles **Desktop Virtualization User** and **Virtual Machine User Login** were verified on John's access group. The VM reported `Windows_Client` licensing. In the Direct assignment host pool, `p21-avd-01` was assigned to John explicitly.

### Baseline Windows App sign-in

John signed in through [Windows App](https://windows.cloud.microsoft/), accepted the remote connection prompt for `p21-avd-01`, and opened the desktop. The connection prompt identified the host, and PowerShell confirmed the signed-in user.

<details>
<summary>Windows App sign-in and connection prompts</summary>

**Sign-in prompt**

![Windows App sign-in prompt with John's sign-in address redacted](screenshots/windows-app-sign-in-redacted.png)

**Connection request for p21-avd-01**

![Remote desktop consent prompt naming the host p21-avd-01](screenshots/avd-remote-desktop-consent-redacted.png)

</details>

Inside the desktop, `whoami` returned `azuread\johnsmith`. The separate Azure session record showed an active session on `p21-avd-01` at **06:52 UTC**.

![PowerShell inside the AVD desktop showing John's Entra account as the signed-in user](screenshots/Screenshot%202026-12-16%20015836.png)

## Conditional Access rollout

### Tenant coverage and emergency access

Before moving to Conditional Access, a read-only Graph check found Entra ID P1 or P2 coverage for all **22 enabled member accounts**. The portal showed the Business Premium seat assignment workflow. Two emergency accounts each had a direct, directory-wide **Global Administrator** assignment. The role images show the assignments with the account headers removed. Live emergency sign-in and recovery testing were not captured.

<details>
<summary>License assignment and emergency administrator roles</summary>

**Business Premium assignment workflow**

![Microsoft 365 admin center showing the Business Premium license assignment workflow](screenshots/Screenshot%202026-12-16%20021742.png)

**Emergency Account 1 — Direct Global Administrator assignment**

![Directory-wide Global Administrator assignment for the first emergency account](screenshots/emergency-admin-1-role-redacted.png)

**Emergency Account 2 — Direct Global Administrator assignment**

![Directory-wide Global Administrator assignment for the second emergency account](screenshots/emergency-admin-2-role-redacted.png)

</details>

### Remove John's directory admin role

John's Global Administrator assignment was removed for the standard-user test. The portal showed **No directory roles assigned**. A follow-up Graph check confirmed zero active directory roles, including inherited roles. His membership in the AVD access group was verified separately.

<details>
<summary>Confirmation prompt for removing Global Administrator</summary>

![Microsoft Entra confirmation prompt for removing John's Global Administrator assignment](screenshots/john-global-admin-removal-confirmation.png)

</details>

![Microsoft Entra showing no directory roles assigned to John Smith](screenshots/john-no-directory-roles.png)

### Stage the policies in Report-only

**Require multifactor authentication for all users** and **Block legacy authentication** started in **Report-only**. The exclusion views show the three selected user exclusions for each policy. Identifying account details are redacted.

<details>
<summary>Baseline policies and user exclusions</summary>

**Both policies in Report-only**

![All-users MFA and legacy authentication block policies in Report-only mode](screenshots/baseline-policies-report-only.png)

**All-users MFA exclusions**

![All-users MFA policy showing three excluded accounts with their details redacted](screenshots/mfa-all-users-exclusions-public.png)

**Legacy authentication exclusions**

![Legacy authentication block policy showing the exclusions and Report-only setting](screenshots/block-legacy-authentication-exclusions-public.png)

</details>

The lab's separate **AVD – Block John Smith Access** policy was drafted with John as the sole included user. The policy list below shows all three policies in **Report-only**.

<details>
<summary>Draft policy with John as the only included user</summary>

![Conditional Access policy draft scoped to John as the only included user](screenshots/john-block-policy-scope-redacted.png)

</details>

![John's AVD block policy listed alongside the two baseline report-only policies](screenshots/john-avd-block-policy-report-only.png)

## What If validation

### John Smith

The simulated AVD sign-in matched the all-users MFA policy and the John-specific AVD block policy. Both were **Report-only**.

![What If results showing the all-users MFA and John-specific AVD block policies match in Report-only mode](screenshots/john-conditional-access-what-if-report-only.png)

The legacy authentication policy did not match John's modern-authentication client. What If listed **Client app** as the reason.

<details>
<summary>What If result for legacy authentication</summary>

![What If results showing the legacy authentication block does not apply because of the client app](screenshots/john-what-if-legacy-auth-not-applied.png)

</details>

### Both emergency accounts

Under the simulated AVD conditions, none of the three report-only policies matched either emergency account. Both result screens listed **Users and groups**. These results document the simulation. Live recovery was still untested.

<details>
<summary>What If results for both emergency accounts</summary>

**Emergency Account 1 — No matching policies**

![What If results for the first emergency account showing all three policies out of scope](screenshots/emergency-admin-1-what-if-no-policies.png)

**Emergency Account 2 — No matching policies**

![What If results for the second emergency account showing all three policies out of scope](screenshots/emergency-admin-2-what-if-no-policies.png)

</details>

## Tenant cutover and live block test

Security Defaults were manually disabled in the Microsoft Entra admin center. A subsequent Graph check found four enabled policies for all-user MFA, selected-admin MFA, Azure management MFA, and blocking legacy authentication. The original two report-only templates remained separate. The earlier What If captures do not establish the scope of the enabled copies. [Microsoft's baseline migration guidance](https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults#move-from-security-defaults-to-conditional-access)

<details>
<summary>Security Defaults after the migration</summary>

![Entra admin center showing Security Defaults disabled during the Conditional Access migration](screenshots/security-defaults-disabled.png)

</details>

With **AVD – Block John Smith Access** enabled, John authenticated and then received **You don't have access to this**. Graph confirmed the policy was enabled at the time of verification. The screenshot is the evidence for the access denial. No matching Entra sign-in log entry was captured. The block policy later returned to **Report-only**, and no fresh successful sign-in was captured after that change.

![Windows App access denial after a successful sign-in, with the sign-in address redacted](screenshots/john-avd-access-denied-redacted.png)

## Teardown verification

On December 16, 2026, the disconnected lab session was signed out and the session host registration was removed. Terraform destroyed all 22 managed resources. At **10:09 UTC**, Azure confirmed that `rg-p21-avd-eus2` and the `P21-AVD-Users` Entra group were gone, and Terraform state contained zero resources. The estimated infrastructure cost through teardown was **$0.78**. [FinOps closeout](finops.md#teardown-cost-estimate)

The manually managed **AVD – Block John Smith Access** policy remained in **Report-only** during teardown.

> **Evidence note**  
> The Terraform apply and destroy counts, seven host health checks, and Azure session record are documented in the lab notes. The repository has no screenshots of those checks.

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
