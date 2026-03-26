# API Reference Summary

Quick reference for Salesforce REST API endpoints, authentication, and common operations.

---

## Base URLs

| Environment | Login URL | Instance URL (after auth) |
|---|---|---|
| **Production** | `https://login.salesforce.com` | `https://{myDomain}.my.salesforce.com` |
| **Sandbox** | `https://test.salesforce.com` | `https://{myDomain}--{sandbox}.sandbox.my.salesforce.com` |

## Authentication

### OAuth 2.0 Flows

| Flow | Use Case | Requires User Interaction |
|---|---|---|
| **Web Server** | Web apps with backend server | Yes (redirect) |
| **User-Agent** | Single-page apps | Yes (redirect) |
| **Username-Password** | Server-to-server (legacy) | No |
| **JWT Bearer** | Server-to-server (recommended) | No |
| **Client Credentials** | Server-to-server (API v60.0+) | No |
| **Device** | CLI tools, IoT | Yes (device code) |
| **Refresh Token** | Renew expired access tokens | No |

### JWT Bearer Token Flow

```bash
# Exchange JWT for access token
POST https://login.salesforce.com/services/oauth2/token
Content-Type: application/x-www-form-urlencoded

grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer
&assertion={JWT_TOKEN}
```

### Response Headers

```
Sforce-Limit-Info: api-usage=50/100000
```

## REST API Endpoints

### Discovery

| Endpoint | Description |
|---|---|
| `GET /services/data/` | List available API versions |
| `GET /services/data/v60.0/` | List available resources |
| `GET /services/data/v60.0/sobjects/` | List all objects |
| `GET /services/data/v60.0/sobjects/{Object}/describe/` | Describe an object |
| `GET /services/data/v60.0/limits` | View org limits |

### CRUD Operations

| Operation | Method | Endpoint |
|---|---|---|
| **Query** | GET | `/services/data/v60.0/query?q={SOQL}` |
| **Query More** | GET | `/services/data/v60.0/query/{nextRecordsUrl}` |
| **Search** | GET | `/services/data/v60.0/search?q={SOSL}` |
| **Get Record** | GET | `/services/data/v60.0/sobjects/{Object}/{Id}` |
| **Get by External ID** | GET | `/services/data/v60.0/sobjects/{Object}/{ExtIdField}/{Value}` |
| **Create** | POST | `/services/data/v60.0/sobjects/{Object}` |
| **Update** | PATCH | `/services/data/v60.0/sobjects/{Object}/{Id}` |
| **Upsert** | PATCH | `/services/data/v60.0/sobjects/{Object}/{ExtIdField}/{Value}` |
| **Delete** | DELETE | `/services/data/v60.0/sobjects/{Object}/{Id}` |

### Composite

| Endpoint | Max Operations | Description |
|---|---|---|
| `/services/data/v60.0/composite` | 25 subrequests | Multiple operations with dependencies |
| `/services/data/v60.0/composite/batch` | 25 subrequests | Independent parallel operations |
| `/services/data/v60.0/composite/tree/{Object}` | 200 records | Create parent + children in one call |
| `/services/data/v60.0/composite/sobjects` | 200 records | Batch CRUD (Collections) |

### Bulk API 2.0

| Endpoint | Method | Description |
|---|---|---|
| `/services/data/v60.0/jobs/ingest` | POST | Create ingest job |
| `/services/data/v60.0/jobs/ingest/{jobId}/batches` | PUT | Upload CSV/JSON data |
| `/services/data/v60.0/jobs/ingest/{jobId}` | PATCH | Close job (state: UploadComplete) |
| `/services/data/v60.0/jobs/ingest/{jobId}` | GET | Check job status |
| `/services/data/v60.0/jobs/ingest/{jobId}/successfulResults` | GET | Get successful results |
| `/services/data/v60.0/jobs/ingest/{jobId}/failedResults` | GET | Get failed results |
| `/services/data/v60.0/jobs/query` | POST | Create query job |
| `/services/data/v60.0/jobs/query/{jobId}/results` | GET | Get query results |

