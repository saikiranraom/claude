# Scratch Orgs and Sandboxes

## Table of Contents
- [Overview](#overview)
- [Scratch Orgs](#scratch-orgs)
- [Sandboxes](#sandboxes)
- [Scratch Orgs vs Sandboxes](#scratch-orgs-vs-sandboxes)
- [Development Workflows](#development-workflows)

---

## Overview

Salesforce provides two types of development/testing environments:

| Environment | Purpose | Source | Lifespan | Data |
|---|---|---|---|---|
| **Scratch Org** | Feature development, CI testing | Dev Hub | 1–30 days | Empty (source-push) |
| **Developer Sandbox** | Development, testing | Production | Permanent | No data copy |
| **Developer Pro Sandbox** | Development with data | Production | Permanent | No data copy |
| **Partial Copy Sandbox** | QA, UAT with sample data | Production | Permanent | Template-based subset |
| **Full Copy Sandbox** | Staging, load testing | Production | Permanent | Full data copy |

## Scratch Orgs

### Enable Dev Hub

```
Setup → Dev Hub → Enable Dev Hub
```

### Scratch Org Definition File

```json
{
  "orgName": "My Feature Org",
  "edition": "Developer",
  "features": [
    "EnableSetPasswordInApi",
    "Communities",
    "ServiceCloud",
    "HealthCloud"
  ],
  "settings": {
    "lightningExperienceSettings": {
      "enableS1DesktopEnabled": true
    },
    "securitySettings": {
      "passwordPolicies": {
        "enableSetPasswordInApi": true
      }
    },
    "communitiesSettings": {
      "enableNetworksEnabled": true
    },
    "omniChannelSettings": {
      "enableOmniChannel": true
    }
  }
}
```

### Scratch Org Commands

```bash
# Create scratch org
sf org create scratch \
  --definition-file config/project-scratch-def.json \
  --alias feature-org \
  --duration-days 7 \
  --set-default

# Push source to scratch org
sf project deploy start --target-org feature-org

# Pull changes from scratch org
sf project retrieve start --target-org feature-org

# Assign permission set
sf org assign permset --name My_Permission_Set --target-org feature-org

# Import test data
sf data import tree --files data/Account.json --target-org feature-org

# Open the org
sf org open --target-org feature-org

# View scratch org info
sf org display --target-org feature-org

# List all scratch orgs
sf org list --all

# Delete scratch org
sf org delete scratch --target-org feature-org --no-prompt
```

### Export/Import Data for Scratch Orgs

```bash
# Export data from source org (follow relationships)
sf data export tree \
  --query "SELECT Id, Name, Industry, (SELECT FirstName, LastName, Email FROM Contacts) FROM Account WHERE Industry = 'Technology'" \
  --prefix sample \
  --output-dir data/ \
  --target-org source-org

# Import data into scratch org
sf data import tree \
  --files data/sample-Accounts.json \
  --target-org feature-org

# Data plan for multiple objects with relationships
sf data export tree \
  --query "SELECT Id, Name FROM Account LIMIT 10" \
  --plan \
  --output-dir data/ \
  --target-org source-org
```

### Scratch Org Shape

```bash
# Create org shape from an existing org
sf org create shape --target-org source-org

# Use shape in definition
# In project-scratch-def.json:
{
  "orgName": "Shaped Org",
  "sourceOrg": "00Dxx0000000000"
}
```

## Sandboxes

### Sandbox Types

| Type | Storage | Data | Refresh Interval | Use Case |
|---|---|---|---|---|
| **Developer** | 200 MB | Metadata only | 1 day | Individual development |
| **Developer Pro** | 1 GB | Metadata only | 1 day | Larger development, API testing |
| **Partial Copy** | 5 GB | Metadata + template data | 5 days | QA, integration testing |
| **Full Copy** | Same as prod | Full copy | 29 days | Staging, UAT, performance testing |

### Create Sandbox (CLI)

```bash
# Create a developer sandbox
sf org create sandbox \
  --name DevSB \
  --license-type Developer \
  --alias dev-sandbox \
  --target-org prod-org

# Create with definition file
sf org create sandbox \
  --definition-file config/dev-sandbox-def.json \
  --alias qa-sandbox \
  --target-org prod-org

# Resume monitoring sandbox creation
sf org resume sandbox --name DevSB --target-org prod-org
```

### Sandbox Definition File

```json
{
  "sandboxName": "QASandbox",
  "licenseType": "PARTIAL",
  "templateId": "0TT...",
  "description": "QA testing environment",
  "autoActivate": true
}
```

### Sandbox Login

```bash
# Authenticate to sandbox
sf org login web \
  --alias qa-sandbox \
  --instance-url https://test.salesforce.com

# Username format: username.sandboxName
# e.g., admin@myorg.com.qasandbox
```

## Scratch Orgs vs Sandboxes

| Criteria | Scratch Org | Sandbox |
|---|---|---|
| **Created from** | Dev Hub (shape/definition) | Production org |
| **Duration** | 1–30 days | Permanent until deleted |
| **Source tracking** | Yes | Yes (in source-tracked sandboxes) |
| **Metadata** | Pushed via CLI | Copied from production |
| **Data** | Must be seeded | Copied or empty |
| **Daily limits** | Based on Dev Hub edition | Based on org edition |
| **CI/CD** | Excellent (ephemeral, scriptable) | Possible but heavier |
| **Cost** | Included with Dev Hub | Limited by edition/license |

## Development Workflows

### Scratch Org Flow (Recommended for Teams)

```
1. sf project generate --name my-feature
2. git checkout -b feature/JIRA-123
3. sf org create scratch --alias JIRA-123-dev --duration-days 7
4. sf project deploy start --target-org JIRA-123-dev
5. sf org assign permset --name My_Perm_Set
6. sf data import tree --files data/sample.json
7. # Develop in org or in VS Code → push/pull
8. sf project retrieve start  # Pull changes
9. git add . && git commit -m "feat: JIRA-123 new feature"
10. git push origin feature/JIRA-123
11. # CI creates fresh scratch org, deploys, runs tests
12. # PR review → merge → deploy to sandbox/prod
13. sf org delete scratch --target-org JIRA-123-dev --no-prompt
```

### Sandbox Flow (Traditional)

```
1. Create Developer Sandbox from production
2. Authenticate via CLI
3. Develop directly or push from source
4. Test in sandbox
5. Create outbound change set OR deploy via CLI to next sandbox
6. UAT in Partial/Full sandbox
7. Deploy to production
```

---

## Further Reading

- [Scratch Org Definition Configuration](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_scratch_orgs_def_file.htm)
- [Salesforce Sandboxes](https://help.salesforce.com/s/articleView?id=sf.deploy_sandboxes_intro.htm)
- [Source Tracking](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_source_tracking.htm)
