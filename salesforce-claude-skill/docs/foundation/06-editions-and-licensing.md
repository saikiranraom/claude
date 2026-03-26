# 06 — Salesforce Editions and Licensing

## Table of Contents
- [Overview](#overview)
- [Editions Comparison](#editions-comparison)
- [License Types](#license-types)
- [Feature Availability by Edition](#feature-availability-by-edition)
- [Developer Limits by Edition](#developer-limits-by-edition)
- [Add-On Licenses](#add-on-licenses)
- [Cloud Products](#cloud-products)
- [Choosing the Right Edition](#choosing-the-right-edition)

---

## Overview

Salesforce is sold as a **subscription service** organized by **editions** (determines feature availability), **clouds** (determines functionality), and **user licenses** (determines per-user capabilities). Understanding the licensing model is critical for architects and consultants because it directly impacts what you can build and how.

## Editions Comparison

| Feature | Essentials | Professional | Enterprise | Unlimited | Performance |
|---|---|---|---|---|---|
| **Custom Objects** | 10 | 50 | 200 | 2,000 | 2,000 |
| **Custom Apps** | 5 | 10 | Unlimited | Unlimited | Unlimited |
| **Flows** | Limited | Yes | Yes | Yes | Yes |
| **Apex & Triggers** | No | No | Yes | Yes | Yes |
| **LWC (Custom)** | No | No | Yes | Yes | Yes |
| **API Access** | No | No | Yes | Yes | Yes |
| **Sandboxes** | No | 1 Dev | 25 Dev + 1 Partial | 100 Dev + 5 Partial + 1 Full | 100 Dev + 5 Partial + 1 Full |
| **Scratch Orgs** | No | No | Yes | Yes | Yes |
| **Custom Profiles/Perms** | No | No | Yes | Yes | Yes |
| **Knowledge** | No | Add-on | Add-on | Included | Included |
| **Platform Events** | No | No | Yes | Yes | Yes |
| **Change Sets** | No | No | Yes | Yes | Yes |
| **Shield Encryption** | No | No | Add-on | Add-on | Included |
| **Event Monitoring** | No | No | Add-on | Add-on | Included |
| **Price (approx/user/mo)** | $25 | $80 | $165 | $330 | $500 |

> **Warning:** Essentials and Professional editions **do not support Apex, LWC, or API access**. If your solution requires custom development, you need at minimum **Enterprise Edition**.

## License Types

### User License Types

| License | Description | Common Use |
|---|---|---|
| **Salesforce** | Full CRM access (Sales + Service Cloud features) | Internal sales reps, service agents |
| **Salesforce Platform** | Custom apps only (no standard Sales/Service objects) | Internal users of custom apps |
| **Salesforce Platform Plus** | Platform + additional objects (Campaigns, Opportunities) | Extended custom app users |
| **Identity** | Login, SSO, identity features only | Portal authentication |
| **External Identity** | External users (Experience Cloud authentication) | Customer/partner portal login |
| **Customer Community** | Experience Cloud — basic access | Customer self-service portals |
| **Customer Community Plus** | Experience Cloud — sharing, reports, dashboards | Advanced customer portals |
| **Partner Community** | Experience Cloud — partner-focused features | Partner portals (PRM) |
| **Chatter Free** | Chatter only, no CRM access | Company-wide collaboration |
| **Chatter External** | External collaborators | Vendor/partner collaboration |

### Permission Set Licenses

Some features require a **Permission Set License** (PSL) before the permission set can be assigned:

| PSL | Unlocks |
|---|---|
| Sales Cloud Einstein | Einstein Lead Scoring, Opportunity Insights |
| Service Cloud Einstein | Einstein Case Classification, Bots |
| Health Cloud | Health Cloud-specific objects and features |
| Financial Services Cloud | FSC-specific objects and features |
| CRM Analytics Plus | Tableau CRM / CRM Analytics |
| Salesforce CPQ | Configure-Price-Quote functionality |
| Field Service | Field Service Lightning features |

## Feature Availability by Edition

### Development Features

| Feature | Professional | Enterprise | Unlimited |
|---|---|---|---|
| Apex code | ❌ | ✅ | ✅ |
| Custom LWC | ❌ | ✅ | ✅ |
| Visualforce | ❌ | ✅ | ✅ |
| Platform Events | ❌ | ✅ | ✅ |
| Change Data Capture | ❌ | ✅ | ✅ |
| REST/SOAP API | ❌ | ✅ | ✅ |
| Bulk API | ❌ | ✅ | ✅ |
| Metadata API | ❌ | ✅ | ✅ |
| Tooling API | ❌ | ✅ | ✅ |

### Automation Features

| Feature | Professional | Enterprise | Unlimited |
|---|---|---|---|
| Flows (all types) | ✅ | ✅ | ✅ |
| Approval Processes | ✅ | ✅ | ✅ |
| Validation Rules | ✅ | ✅ | ✅ |
| Platform Events | ❌ | ✅ | ✅ |
| Scheduled Flows | Limited | ✅ | ✅ |

### Security Features

| Feature | Professional | Enterprise | Unlimited |
|---|---|---|---|
| Profiles | ✅ (limited edits) | ✅ | ✅ |
| Permission Sets | ✅ | ✅ | ✅ |
| Permission Set Groups | ❌ | ✅ | ✅ |
| Sharing Rules | Limited | ✅ | ✅ |
| Custom Permissions | ❌ | ✅ | ✅ |
| Shield Platform Encryption | ❌ | Add-on | Add-on |
| Event Monitoring | ❌ | Add-on | Add-on |

## Developer Limits by Edition

| Limit | Enterprise | Unlimited | Performance |
|---|---|---|---|
| Custom objects | 200 | 2,000 | 2,000 |
| Custom fields per object | 500 | 800 | 800 |
| Custom relationships per object | 40 | 40 | 40 |
| Lightning pages (FlexiPages) | Unlimited | Unlimited | Unlimited |
| Validation rules per object | 500 | 500 | 500 |
| Flows per org | 500 active | 2,000 active | 2,000 active |
| Apex classes | 1,500 triggers + classes | 6,000 | 6,000 |
| Apex code size | 6 MB (compressed) | 6 MB | 6 MB |
| LWC components | No hard limit | No hard limit | No hard limit |
| Custom labels | 5,000 | 5,000 | 5,000 |
| Custom metadata types | 200 | 200 | 200 |

## Add-On Licenses

| Add-On | What It Provides |
|---|---|
| **API Calls Increase** | Additional API calls per 24 hours |
| **Additional Data Storage** | Extra data storage (GB increments) |
| **Additional File Storage** | Extra file storage (GB increments) |
| **Additional Sandboxes** | More sandbox environments |
| **Shield** | Platform Encryption + Event Monitoring + Field Audit Trail |
| **Data Mask** | Mask sensitive data in sandboxes |
| **Salesforce Backup** | Native backup and restore |
| **Salesforce Functions** | Elastic compute (Evergreen) — being retired |

## Cloud Products

Salesforce sells industry-specific and function-specific "clouds":

| Cloud | Primary Audience | Key Objects/Features |
|---|---|---|
| **Sales Cloud** | Sales teams | Leads, Opportunities, Forecasting, CPQ |
| **Service Cloud** | Support teams | Cases, Knowledge, Entitlements, Omni-Channel |
| **Health Cloud** | Healthcare | Care Plans, Care Programs, Clinical Encounters, Patient Timeline |
| **Financial Services Cloud** | Banking/Insurance | Financial Accounts, Financial Goals, Actionable Relationship Center |
| **Experience Cloud** | External portals | Sites, Communities, Guest Users, Content |
| **Marketing Cloud** | Marketers | Journeys, Email Studio, Audience Builder |
| **Commerce Cloud** | E-commerce | Storefronts, Catalogs, Baskets, Orders |
| **Analytics Cloud (CRM Analytics)** | BI/Analytics | Datasets, Lenses, Dashboards, Recipes |
| **Field Service** | Field technicians | Work Orders, Service Appointments, Resource Management |
| **Education Cloud** | Higher education | Academic Programs, Learning, Recruitment |
| **Nonprofit Cloud** | Nonprofits | Donations, Programs, Volunteer Management |

## Choosing the Right Edition

### Decision Criteria

```
Need Apex/LWC/API development?
├── No → Professional or Essentials
└── Yes → Enterprise or higher
    ├── Need >200 custom objects?
    │   └── Yes → Unlimited
    ├── Need Full Sandbox?
    │   └── Yes → Unlimited or Performance
    ├── Need Shield encryption as standard?
    │   └── Yes → Performance
    └── Standard development → Enterprise
```

### Common Recommendations

| Scenario | Recommended Edition |
|---|---|
| Small business, no custom dev | Professional |
| Mid-market with custom development | Enterprise |
| Large enterprise with extensive customization | Unlimited |
| ISV building managed packages | Partner Developer Edition + packaging org |
| Learning and training | Developer Edition (free) or Trailhead Playground |

> **Best Practice:** Start with Enterprise Edition if you anticipate custom development. Upgrading from Professional to Enterprise is possible but involves re-implementation of any workarounds built to compensate for Pro's limitations.

---

## Further Reading

- [Salesforce Editions & Pricing](https://www.salesforce.com/editions-pricing/overview/)
- [Salesforce Licenses Reference](https://help.salesforce.com/s/articleView?id=sf.users_licenses_overview.htm)
- [Permission Set License Reference](https://help.salesforce.com/s/articleView?id=sf.users_permissionset_licenses_view.htm)
- [Feature Allocations by Edition](https://help.salesforce.com/s/articleView?id=sf.overview_limits_general.htm)