### Tooling API

| Endpoint | Description |
|---|---|
| `/services/data/v60.0/tooling/query?q={SOQL}` | Query metadata objects |
| `/services/data/v60.0/tooling/executeAnonymous?anonymousBody={code}` | Execute anonymous Apex |
| `/services/data/v60.0/tooling/sobjects/ApexClass` | CRUD on Apex classes |
| `/services/data/v60.0/tooling/runTestsAsynchronous` | Run Apex tests |

### Custom Apex REST

| Endpoint | Description |
|---|---|
| `/services/apexrest/{urlMapping}` | Custom `@RestResource` endpoints |

### Flows via REST

| Endpoint | Method | Description |
|---|---|---|
| `/services/data/v60.0/actions/custom/flow/{FlowApiName}` | POST | Invoke autolaunched Flow |

## Request/Response Formats

### Create Record

```bash
POST /services/data/v60.0/sobjects/Account
Content-Type: application/json
Authorization: Bearer {access_token}

{
  "Name": "Acme Corp",
  "Industry": "Technology",
  "Phone": "555-0100"
}
```

```json
// Success Response (201)
{
  "id": "001xx000003DGb2AAG",
  "success": true,
  "errors": []
}
```

### Query

```bash
GET /services/data/v60.0/query?q=SELECT+Id,Name+FROM+Account+LIMIT+5
Authorization: Bearer {access_token}
```

```json
{
  "totalSize": 5,
  "done": true,
  "records": [
    {
      "attributes": {
        "type": "Account",
        "url": "/services/data/v60.0/sobjects/Account/001xx000003DGb2AAG"
      },
      "Id": "001xx000003DGb2AAG",
      "Name": "Acme Corp"
    }
  ]
}
```

### Error Response

```json
// 400 Bad Request
[
  {
    "message": "Required fields are missing: [Name]",
    "errorCode": "REQUIRED_FIELD_MISSING",
    "fields": ["Name"]
  }
]
```

## Common HTTP Status Codes

| Code | Meaning |
|---|---|
| **200** | Success (query, update, delete) |
| **201** | Created (insert) |
| **204** | No Content (successful delete) |
| **400** | Bad Request (malformed request, validation errors) |
| **401** | Unauthorized (expired/invalid token) |
| **403** | Forbidden (insufficient permissions) |
| **404** | Not Found |
| **405** | Method Not Allowed |
| **415** | Unsupported Media Type (wrong Content-Type) |
| **500** | Internal Server Error |
| **503** | Service Unavailable (maintenance, rate limiting) |

## Common Error Codes

| Error Code | Description |
|---|---|
| `REQUIRED_FIELD_MISSING` | A required field was not provided |
| `DUPLICATE_VALUE` | Unique field constraint violated |
| `FIELD_CUSTOM_VALIDATION_EXCEPTION` | Validation rule failed |
| `INVALID_FIELD` | Field doesn't exist or not accessible |
| `ENTITY_IS_DELETED` | Record is in the recycle bin |
| `INSUFFICIENT_ACCESS_OR_READONLY` | User lacks permission |
| `MALFORMED_QUERY` | SOQL syntax error |
| `REQUEST_LIMIT_EXCEEDED` | API call limit reached |
| `INVALID_SESSION_ID` | Token expired or invalid |

---

## Further Reading

- [REST API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/)
- [SOAP API Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api.meta/api/)
- [Bulk API 2.0 Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.api_asynch.meta/api_asynch/)
- [Tooling API Reference](https://developer.salesforce.com/docs/atlas.en-us.api_tooling.meta/api_tooling/)
- [Composite Resources](https://developer.salesforce.com/docs/atlas.en-us.api_rest.meta/api_rest/resources_composite.htm)
