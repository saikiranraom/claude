# API Overview

## Table of Contents
- [Salesforce APIs](#salesforce-apis)
- [REST API](#rest-api)
- [SOAP API](#soap-api)
- [Bulk API 2.0](#bulk-api-20)
- [Streaming API](#streaming-api)
- [Metadata API](#metadata-api)
- [Tooling API](#tooling-api)
- [Composite API](#composite-api)
- [GraphQL API](#graphql-api)
- [API Limits](#api-limits)
- [Choosing the Right API](#choosing-the-right-api)

---

## Salesforce APIs

| API | Protocol | Data Format | Best For |
|---|---|---|---|
| **REST API** | REST | JSON, XML | General CRUD, mobile apps, integrations |
| **SOAP API** | SOAP | XML | Enterprise integrations, WSDL consumers |
| **Bulk API 2.0** | REST | CSV, JSON | Large data loads (thousands to millions) |
| **Streaming API** | Bayeux/CometD | JSON | Real-time notifications, event-driven |
| **Metadata API** | SOAP/REST | XML | Deploying/retrieving metadata |
| **Tooling API** | REST/SOAP | JSON, XML | Developer tools, code compilation |
| **Composite API** | REST | JSON | Multi-step operations in one call |
| **GraphQL API** | REST | JSON | Efficient querying, reduce over-fetching |

## REST API

### Authentication (OAuth 2.0)

```bash
# Username-Password Flow (for server-to-server)
curl -X POST https://login.salesforce.com/services/oauth2/token \
  -d "grant_type=password" \
  -d "client_id=YOUR_CONSUMER_KEY" \
  -d "client_secret=YOUR_CONSUMER_SECRET" \
  -d "username=user@example.com" \
  -d "password=passwordSECURITY_TOKEN"

# Response
{
  "access_token": "00D...",
  "instance_url": "https://myorg.my.salesforce.com",
  "token_type": "Bearer"
}
```

### CRUD Operations

```bash
# Query records
GET /services/data/v60.0/query?q=SELECT+Id,Name+FROM+Account+LIMIT+10
Authorization: Bearer {access_token}

# Get a single record
GET /services/data/v60.0/sobjects/Account/001xx000003DGb2AAG
Authorization: Bearer {access_token}

# Create a record
POST /services/data/v60.0/sobjects/Account
Content-Type: application/json
{
  "Name": "New Account",
  "Industry": "Technology",
  "Phone": "555-0100"
}

# Update a record
PATCH /services/data/v60.0/sobjects/Account/001xx000003DGb2AAG
Content-Type: application/json
{
  "Phone": "555-0200"
}

# Upsert by external ID
PATCH /services/data/v60.0/sobjects/Account/External_Id__c/EXT-001
Content-Type: application/json
{
  "Name": "Upserted Account",
  "Industry": "Finance"
}

# Delete a record
DELETE /services/data/v60.0/sobjects/Account/001xx000003DGb2AAG
```

### Describe (Metadata Discovery)

```bash
# List all available objects
GET /services/data/v60.0/sobjects/

# Describe an object (fields, relationships, etc.)
GET /services/data/v60.0/sobjects/Account/describe/

# List API versions
GET /services/data/
```

## SOAP API

### Enterprise WSDL vs Partner WSDL

| Feature | Enterprise WSDL | Partner WSDL |
|---|---|---|
| Typed | Yes — org-specific | No — generic SObject |
| Custom objects/fields | Included as typed elements | Accessed dynamically |
| Deployment | Re-generate per org | One WSDL for all orgs |
| Use case | Build for single org | Build ISV/multi-org apps |

### SOAP Request Example

```xml
<!-- Login -->
<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/"
                  xmlns:urn="urn:partner.soap.sforce.com">
   <soapenv:Body>
      <urn:login>
         <urn:username>user@example.com</urn:username>
         <urn:password>passwordSECURITY_TOKEN</urn:password>
      </urn:login>
   </soapenv:Body>
</soapenv:Envelope>

<!-- Query -->
<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/"
                  xmlns:urn="urn:partner.soap.sforce.com">
   <soapenv:Header>
      <urn:SessionHeader>
         <urn:sessionId>{session_id}</urn:sessionId>
      </urn:SessionHeader>
   </soapenv:Header>
   <soapenv:Body>
      <urn:query>
         <urn:queryString>SELECT Id, Name FROM Account LIMIT 10</urn:queryString>
      </urn:query>
   </soapenv:Body>
</soapenv:Envelope>
```

## Bulk API 2.0

For loading or querying large datasets (1,000+ records).

### Ingest Flow

```bash
# Step 1: Create a job
POST /services/data/v60.0/jobs/ingest
Content-Type: application/json
{
  "object": "Account",
  "operation": "upsert",
  "externalIdFieldName": "External_Id__c",
  "contentType": "CSV",
  "lineEnding": "LF"
}
# Returns jobId

# Step 2: Upload data (CSV)
PUT /services/data/v60.0/jobs/ingest/{jobId}/batches
Content-Type: text/csv
Name,External_Id__c,Industry
"Acme Corp",EXT-001,Technology
"Global Inc",EXT-002,Finance

# Step 3: Close the job (start processing)
PATCH /services/data/v60.0/jobs/ingest/{jobId}
Content-Type: application/json
{ "state": "UploadComplete" }

# Step 4: Check status
GET /services/data/v60.0/jobs/ingest/{jobId}

# Step 5: Get results
GET /services/data/v60.0/jobs/ingest/{jobId}/successfulResults
GET /services/data/v60.0/jobs/ingest/{jobId}/failedResults
GET /services/data/v60.0/jobs/ingest/{jobId}/unprocessedrecords
```

### Bulk Query

```bash
# Create query job
POST /services/data/v60.0/jobs/query
Content-Type: application/json
{
  "operation": "query",
  "query": "SELECT Id, Name, Industry FROM Account WHERE CreatedDate = THIS_YEAR"
}

# Check status
GET /services/data/v60.0/jobs/query/{jobId}

# Get results (paginated)
GET /services/data/v60.0/jobs/query/{jobId}/results?maxRecords=50000
```

## Streaming API

### PushTopic (Legacy — use CDC or Platform Events instead)

```apex
// Create PushTopic
PushTopic pt = new PushTopic();
pt.Name = 'AccountUpdates';
pt.Query = 'SELECT Id, Name, Industry FROM Account';
pt.ApiVersion = 60.0;
pt.NotifyForOperationCreate = true;
pt.NotifyForOperationUpdate = true;
pt.NotifyForFields = 'Referenced';
insert pt;
```

### Change Data Capture (CDC)

```
Setup → Change Data Capture → Select objects
Channel: /data/AccountChangeEvent
```

### Platform Events

```
Setup → Platform Events → New
Channel: /event/My_Event__e
```

```javascript
// Subscribe via CometD (external client)
const cometd = new CometD();
cometd.configure({ url: instanceUrl + '/cometd/60.0' });
cometd.handshake(function(handshake) {
    if (handshake.successful) {
        cometd.subscribe('/event/Order_Event__e', function(message) {
            console.log('Event received:', message.data.payload);
        });
    }
});
```

## Metadata API

```bash
# Retrieve metadata (via sf CLI)
sf project retrieve start --metadata ApexClass --target-org my-org

# Deploy metadata
sf project deploy start --source-dir force-app --target-org my-org

# List metadata types
sf org list metadata-types --target-org my-org
```

## Tooling API

Used for developer tooling — compile code, run tests, query metadata:

```bash
# Execute anonymous Apex
POST /services/data/v60.0/tooling/executeAnonymous?anonymousBody=System.debug('Hello');

# Query ApexClass metadata
GET /services/data/v60.0/tooling/query?q=SELECT+Id,Name,Status+FROM+ApexClass+WHERE+Name='MyService'

# Create Apex class
POST /services/data/v60.0/tooling/sobjects/ApexClass
{
  "Body": "public class NewClass { }",
  "Name": "NewClass"
}
```

## Composite API

Execute multiple operations in a single API call with dependency management.

### Composite Request

```bash
POST /services/data/v60.0/composite
Content-Type: application/json
{
  "allOrNone": true,
  "compositeRequest": [
    {
      "method": "POST",
      "url": "/services/data/v60.0/sobjects/Account",
      "referenceId": "newAccount",
      "body": {
        "Name": "New Account"
      }
    },
    {
      "method": "POST",
      "url": "/services/data/v60.0/sobjects/Contact",
      "referenceId": "newContact",
      "body": {
        "FirstName": "John",
        "LastName": "Doe",
        "AccountId": "@{newAccount.id}"
      }
    }
  ]
}
```

### SObject Tree (Create Parent + Children)

```bash
POST /services/data/v60.0/composite/tree/Account
Content-Type: application/json
{
  "records": [
    {
      "attributes": { "type": "Account", "referenceId": "acc1" },
      "Name": "Parent Account",
      "Contacts": {
        "records": [
          {
            "attributes": { "type": "Contact", "referenceId": "con1" },
            "FirstName": "Jane",
            "LastName": "Doe"
          }
        ]
      }
    }
  ]
}
```

### SObject Collections (Batch CRUD)

```bash
# Create up to 200 records at once
POST /services/data/v60.0/composite/sobjects
Content-Type: application/json
{
  "allOrNone": false,
  "records": [
    { "attributes": { "type": "Account" }, "Name": "Account 1" },
    { "attributes": { "type": "Account" }, "Name": "Account 2" }
  ]
}
```

## GraphQL API

```bash
POST /services/data/v60.0/graphql
Content-Type: application/json
{
  "query": "query { uiapi { query { Account(first: 5) { edges { node { Id Name { value } Industry { value } } } } } } }"
}
```

## API Limits

| Edition | API Calls per 24 Hours |
|---|---|
| Developer Edition | 15,000 |
| Enterprise Edition | 100,000 (base) + per-license |
| Unlimited Edition | 100,000 (base) + per-license (5,000/user) |
| Performance Edition | 100,000 (base) + per-license |

### Monitoring API Usage

```bash
# Check remaining calls via response header
Sforce-Limit-Info: api-usage=250/100000

# Query via REST
GET /services/data/v60.0/limits
```

```apex
// Check in Apex
System.OrgLimit apiLimit = OrgLimits.getMap().get('DailyApiRequests');
System.debug('Used: ' + apiLimit.getValue() + ' / ' + apiLimit.getLimit());
```

## Choosing the Right API

| Scenario | API | Reason |
|---|---|---|
| CRUD from web/mobile app | REST API | Simple, JSON, widely supported |
| Enterprise Java/.NET integration | SOAP API | Strong typing, WSDL tooling |
| Load 500K records nightly | Bulk API 2.0 | Optimized for volume |
| React to record changes in real-time | Streaming API / CDC | Push-based, immediate |
| Deploy code and metadata | Metadata API / Tooling API | Purpose-built for metadata |
| Create parent + children in one call | Composite API | Reduces API calls |
| Efficient querying, avoid over-fetching | GraphQL API | Client specifies fields |

---

## Further Reading

- [REST API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/)
- [SOAP API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api.meta/api/)
- [Bulk API 2.0 Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_asynch.meta/api_asynch/)
- [Streaming API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_streaming.meta/api_streaming/)
- [Composite API Resources](https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/resources_composite.htm)
