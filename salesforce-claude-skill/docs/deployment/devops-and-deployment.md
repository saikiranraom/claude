# DevOps and Deployment

## Table of Contents
- [Deployment Models](#deployment-models)
- [Salesforce CLI (sf)](#salesforce-cli-sf)
- [Source-Driven Development](#source-driven-development)
- [Metadata API Deployment](#metadata-api-deployment)
- [Change Sets](#change-sets)
- [CI/CD Pipelines](#cicd-pipelines)
- [Packaging](#packaging)
- [Deployment Best Practices](#deployment-best-practices)
- [Troubleshooting Deployments](#troubleshooting-deployments)

---

## Deployment Models

| Model | Best For | Tool |
|---|---|---|
| **Change Sets** | Simple org-to-org pushes | Setup UI |
| **Metadata API** | Automated CI/CD, large deployments | Salesforce CLI, ANT |
| **2nd Generation Packages (2GP)** | ISV apps, AppExchange | Salesforce CLI |
| **Unlocked Packages** | Modular orgs, team collaboration | Salesforce CLI |
| **Org-Dependent Unlocked Packages** | Components with org dependencies | Salesforce CLI |
| **DevOps Center** | Low-code change tracking | Setup UI |

## Salesforce CLI (sf)

### Installation and Auth

```bash
# Install Salesforce CLI
npm install @salesforce/cli --global

# Verify version
sf version

# Authorize an org (web login)
sf org login web --alias my-org --set-default

# Authorize with JWT (headless CI/CD)
sf org login jwt \
  --client-id YOUR_CONNECTED_APP_ID \
  --jwt-key-file path/to/server.key \
  --username admin@myorg.com \
  --alias prod-org \
  --instance-url https://login.salesforce.com

# List authorized orgs
sf org list

# Open an org in the browser
sf org open --target-org my-org
```

### Project Setup

```bash
# Create a new project
sf project generate --name my-project --template standard

# Project structure
my-project/
├── config/
│   └── project-scratch-def.json
├── force-app/
│   └── main/
│       └── default/
│           ├── classes/
│           ├── lwc/
│           ├── objects/
│           ├── triggers/
│           └── ...
├── manifest/
│   └── package.xml
├── scripts/
├── sfdx-project.json
└── .forceignore
```

### Common Commands

```bash
# Pull metadata from org (source tracking)
sf project retrieve start --target-org my-org

# Push metadata to org (source tracking)
sf project deploy start --target-org my-org

# Deploy specific metadata
sf project deploy start --source-dir force-app/main/default/classes
sf project deploy start --metadata ApexClass:MyService
sf project deploy start --manifest manifest/package.xml

# Deploy with tests
sf project deploy start \
  --source-dir force-app \
  --test-level RunLocalTests \
  --target-org prod-org

# Validate only (check deploy without committing)
sf project deploy validate \
  --source-dir force-app \
  --test-level RunLocalTests \
  --target-org prod-org

# Quick deploy (after successful validation)
sf project deploy quick --job-id 0Af...

# Retrieve specific components
sf project retrieve start --metadata ApexClass:MyService,CustomObject:Account
sf project retrieve start --manifest manifest/package.xml

# Run Apex tests
sf apex run test --test-level RunLocalTests --target-org my-org --wait 10
sf apex run test --class-names MyServiceTest,MyControllerTest

# Execute anonymous Apex
sf apex run --file scripts/apex/seed-data.apex --target-org my-org

# Run SOQL query
sf data query --query "SELECT Id, Name FROM Account LIMIT 10" --target-org my-org
```

## Source-Driven Development

### sfdx-project.json

```json
{
  "packageDirectories": [
    {
      "path": "force-app/main/default",
      "default": true,
      "package": "MyApp",
      "versionName": "Spring Release",
      "versionNumber": "1.2.0.NEXT"
    },
    {
      "path": "force-app/unpackaged",
      "default": false
    }
  ],
  "namespace": "",
  "sfdcLoginUrl": "https://login.salesforce.com",
  "sourceApiVersion": "60.0"
}
```

### .forceignore

```
# Ignore common items
**/jsconfig.json
**/.eslintrc.json
**/__tests__/**

# Ignore profiles (manage separately)
**/profiles/**

# Ignore specific metadata types
**/settings/Account.settings-meta.xml

# Ignore destructive changes manifest
destructiveChanges/
```

### package.xml (Manifest)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Package xmlns="http://soap.sforce.com/2006/04/metadata">
    <types>
        <members>*</members>
        <name>ApexClass</name>
    </types>
    <types>
        <members>*</members>
        <name>ApexTrigger</name>
    </types>
    <types>
        <members>*</members>
        <name>LightningComponentBundle</name>
    </types>
    <types>
        <members>Account</members>
        <members>Contact</members>
        <members>My_Custom_Object__c</members>
        <name>CustomObject</name>
    </types>
    <types>
        <members>Account.My_Custom_Field__c</members>
        <name>CustomField</name>
    </types>
    <types>
        <members>*</members>
        <name>FlexiPage</name>
    </types>
    <types>
        <members>*</members>
        <name>Flow</name>
    </types>
    <types>
        <members>*</members>
        <name>PermissionSet</name>
    </types>
    <version>60.0</version>
</Package>
```

## Metadata API Deployment

### Test Levels

| Level | Description | When to Use |
|---|---|---|
| `NoTestRun` | Skip all tests | Sandbox/dev deploys |
| `RunSpecifiedTests` | Run named test classes | Targeted production deploys |
| `RunLocalTests` | Run all non-managed tests | Standard production deploys |
| `RunAllTestsInOrg` | Run all tests including managed | Full regression |

### Destructive Changes

```xml
<!-- destructiveChanges/destructiveChanges.xml -->
<?xml version="1.0" encoding="UTF-8"?>
<Package xmlns="http://soap.sforce.com/2006/04/metadata">
    <types>
        <members>ObsoleteClass</members>
        <name>ApexClass</name>
    </types>
    <types>
        <members>Old_Field__c</members>
        <name>CustomField</name>
    </types>
</Package>
```

```bash
# Deploy with destructive changes
sf project deploy start \
  --source-dir force-app \
  --post-destructive-changes destructiveChanges/destructiveChanges.xml \
  --test-level RunLocalTests
```

## Change Sets

> **Warning**: Change sets are simple but limited. They don't support version control, can't be automated, and provide no rollback. Use for quick ad-hoc changes only.

### Change Set Workflow
1. **Outbound Change Set**: Create in source org → add components → upload
2. **Inbound Change Set**: Validate in target org → deploy
3. Components travel one-way — no rollback mechanism

### Change Set Limitations
- No version control integration
- No destructive changes (deletions)
- Cannot deploy between unrelated orgs
- No automation or scripting
- Manual process is error-prone
- No dependency tracking

## CI/CD Pipelines

### GitHub Actions Example

```yaml
# .github/workflows/deploy.yml
name: Salesforce CI/CD

on:
  push:
    branches: [main]
    paths:
      - 'force-app/**'
  pull_request:
    branches: [main]
    paths:
      - 'force-app/**'

jobs:
  validate:
    runs-on: ubuntu-latest
    if: github.event_name == 'pull_request'
    steps:
      - uses: actions/checkout@v4
      
      - name: Install Salesforce CLI
        run: npm install @salesforce/cli --global
      
      - name: Authenticate to Org
        run: |
          echo "${{ secrets.SF_JWT_KEY }}" > server.key
          sf org login jwt \
            --client-id ${{ secrets.SF_CLIENT_ID }} \
            --jwt-key-file server.key \
            --username ${{ secrets.SF_USERNAME }} \
            --instance-url https://login.salesforce.com \
            --alias target-org
      
      - name: Validate Deployment
        run: |
          sf project deploy validate \
            --source-dir force-app \
            --test-level RunLocalTests \
            --target-org target-org \
            --wait 30
      
      - name: Run Apex Tests
        run: |
          sf apex run test \
            --test-level RunLocalTests \
            --target-org target-org \
            --output-dir test-results \
            --result-format junit \
            --wait 20
      
      - name: Upload Test Results
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: apex-test-results
          path: test-results/

  deploy:
    runs-on: ubuntu-latest
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    steps:
      - uses: actions/checkout@v4
      
      - name: Install Salesforce CLI
        run: npm install @salesforce/cli --global
      
      - name: Authenticate to Org
        run: |
          echo "${{ secrets.SF_JWT_KEY }}" > server.key
          sf org login jwt \
            --client-id ${{ secrets.SF_CLIENT_ID }} \
            --jwt-key-file server.key \
            --username ${{ secrets.SF_USERNAME }} \
            --instance-url https://login.salesforce.com \
            --alias target-org
      
      - name: Deploy
        run: |
          sf project deploy start \
            --source-dir force-app \
            --test-level RunLocalTests \
            --target-org target-org \
            --wait 30
```

### Development Workflow (Git Flow)

```
main (production)
 ├── release/v1.2 (staging)
 │    ├── feature/JIRA-123-account-trigger
 │    ├── feature/JIRA-456-lwc-dashboard
 │    └── bugfix/JIRA-789-null-check
 └── hotfix/JIRA-999-critical-fix
```

1. Developer creates feature branch from `main`
2. Develop and test in scratch org or sandbox
3. Push to remote and open pull request
4. CI validates deployment and runs tests against QA sandbox
5. Code review → merge to `release` branch
6. Deploy `release` to UAT sandbox for acceptance testing
7. Merge `release` to `main` → auto-deploy to production

## Packaging

### Unlocked Packages

```bash
# Create a package
sf package create \
  --name "My Feature" \
  --path force-app/main/default \
  --package-type Unlocked \
  --no-namespace

# Create a package version
sf package version create \
  --package "My Feature" \
  --installation-key-bypass \
  --wait 15 \
  --code-coverage

# Install a package in an org
sf package install \
  --package 04t... \
  --target-org target-org \
  --wait 15

# List all versions
sf package version list --packages "My Feature"
```

### 2nd Generation Packages (2GP)

```bash
# Create managed 2GP
sf package create \
  --name "ISV App" \
  --path force-app \
  --package-type Managed \
  --namespace myns

# Create beta version
sf package version create \
  --package "ISV App" \
  --installation-key mykey123 \
  --wait 20 \
  --skip-validation

# Promote to released
sf package version promote --package 04t...
```

## Deployment Best Practices

| Practice | Description |
|---|---|
| **Version control everything** | All metadata in Git, no manual changes |
| **Validate before deploying** | Use `deploy validate` before production pushes |
| **Run appropriate tests** | `RunLocalTests` for production, specify tests for speed |
| **Use CI/CD pipelines** | Automate validation, testing, and deployment |
| **Separate metadata by concern** | Use package directories for modular code |
| **Document dependencies** | Track what depends on what across packages |
| **Plan destructive changes** | Test deletions carefully, deploy in correct order |
| **Use scratch orgs** | Fresh orgs for development and testing |
| **Review before deploy** | PR reviews catch issues before they reach production |

## Troubleshooting Deployments

| Error | Cause | Fix |
|---|---|---|
| `INSUFFICIENT_ACCESS` | Missing permissions in target org | Add user to permission sets |
| `MISSING_ORGANIZATION_FEATURE` | Feature not enabled in target | Enable feature or exclude metadata |
| `FIELD_CUSTOM_VALIDATION_EXCEPTION` | Validation rules block test data | Fix test data or deactivate during deploy |
| `Test failure: 0% coverage` | Tests don't cover deployed class | Write or fix tests |
| `DUPLICATE_VALUE` | Duplicate name/API in target | Rename or remove conflicting component |
| `CANNOT_DELETE_MANAGED` | Trying to delete managed components | Managed components can't be destructively removed |
| `UNKNOWN_EXCEPTION` | Environment issue | Retry, check Salesforce Status |

---

## Further Reading

- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/)
- [Salesforce DX Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/)
- [Metadata API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_meta.meta/api_meta/)
