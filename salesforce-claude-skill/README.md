# Salesforce Claude Skill

A comprehensive knowledge injection system that makes Claude an expert in Salesforce development, administration, and architecture — without needing to learn on the fly.

## What Is This?

This repository is a **Claude Skill**: a structured collection of system prompts, documentation, code examples, and reference material that gives Claude deep, contextual knowledge of the Salesforce platform. When loaded, Claude can:

- Write production-quality Apex, LWC, SOQL, and Visualforce code
- Design secure, scalable data models and integration architectures
- Guide deployment strategies across sandboxes, scratch orgs, and production
- Recommend declarative solutions before code where appropriate
- Flag governor limits, security risks, and anti-patterns proactively
- Reference official Salesforce documentation accurately

## Who Is This For?

| Audience | Use Case |
|---|---|
| **Developers** | Write Apex triggers, LWC components, REST integrations, test classes |
| **Admins** | Configure objects, flows, permission sets, sharing rules |
| **Architects** | Design multi-cloud solutions, integration patterns, data models |
| **DevOps Engineers** | Set up CI/CD pipelines, manage metadata deployments |
| **Consultants** | Quickly prototype solutions, review org configurations |

## Repository Structure

```
salesforce-claude-skill/
├── README.md                          ← You are here
├── CONTRIBUTING.md                    ← Contribution guidelines
├── LICENSE                            ← MIT License
│
├── system-prompt/
│   └── Salesforce-system-prompt.md    ← Master system prompt for Claude
│
├── docs/
│   ├── foundation/
│   │   ├── 01-platform-architecture.md
│   │   ├── 02-data-model-and-objects.md
│   │   ├── 03-security-model.md
│   │   ├── 04-multi-tenancy-and-governor-limits.md
│   │   ├── 05-declarative-development.md
│   │   └── 06-editions-and-licensing.md
│   │
│   ├── development/
│   │   ├── apex-fundamentals.md
│   │   ├── apex-best-practices.md
│   │   ├── lwc-fundamentals.md
│   │   ├── lwc-best-practices.md
│   │   ├── soql-sosl-fundamentals.md
│   │   ├── testing-fundamentals.md
│   │   └── visualforce-and-aura.md
│   │
│   ├── deployment/
│   │   ├── devops-and-deployment.md
│   │   └── scratch-orgs-and-sandboxes.md
│   │
│   ├── integration/
│   │   ├── integration-patterns.md
│   │   └── api-overview.md
│   │
│   ├── automation/
│   │   └── flows-and-process-automation.md
│   │
│   └── admin/
│       └── configuration-and-setup.md
│
├── examples/
│   ├── apex/
│   │   ├── trigger-framework/
│   │   │   ├── TriggerHandler.cls
│   │   │   ├── AccountTriggerHandler.cls
│   │   │   └── AccountTrigger.trigger
│   │   ├── rest-callout/
│   │   │   ├── ExternalServiceCallout.cls
│   │   │   └── ExternalServiceCalloutTest.cls
│   │   ├── batch-apex/
│   │   │   ├── AccountCleanupBatch.cls
│   │   │   └── AccountCleanupBatchTest.cls
│   │   └── rest-service/
│   │       ├── AccountRestService.cls
│   │       └── AccountRestServiceTest.cls
│   ├── lwc/
│   │   ├── dataTable/
│   │   │   ├── dataTable.html
│   │   │   ├── dataTable.js
│   │   │   └── dataTable.js-meta.xml
│   │   └── recordForm/
│   │       ├── recordForm.html
│   │       ├── recordForm.js
│   │       └── recordForm.js-meta.xml
│   ├── soql/
│   │   └── common-queries.soql
│   └── metadata/
│       ├── custom-object.object-meta.xml
│       └── permission-set.permissionset-meta.xml
│
└── reference/
    ├── terminology.md
    ├── limits-reference.md
    └── api-reference-summary.md
```

## How to Use

### Option 1: Claude Project Knowledge (Recommended)

1. Clone or download this repository
2. In a Claude Project, upload the `system-prompt/Salesforce-system-prompt.md` as the project system prompt
3. Upload the `docs/`, `examples/`, and `reference/` folders as project knowledge
4. Start chatting — Claude now has deep Salesforce expertise

### Option 2: Conversation-Level Context

1. Copy the contents of `system-prompt/Salesforce-system-prompt.md`
2. Paste it at the beginning of a new conversation
3. Reference specific docs or examples as needed during the conversation

### Option 3: VS Code with GitHub Copilot

1. Clone this repository into your Salesforce project workspace
2. Reference files via `@workspace` in GitHub Copilot Chat
3. Or configure as a custom instruction source in your IDE settings

### Option 4: API Integration

```python
import anthropic

# Load the system prompt
with open("system-prompt/Salesforce-system-prompt.md", "r") as f:
    system_prompt = f.read()

client = anthropic.Anthropic()
message = client.messages.create(
    model="claude-sonnet-4-20250514",
    max_tokens=8192,
    system=system_prompt,
    messages=[
        {"role": "user", "content": "Write a trigger that prevents duplicate Contacts based on email."}
    ]
)
```

## Primary IDE & Tooling

This skill is optimized for developers using:

- **VS Code** with **Salesforce Extensions Pack** (Apex, LWC, SOQL, metadata)
- **Salesforce CLI (sf)** for org management, deployments, data operations
- **SFDX** project structure conventions
- **Git** for version control and CI/CD integration

## Key Documentation Sources

This skill references and is aligned with:

- [Apex Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/)
- [Lightning Web Components Developer Guide](https://developer.salesforce.com/docs/platform/lwc/guide)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/)
- [SOQL & SOSL Reference](https://developer.salesforce.com/docs/atlas.en-us.soql_sosl.meta/soql_sosl/)
- [Metadata API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_meta.meta/api_meta/)
- [Salesforce Security Guide](https://developer.salesforce.com/docs/atlas.en-us.securityImplGuide.meta/securityImplGuide/)
- [Salesforce Architects Resources](https://architect.salesforce.com/)
- [Platform Events Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.platform_events.meta/platform_events/)
- [Salesforce Help & Training](https://help.salesforce.com/)
- [Trailhead](https://trailhead.salesforce.com/)

## Content Policy

- All content targets the **latest stable Salesforce release** (Spring '25 / API v63.0 at time of writing)
- Version-specific behavior is called out explicitly
- Code examples use **API v60.0+** unless otherwise noted
- Governor limit values reflect the latest published documentation

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
