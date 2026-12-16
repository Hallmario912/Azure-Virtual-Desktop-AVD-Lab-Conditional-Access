# FinOps evaluation

**Review status** · Approved by the lab owner on December 16, 2026. The run-to-date estimate is approved for the lab record. Final charges are pending posted billing data.

**Teardown estimate** · The lab was removed on December 16, 2026. The modeled infrastructure total through teardown was **$0.78**. The last estimate before teardown was **$0.75** at 09:57 UTC.

**Run-to-date estimate** · At **09:57 UTC on December 16, 2026**, Azure reported the VM **Running**. The modeled cost was **$0.75**, including about **$0.57** in fixed infrastructure costs and **$0.17** for **3.82 GB** of observed NAT traffic. The total uses unrounded amounts. Azure Cost Management returned no posted charges for the lab resource group at that time.

The original four-hour plan was **$0.75**, with a **$3 planning allowance** for provisioning, cleanup, and variable charges. John’s existing Business Premium license covers his AVD and Conditional Access entitlement.

## Rate assumptions

USD pay-as-you-go planning rates reviewed December 16, 2026. AVD Windows client session hosts use Linux compute rates with eligible user access rights. Compute uses the Azure Retail Prices API rate for East US 2. Disk and NAT use reference rates. Reprice the exact configuration against the selected subscription offer before deployment. [AVD pricing](https://azure.microsoft.com/en-us/pricing/details/virtual-desktop/) · [Azure Retail Prices API](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices) · [Standard SSD reference rates](https://getnerdio.com/wp-content/uploads/2025/03/Azure-Sales-Training-Slides-Understanding-Azure-Billing1.pdf#page=32) · [Azure Pricing Calculator](https://azure.microsoft.com/en-us/pricing/calculator/)

| Azure meter | Rate used | Four hours |
| --- | ---: | ---: |
| `Standard_D2s_v6`, 2 vCPU and 8 GiB RAM | $0.101/hour | $0.40 |
| 128 GiB E10 Standard SSD LRS OS disk | $9.60/month, prorated at 730 hours | $0.05 |
| Standard NAT Gateway | $0.045/hour | $0.18 |
| Standard public IPv4 for NAT | $0.005/hour | $0.02 |
| NAT data processing | $0.045/GB × 2 GB | $0.09 |
| **Modeled total** | | **$0.75** |

Totals use unrounded rates. The model excludes SSD transactions, applicable bandwidth, taxes, and optional diagnostic export. The 2 GB input is a modeling assumption. Image provisioning, updates, and usage can increase traffic. [Managed disks](https://azure.microsoft.com/en-us/pricing/details/managed-disks/) · [NAT Gateway pricing](https://azure.microsoft.com/en-us/pricing/details/azure-nat-gateway/) · [Public IP pricing](https://azure.microsoft.com/en-us/pricing/details/ip-addresses/)

## Runtime comparison

| Scenario | VM hours | Disk, NAT, and IP hours | Base cost | Cost with 2 GB NAT traffic |
| --- | ---: | ---: | ---: | ---: |
| First lab and same-day cleanup | 4 | 4 | $0.66 | $0.75 |
| Full workday including setup and cleanup | 8 | 8 | $1.31 | $1.40 |
| Extended same-day run | 12 | 12 | $1.97 | $2.06 |
| Left running for 24 hours | 24 | 24 | $3.94 | $4.03 |
| Left running for 48 hours | 48 | 48 | $7.88 | $7.97 |
| Four weekly sessions, networking and disk retained | 16 | 730 | $47.72 | $47.81 |
| VM deallocated all month, networking and disk retained | 0 | 730 | $46.10 | $46.19 |
| VM running all month | 730 | 730 | $119.83 | $119.92 |

Model = VM hours × $0.101 + retained hours × ($9.60 ÷ 730 + $0.045 + $0.005) + processed GB × $0.045. The retained NAT Gateway and IP alone cost **$36.50/month** at these rates. For a one-person lab, deallocate after sign-out if taking a break and verify `PowerState/deallocated`. For a one-off lab, remove the disk, NAT Gateway, and public IP with the rest of the lab at teardown. [Azure VM billing states](https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing)

At the modeled rates, the lab accrues about **$0.16 per hour** while the VM is allocated. If the VM is deallocated and the disk, NAT Gateway, and public IP are retained, the fixed cost falls to about **$0.06 per hour** or **$1.52 per day**. These projections exclude usage-based charges.

The original Dasv5 family had zero vCPU quota in the selected subscription. The Dsv6 family and East US 2 each had 10 vCPUs available at preflight, and Azure listed `Standard_D2s_v6` as available. The selected Windows 11 Enterprise 25H2 image was available in East US 2 and reported a 127 GiB source OS disk, which fits the modeled 128 GiB tier. [Dsv6 sizes](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/dsv6-series) · [Windows 11 on Azure](https://learn.microsoft.com/en-us/azure/virtual-machines/windows/windows-desktop-multitenant-hosting-deployment)

## Licensing

John's assigned Microsoft 365 Business Premium license covers Windows client AVD access and Entra ID P1 for Conditional Access. The deployed VM reported the `Windows_Client` license type. The Azure infrastructure estimates exclude Microsoft 365 licensing and any charges associated with the tenant-wide Conditional Access migration. [AVD licensing](https://learn.microsoft.com/en-us/azure/virtual-desktop/licensing) · [Apply Windows licensing to session hosts](https://learn.microsoft.com/en-us/azure/virtual-desktop/apply-windows-license) · [Entra licensing](https://learn.microsoft.com/en-us/entra/fundamentals/licensing)

## Runtime and billing evidence

- Azure recorded public IP and NAT Gateway creation events around **06:25 UTC**, and the VM and OS disk creation times were **06:27 UTC**. Azure reported the VM running at **09:57 UTC**, and the Activity Log showed no successful stop or deallocation in the observed window. The model uses about **3 hours 29 minutes** of VM and disk lifetime and **3 hours 31 minutes** of NAT Gateway and public IP lifetime. [Deployment verification](README.md#deployment-verification)
- The block test was captured around **09:10 UTC**. The NAT Gateway **Bytes** metric totaled **3,815,953,072 bytes** across 207 one-minute samples through **09:56 UTC**. The estimate converts this to decimal GB and applies the planning rate of $0.045/GB. [Block-test evidence](screenshots/john-avd-access-denied-redacted.png) · [Azure NAT Gateway metrics](https://learn.microsoft.com/en-us/azure/nat-gateway/nat-metrics)
- After the Azure CLI sign-in, the month-to-date Actual Cost query for `rg-p21-avd-eus2` returned no posted rows. The cost estimate uses observed lifetime and traffic with retail rates. Final charges are pending billing data. [Cost Management data availability](https://learn.microsoft.com/en-us/azure/cost-management-billing/costs/understand-cost-mgt-data)

## Track and close out

1. Use a dedicated resource group such as `rg-p21-avd-eus2` and tag resources `Project=21-AVD`. If Cost Management supports it for the selected subscription, set a proposed $5 monthly alert scoped to the lab RG at 50%, 80%, and 100% actual cost. Budget alerts can lag and do not cap spending. [Azure Cost Management budgets](https://learn.microsoft.com/en-us/azure/cost-management/tutorial-acm-create-budgets)
2. Record when the VM, disk, NAT Gateway, and public IP are created and removed. Use manual VM start and deallocation for the first run.
3. After sign-out and approved teardown, verify removal of the session host and billable dependencies. Clean up the lab's Entra policies and group through the lab's own configuration.
4. When Cost Management posts usage, group the lab's actual cost by meter and compare VM hours, disk, NAT, IP, data processing, and any additional charges against the estimate.

## Teardown cost estimate

Terraform destroyed all 22 managed resources. At **10:09 UTC**, the resource group and its billable VM, disk, NAT Gateway, and public IP were gone. The estimate uses that verification time as a conservative end for the fixed meters because individual deletion timestamps were unavailable. The last NAT snapshot contained **3,821,745,598 bytes** through **10:03 UTC** and may exclude traffic in the final minutes. At the existing rates, the fixed estimates total **$0.61** and the observed NAT traffic adds **$0.17**. Reconcile the **$0.78** estimate against posted usage when it becomes available. [Teardown verification](README.md#teardown-verification)
