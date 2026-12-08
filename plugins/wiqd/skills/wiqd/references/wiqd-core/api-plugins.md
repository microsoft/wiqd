# API Plugin Architecture for M365 JSON Agents

> **Note:** This guide is for JSON-based agents. API plugins are defined using JSON manifest files that reference OpenAPI specifications.

## Overview

API plugins (also called "actions") allow your M365 Copilot agent to interact with external REST APIs. They consist of:

1. **OpenAPI Specification** - Describes the REST API endpoints, parameters, and responses
2. **API Plugin Manifest** (JSON) - Configures how M365 Copilot interacts with the API
3. **Declarative Agent Reference** - Links the plugin to your agent via the `actions` array

---

## ⛔ Post-`wiqd agent add action` Checklist — MANDATORY

After running `wiqd agent add action`, complete the following before delivering a customized, provision-ready action. For generation-only requests, leave the generated files intact and report the remaining checklist items instead of customizing or provisioning:

1. **Update `name_for_human`** in ai-plugin.json — descriptive, user-facing name (max 20 chars)
2. **Update `description_for_model`** in ai-plugin.json — detailed guidance for the AI on when and how to use each function
3. **Customize adaptive cards** in `appPackage/adaptiveCards/` for each operation — different layouts per HTTP verb (list view for GET collections, detail view for GET by ID, confirmation for DELETE, etc.)
4. **Add `confirmation` dialogs** for all destructive operations (POST, PUT, PATCH, DELETE)
5. **Verify authentication and required inputs** using [Configure and Verify API Plugin Authentication](#configure-and-verify-api-plugin-authentication).
6. **Provision when requested**, after required configuration is complete, using `wiqd plugin provision --env local` for the local environment or the environment requested by the user.

The `wiqd agent add action` command generates scaffolding, not a finished integration. Apply the customization requirements below when customization is in scope; do not claim the action is provision-ready while required configuration remains incomplete.

---

## Adding API Plugins with wiqd CLI

> **⚠️ IMPORTANT:** When adding an API, OpenAPI spec, or REST API to your agent, you **MUST** use the `wiqd agent add action` command. This is the required method for adding API plugins to M365 Copilot agents. **Do NOT manually create plugin files** - the path resolution between local packaging and M365 service validation is complex and error-prone.

> **⛔ ONE PLUGIN PER API — HARD RULE:** Always add ALL operations from the same OpenAPI spec in a **single** `wiqd agent add action` call. List every operation in the `--operations` parameter as a comma-separated list. **NEVER** run separate `wiqd agent add action` calls for different operations from the same spec — this creates multiple plugins instead of one unified plugin. One OpenAPI spec = one `wiqd agent add action` call = one plugin.

### The `wiqd agent add action` Command

**ALWAYS use this command** when asked to add an API, OpenAPI specification, or REST API to an M365 Copilot agent:

```bash
wiqd agent add action \
  --openapi-spec <path-or-url> \
  --operations "GET /path,POST /path" \
  --folder <project-directory> \
  --json
```

### Command Parameters

| Parameter        | Description                                                                          |
| ---------------- | ------------------------------------------------------------------------------------ |
| `--openapi-spec` | URL or local file path to the OpenAPI specification. wiqd auto-detects URL vs. file. |
| `--operations`   | Required comma-separated `METHOD /path` selectors to include.                         |
| `--folder`       | Agent project directory (default: `./`).                                             |
| `--json`         | Emit structured output.                                                              |

### Local File Paths

Local OpenAPI paths may be absolute or relative to `--folder`:

```bash
--openapi-spec ./openapi.json --folder /home/user/project
```

### Operation Format

The `--operations` parameter uses the format: `METHOD /path,METHOD /path,...`

**Example with Repairs API (URL):**

```bash
wiqd agent add action \
  --openapi-spec "https://repairshub.azurewebsites.net/openapi.json" \
  --operations "GET /repairs,GET /repairs/{id},POST /repairs,PATCH /repairs/{id},DELETE /repairs/{id}" \
  --folder ./repairs-agent \
  --json
```

**Example with local file:**

```bash
wiqd agent add action \
  --openapi-spec ./nhl-openapi.json \
  --operations "GET /v1/standings/now,GET /v1/score/now,GET /v1/schedule/now" \
  --folder /home/user/myproject \
  --json
```

### What the Command Creates

After running `wiqd agent add action`, the following files are created/updated:

```
appPackage/
├── declarativeAgent.json     # Updated with action reference
├── ai-plugin.json            # API plugin manifest (generated)
├── adaptiveCards/            # Response templates (auto-generated)
│   ├── getRepairs.json
│   ├── getRepairById.json
│   └── ...
└── apiSpecificationFile/
    ├── openapi.yaml          # OpenAPI spec (converted to 3.0 if needed)
    └── openapi.yaml.original # Original spec (if converted)
```

> **Note:** OpenAPI 3.1 specifications are automatically converted to OpenAPI 3.0 format for compatibility.

### Post-Generation: Enhance the Plugin

After running `wiqd agent add action`, you **MUST** enhance the generated files:

1. **Update `name_for_human`** - Make it descriptive and user-friendly
2. **Update `description_for_model`** - Add detailed guidance on when and how to use each function
3. **🎨 Update adaptive cards for each action** - Customize the auto-generated cards in `appPackage/adaptiveCards/` to present meaningful, well-structured data for each operation

**Example plugin enhancement:**

```json
{
  "name_for_human": "NHL Data API",
  "description_for_human": "Access real-time NHL standings, scores, and player statistics",
  "description_for_model": "Use this plugin to access real-time NHL data. Call getCurrentStandings for league standings. Call getTodaysScores for today's game scores or getScoresByDate for historical scores (YYYY-MM-DD format). Call getCurrentTeamStats or getCurrentRoster with a 3-letter team code (TOR, BOS, NYR, MTL, EDM, VGK, etc.). Always provide context about the data format and available parameters."
}
```

The `description_for_model` is critical - it tells the AI when to use each function and what parameters to provide.

### 🎨 Post-Generation: Enhance Adaptive Cards for Each Action

The `wiqd agent add action` command auto-generates basic adaptive cards in `appPackage/adaptiveCards/` — one per operation. These default cards are generic and only display raw data. **You MUST customize each card** to provide a valuable UX tailored to the data each action returns.

#### ⚠️ CRITICAL: Check ALL Operations Have Adaptive Cards

After running `wiqd agent add action`, **verify that an adaptive card exists for EVERY operation**. The command may not generate cards for POST, PATCH, or DELETE operations. **If any operation is missing an adaptive card, CREATE one manually** in `appPackage/adaptiveCards/`.

- **GET operations** → List or detail layout showing returned data
- **POST operations** → Confirmation/summary layout showing what was created
- **PATCH operations** → Summary layout showing what was updated
- **DELETE operations** → Confirmation layout confirming what was deleted

#### Why Customize Adaptive Cards?

- **Default cards are generic** — they list all response fields as plain text with no hierarchy or formatting
- **Users expect rich, scannable output** — titles, subtitles, key metrics, and visual hierarchy help users quickly understand results
- **Different actions need different layouts** — a list of items needs a different card than a single detail view or a confirmation response

#### How to Enhance Each Card

For **each** adaptive card file generated in `appPackage/adaptiveCards/`:

1. **Examine the API response schema** — understand what fields each operation returns
2. **Identify the most important fields** — determine what users care about most (title, status, date, assignee, etc.)
3. **Design a clear visual hierarchy** — use `weight: "Bolder"`, `size: "Medium"/"Large"`, `spacing`, and `separator` to create structure
4. **Use appropriate layouts** — `ColumnSet` for side-by-side data, `FactSet` for key-value pairs, `Container` for grouping
5. **Add conditional styling** — use `"color"` properties and `"style"` to highlight important states (e.g., urgent, overdue)
6. **Include action buttons** — add `Action.OpenUrl` for links to external resources when the data includes URLs
7. **Handle arrays with `$foreach`** — use `${$root}` for the items array and `${$data}` for individual items within the template

#### Example: Before vs After Enhancement

**❌ Auto-generated card (generic — poor UX):**

```json
{
  "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
  "type": "AdaptiveCard",
  "version": "1.5",
  "body": [
    {
      "type": "TextBlock",
      "text": "id: ${if(id, id, 'N/A')}",
      "wrap": true
    },
    {
      "type": "TextBlock",
      "text": "title: ${if(title, title, 'N/A')}",
      "wrap": true
    },
    {
      "type": "TextBlock",
      "text": "description: ${if(description, description, 'N/A')}",
      "wrap": true
    },
    {
      "type": "TextBlock",
      "text": "assignedTo: ${if(assignedTo, assignedTo, 'N/A')}",
      "wrap": true
    },
    {
      "type": "TextBlock",
      "text": "date: ${if(date, date, 'N/A')}",
      "wrap": true
    },
    {
      "type": "TextBlock",
      "text": "image: ${if(image, image, 'N/A')}",
      "wrap": true
    }
  ]
}
```

**✅ Enhanced card (rich UX — tailored to data):**

```json
{
  "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
  "type": "AdaptiveCard",
  "version": "1.5",
  "body": [
    {
      "type": "ColumnSet",
      "columns": [
        {
          "type": "Column",
          "width": "auto",
          "items": [
            {
              "type": "Image",
              "url": "${image}",
              "size": "Medium",
              "altText": "${title}"
            }
          ]
        },
        {
          "type": "Column",
          "width": "stretch",
          "items": [
            {
              "type": "TextBlock",
              "text": "${title}",
              "weight": "Bolder",
              "size": "Medium",
              "wrap": true
            },
            {
              "type": "TextBlock",
              "text": "Assigned to: ${assignedTo}",
              "spacing": "None",
              "isSubtle": true,
              "wrap": true
            }
          ]
        }
      ]
    },
    {
      "type": "TextBlock",
      "text": "${description}",
      "wrap": true,
      "spacing": "Medium"
    },
    {
      "type": "FactSet",
      "separator": true,
      "facts": [
        {
          "title": "Repair ID",
          "value": "#${id}"
        },
        {
          "title": "Date",
          "value": "${date}"
        }
      ]
    }
  ]
}
```

#### Example: List Action Card (Array Response with `$foreach`)

When an action returns an array of items, use the `$foreach` data binding pattern to render each item:

```json
{
  "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
  "type": "AdaptiveCard",
  "version": "1.5",
  "body": [
    {
      "type": "Container",
      "$data": "${$root}",
      "separator": true,
      "items": [
        {
          "type": "TextBlock",
          "text": "${title}",
          "weight": "Bolder",
          "wrap": true
        },
        {
          "type": "ColumnSet",
          "columns": [
            {
              "type": "Column",
              "width": "stretch",
              "items": [
                {
                  "type": "TextBlock",
                  "text": "Assigned to: ${assignedTo}",
                  "isSubtle": true,
                  "spacing": "None",
                  "wrap": true
                }
              ]
            },
            {
              "type": "Column",
              "width": "auto",
              "items": [
                {
                  "type": "TextBlock",
                  "text": "${date}",
                  "isSubtle": true,
                  "spacing": "None",
                  "horizontalAlignment": "Right"
                }
              ]
            }
          ]
        }
      ]
    }
  ]
}
```

#### Card Design Guidelines Per Action Type

| Action Type                                 | Recommended Layout                             | Key Elements                                                        |
| ------------------------------------------- | ---------------------------------------------- | ------------------------------------------------------------------- |
| **List / Search** (GET returning array)     | Repeating `Container` with `$data: "${$root}"` | Title, subtitle, key status field per item, separator between items |
| **Get by ID** (GET returning single object) | `ColumnSet` + `FactSet`                        | Image/icon, title, description, key-value pairs for metadata        |
| **Create** (POST)                           | Confirmation summary                           | Show created item's key fields, success indicator                   |
| **Update** (PATCH/PUT)                      | Before/after or summary                        | Show updated fields, confirmation status                            |
| **Delete** (DELETE)                         | Simple confirmation                            | Item identifier, success message                                    |

---

## When to Use API Plugins

Use API plugins (actions) when the agent needs to:

- **Call external APIs** not available through M365 capabilities
- **Perform CRUD operations** (Create, Read, Update, Delete)
- **Access real-time transactional data** from external systems
- **Modify state** in external systems (create tickets, update records)
- **Integrate with line-of-business systems** (CRM, ticketing, databases)

**Don't use API plugins when:**

- M365 capabilities already provide the data (use capabilities like `OneDriveAndSharePoint`, `Email`, etc.)
- Read-only access to documents is sufficient
- No external API interaction needed

## API Plugin vs Capabilities Decision Tree

```
Need external API?
  Yes → Create API Plugin Action
  No → Use built-in Capability
    ↓
Need real-time transactional data?
  Yes → API Plugin
  No → Capability (SharePoint, Connectors)
    ↓
Need CRUD operations?
  Yes → API Plugin
  No → Capability
    ↓
Need to modify state?
  Yes → API Plugin
  No → Capability
```

---

## API Plugin Manifest Structure

The API plugin manifest is a JSON file that configures how M365 Copilot interacts with your API.

### Basic Structure

```json
{
  "schema_version": "v<x.y>",
  "name_for_human": "Plugin Name",
  "namespace": "pluginNamespace",
  "description_for_human": "What this plugin does for users",
  "description_for_model": "Detailed instructions for the AI model on when and how to use this plugin",
  "functions": [],
  "runtimes": []
}
```

### Complete Example: Repairs API Plugin

```json
{
  "schema_version": "v<x.y>",
  "name_for_human": "Repairs API",
  "namespace": "repairs",
  "description_for_human": "Manage repair tickets and track issues",
  "description_for_model": "Use this plugin to search, create, update, and delete repair tickets. Call getRepairs to list all repairs or filter by assignee. Call getRepairById to get details about a specific repair. Call createRepair to create new tickets. Call updateRepair to modify existing repairs. Call deleteRepair to remove completed repairs.",
  "logo_url": "https://repairshub.azurewebsites.net/logo.png",
  "contact_email": "support@contoso.com",
  "legal_info_url": "https://contoso.com/terms",
  "privacy_policy_url": "https://contoso.com/privacy",
  "functions": [
    {
      "name": "getRepairs",
      "description": "Get all repairs, optionally filtered by assignee",
      "capabilities": {
        "response_semantics": {
          "data_path": "$",
          "properties": {
            "title": "$.title",
            "subtitle": "$.assignedTo"
          }
        }
      }
    },
    {
      "name": "getRepairById",
      "description": "Get a specific repair by its ID"
    },
    {
      "name": "createRepair",
      "description": "Create a new repair ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Create Repair?",
          "body": "Are you sure you want to create this repair ticket?"
        }
      }
    },
    {
      "name": "updateRepair",
      "description": "Update an existing repair ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Update Repair?",
          "body": "Are you sure you want to update this repair?"
        }
      }
    },
    {
      "name": "deleteRepair",
      "description": "Delete a repair ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Delete Repair?",
          "body": "Are you sure you want to permanently delete this repair?"
        }
      }
    }
  ],
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "None"
      },
      "spec": {
        "url": "apiSpecificationFile/openapi.json"
      },
      "run_for_functions": [
        "getRepairs",
        "getRepairById",
        "createRepair",
        "updateRepair",
        "deleteRepair"
      ]
    }
  ]
}
```

---

## OpenAPI Specification

The OpenAPI specification describes your REST API endpoints. Here's an example based on the Repairs API:

### Example: Repairs API OpenAPI Spec

```json
{
  "openapi": "3.1.0",
  "info": {
    "title": "Repairs API",
    "description": "A simple service to manage repairs for various items",
    "version": "1.0.0"
  },
  "servers": [
    {
      "url": "https://repairshub.azurewebsites.net/"
    }
  ],
  "paths": {
    "/repairs": {
      "get": {
        "operationId": "getRepairs",
        "summary": "Get all repairs",
        "parameters": [
          {
            "name": "assignedTo",
            "in": "query",
            "required": false,
            "schema": {
              "type": "string"
            },
            "description": "Filter repairs by assignee name"
          }
        ],
        "responses": {
          "200": {
            "description": "List of repairs",
            "content": {
              "application/json": {
                "schema": {
                  "type": "array",
                  "items": {
                    "$ref": "#/components/schemas/Repair"
                  }
                }
              }
            }
          }
        }
      },
      "post": {
        "operationId": "createRepair",
        "summary": "Create a new repair",
        "requestBody": {
          "required": true,
          "content": {
            "application/json": {
              "schema": {
                "$ref": "#/components/schemas/CreateRepairRequest"
              }
            }
          }
        },
        "responses": {
          "201": {
            "description": "Repair created",
            "content": {
              "application/json": {
                "schema": {
                  "$ref": "#/components/schemas/Repair"
                }
              }
            }
          }
        }
      }
    },
    "/repairs/{id}": {
      "get": {
        "operationId": "getRepairById",
        "summary": "Get a repair by ID",
        "parameters": [
          {
            "name": "id",
            "in": "path",
            "required": true,
            "schema": {
              "type": "string"
            }
          }
        ],
        "responses": {
          "200": {
            "description": "Repair found",
            "content": {
              "application/json": {
                "schema": {
                  "$ref": "#/components/schemas/Repair"
                }
              }
            }
          },
          "404": {
            "description": "Repair not found"
          }
        }
      },
      "patch": {
        "operationId": "updateRepair",
        "summary": "Update a repair by ID",
        "parameters": [
          {
            "name": "id",
            "in": "path",
            "required": true,
            "schema": {
              "type": "string"
            }
          }
        ],
        "requestBody": {
          "required": true,
          "content": {
            "application/json": {
              "schema": {
                "$ref": "#/components/schemas/UpdateRepairRequest"
              }
            }
          }
        },
        "responses": {
          "200": {
            "description": "Repair updated",
            "content": {
              "application/json": {
                "schema": {
                  "$ref": "#/components/schemas/Repair"
                }
              }
            }
          }
        }
      },
      "delete": {
        "operationId": "deleteRepair",
        "summary": "Delete a repair by ID",
        "parameters": [
          {
            "name": "id",
            "in": "path",
            "required": true,
            "schema": {
              "type": "string"
            }
          }
        ],
        "responses": {
          "200": {
            "description": "Repair deleted"
          }
        }
      }
    }
  },
  "components": {
    "schemas": {
      "Repair": {
        "type": "object",
        "properties": {
          "id": { "type": "number" },
          "title": { "type": "string" },
          "description": { "type": "string" },
          "assignedTo": { "type": "string" },
          "date": { "type": "string" },
          "image": { "type": "string" }
        },
        "required": ["id", "title", "description", "assignedTo", "date", "image"]
      },
      "CreateRepairRequest": {
        "type": "object",
        "properties": {
          "title": { "type": "string" },
          "description": { "type": "string" },
          "assignedTo": { "type": "string" },
          "date": { "type": "string" },
          "image": { "type": "string" }
        },
        "required": ["title", "description", "assignedTo", "date", "image"]
      },
      "UpdateRepairRequest": {
        "type": "object",
        "properties": {
          "title": { "type": "string" },
          "description": { "type": "string" },
          "assignedTo": { "type": "string" },
          "date": { "type": "string" },
          "image": { "type": "string" }
        }
      }
    }
  }
}
```

---

## Linking API Plugin to Declarative Agent

Reference the API plugin in your `declarativeAgent.json`:

```json
{
  "version": "v<x.y>",
  "name": "Repairs Agent",
  "description": "An agent to manage repair tickets",
  "instructions": "You help users manage repair tickets. Use the repairs API to search, create, update, and delete repairs.",
  "actions": [
    {
      "id": "repairsPlugin",
      "file": "plugins/repairs-plugin.json"
    }
  ],
  "conversation_starters": [
    {
      "title": "My Repairs",
      "text": "What repairs are assigned to me?"
    },
    {
      "title": "Create Repair",
      "text": "I need to create a new repair ticket"
    }
  ]
}
```

---

## Authentication for API Plugins

### No Authentication

For public APIs or development:

```json
{
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "None"
      },
      "spec": {
        "url": "apiSpecificationFile/openapi.json"
      }
    }
  ]
}
```

### OAuth Authentication

For OAuth2-protected APIs:

```json
{
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "OAuthPluginVault",
        "reference_id": "your-oauth-reference-id"
      },
      "spec": {
        "url": "apiSpecificationFile/openapi.json"
      }
    }
  ]
}
```

### API Key Authentication

For API key-protected APIs:

```json
{
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "ApiKeyPluginVault",
        "reference_id": "your-apikey-reference-id"
      },
      "spec": {
        "url": "apiSpecificationFile/openapi.json"
      }
    }
  ]
}
```

> **Note:** The `reference_id` is obtained when configuring authentication in the Microsoft 365 admin center or through the wiqd CLI during provisioning.

The OpenAPI document's `securitySchemes` entry decides how Microsoft 365 Copilot sends the key. [Microsoft Learn](https://learn.microsoft.com/en-us/plugins/plugin-authentication-api-key) documents three transports:

| API expects the key as        | OpenAPI security scheme                                   | `wiqd agent add auth`                                            |
| ----------------------------- | --------------------------------------------------------- | ---------------------------------------------------------------- |
| `Authorization: Bearer <key>` | `type: http`, `scheme: bearer`                            | `--auth-type bearer-token`                                       |
| A custom header               | `type: apiKey`, `in: header`, `name: X-API-KEY` (example) | `--auth-type api-key --api-key-in header --api-key-name <name>`  |
| A query parameter             | `type: apiKey`, `in: query`, `name: api_key` (example)    | `--auth-type api-key --api-key-in query --api-key-name <name>`   |

> **⚠️ Do not name an `apiKey` header `Authorization`.** The `Authorization` header is documented only for the bearer-token transport. A `type: apiKey`, `in: header`, `name: Authorization` scheme passes validation and provisioning, but the call fails before it is dispatched (debug info shows `requestStatus: 0` and `responseStatus: 0` with no HTTP details). `wiqd agent add auth` rejects this combination with `API_KEY_AUTHORIZATION_HEADER_UNSUPPORTED`; hand-edited OpenAPI documents are not checked, so fix the scheme directly. Use `type: http`, `scheme: bearer` when the API accepts `Authorization: Bearer <key>`, or a custom header name the API accepts. No documented transport sends another `Authorization` scheme, such as `Token <key>`.

---

## API Plugin Best Practices

### 1. Operation Naming in OpenAPI

Use clear `operationId` values that describe the action:

```json
{
  "get": {
    "operationId": "searchTickets",
    "summary": "Search for tickets by keyword or status"
  },
  "post": {
    "operationId": "createTicket",
    "summary": "Create a new ticket"
  }
}
```

✅ Good: `searchTickets`, `createTicket`, `updateTicketStatus`
❌ Bad: `tickets`, `doSomething`, `api1`

### 2. Descriptive Function Entries

Provide detailed descriptions in the plugin manifest:

```json
{
  "functions": [
    {
      "name": "searchTickets",
      "description": "Search for support tickets. Use this when the user asks about finding tickets, checking ticket status, or looking up issues. Supports filtering by status (open, closed, pending) and assignee."
    }
  ]
}
```

### 3. Add Confirmations for Destructive Operations

Always add confirmation dialogs for create, update, and delete operations:

```json
{
  "functions": [
    {
      "name": "deleteTicket",
      "description": "Permanently delete a ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Delete Ticket?",
          "body": "This action cannot be undone. Are you sure you want to delete this ticket?"
        }
      }
    }
  ]
}
```

### 4. Use Response Semantics for Rich Display

Configure how results are displayed to users:

```json
{
  "functions": [
    {
      "name": "getRepairs",
      "description": "Get all repairs",
      "capabilities": {
        "response_semantics": {
          "data_path": "$",
          "properties": {
            "title": "$.title",
            "subtitle": "$.assignedTo",
            "url": "$.url"
          },
          "static_template": {
            "$schema": "http://adaptivecards.io/schemas/adaptive-card.json",
            "type": "AdaptiveCard",
            "version": "1.5",
            "body": [
              {
                "type": "TextBlock",
                "text": "${title}",
                "weight": "Bolder",
                "size": "Medium"
              },
              {
                "type": "TextBlock",
                "text": "Assigned to: ${assignedTo}",
                "spacing": "None"
              },
              {
                "type": "TextBlock",
                "text": "${description}",
                "wrap": true
              }
            ]
          }
        }
      }
    }
  ]
}
```

---

## Common API Plugin Patterns

### Pattern: CRM Integration

**Plugin Manifest:**

```json
{
  "schema_version": "v<x.y>",
  "name_for_human": "CRM API",
  "namespace": "crm",
  "description_for_human": "Manage customer accounts and opportunities",
  "description_for_model": "Use this plugin to search for customer accounts, view account details, list opportunities, and update opportunity status in the CRM system.",
  "functions": [
    {
      "name": "searchAccounts",
      "description": "Search for customer accounts by name or industry"
    },
    {
      "name": "getAccount",
      "description": "Get detailed information about a specific account"
    },
    {
      "name": "listOpportunities",
      "description": "List sales opportunities, optionally filtered by account or stage"
    },
    {
      "name": "updateOpportunityStage",
      "description": "Update the stage of a sales opportunity",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Update Opportunity?",
          "body": "Update the opportunity stage?"
        }
      }
    }
  ],
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "OAuthPluginVault",
        "reference_id": "crm-oauth-ref"
      },
      "spec": {
        "url": "apiSpecificationFile/crm-openapi.json"
      }
    }
  ]
}
```

### Pattern: Ticketing System

**Plugin Manifest:**

```json
{
  "schema_version": "v<x.y>",
  "name_for_human": "Ticket System",
  "namespace": "tickets",
  "description_for_human": "Manage support tickets and track issues",
  "description_for_model": "Use this plugin to search support tickets, create new tickets, add comments, and update ticket status. Always confirm with the user before creating or modifying tickets.",
  "functions": [
    {
      "name": "searchTickets",
      "description": "Search for tickets by keyword, status, or assignee",
      "capabilities": {
        "response_semantics": {
          "data_path": "$.tickets",
          "properties": {
            "title": "$.title",
            "subtitle": "$.status"
          }
        }
      }
    },
    {
      "name": "getTicket",
      "description": "Get detailed information about a specific ticket including comments and history"
    },
    {
      "name": "createTicket",
      "description": "Create a new support ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Create Ticket?",
          "body": "Create a new support ticket?"
        }
      }
    },
    {
      "name": "addComment",
      "description": "Add a comment to an existing ticket",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Add Comment?",
          "body": "Add this comment to the ticket?"
        }
      }
    },
    {
      "name": "updateTicketStatus",
      "description": "Update the status of a ticket (open, in-progress, resolved, closed)",
      "capabilities": {
        "confirmation": {
          "type": "AdaptiveCard",
          "title": "Update Status?",
          "body": "Update the ticket status?"
        }
      }
    }
  ],
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "ApiKeyPluginVault",
        "reference_id": "tickets-apikey-ref"
      },
      "spec": {
        "url": "apiSpecificationFile/tickets-openapi.yaml"
      }
    }
  ]
}
```

### Pattern: Analytics/Reporting

**Plugin Manifest:**

```json
{
  "schema_version": "v<x.y>",
  "name_for_human": "Analytics API",
  "namespace": "analytics",
  "description_for_human": "Query business metrics and generate reports",
  "description_for_model": "Use this plugin to retrieve business metrics, run analytics queries, and generate reports. This is a read-only API for data analysis.",
  "functions": [
    {
      "name": "getMetrics",
      "description": "Get key business metrics for a specified date range"
    },
    {
      "name": "runQuery",
      "description": "Execute a custom analytics query with filters and dimensions"
    },
    {
      "name": "getReport",
      "description": "Get a pre-built report by name or ID"
    }
  ],
  "runtimes": [
    {
      "type": "OpenApi",
      "auth": {
        "type": "OAuthPluginVault",
        "reference_id": "analytics-oauth-ref"
      },
      "spec": {
        "url": "apiSpecificationFile/analytics-openapi.json"
      }
    }
  ]
}
```

---

## Testing API Plugins

### 1. Validate OpenAPI Specification

Before adding to your agent, validate your OpenAPI spec:

```bash
# Using online validator
# Visit https://editor.swagger.io and paste your spec

# Or use a local tool
npx @apidevtools/swagger-cli validate openapi.json
```

### 2. Test API Endpoints Directly

Use tools like Bruno, Postman, or REST Client extension to test your API:

```http
### Get all repairs
GET https://repairshub.azurewebsites.net/repairs

### Get repair by ID
GET https://repairshub.azurewebsites.net/repairs/1

### Create a new repair
POST https://repairshub.azurewebsites.net/repairs
Content-Type: application/json

{
  "title": "Fix broken laptop",
  "description": "Screen is cracked",
  "assignedTo": "John Doe",
  "date": "2026-01-20",
  "image": "https://example.com/image.jpg"
}
```

### 3. Provision and Test in M365 Copilot

```bash
# Provision the agent
wiqd plugin provision --env local

# Use the returned test URL to test in M365 Copilot
```

Test with various prompts:

- "Show me all repairs"
- "Find repairs assigned to John"
- "Create a new repair for a broken laptop"
- "Update repair #1 to assign it to Jane"

---

## Security Considerations

### 1. Credential Management

- **Never hardcode credentials** in JSON files
- Use `reference_id` for OAuth and API key authentication
- Store secrets in environment variables or secure vaults
- Rotate credentials regularly

### 2. Input Validation

- Validate all inputs in your API backend
- Prevent injection attacks
- Limit string lengths and ranges
- Use strong typing in OpenAPI schemas

### 3. Confirmation Dialogs

- Always add confirmations for state-changing operations
- Be clear about what action will be taken
- Allow users to cancel destructive operations

### 4. Rate Limiting

- Implement rate limiting in your API backend
- Handle 429 (Too Many Requests) responses gracefully
- Consider caching for frequently-accessed data

### 5. Data Privacy

- Only request necessary data from your API
- Follow data residency requirements
- Log API calls for audit purposes
- Handle PII appropriately

---

## Common Issues and Solutions

| Issue                                            | Cause                                                      | Solution                                                                 |
| ------------------------------------------------ | ---------------------------------------------------------- | ------------------------------------------------------------------------ |
| "Function not found"                             | `operationId` in OpenAPI doesn't match `name` in functions | Ensure function names match OpenAPI operationIds                         |
| Authentication fails                             | Invalid or expired `reference_id`                          | Re-register authentication in admin center                               |
| CORS errors                                      | API doesn't allow agent origin                             | Configure API CORS to allow M365 origins                                 |
| Timeout errors                                   | API response too slow                                      | Optimize API, add caching, increase timeout                              |
| Schema mismatch                                  | Plugin expects different response format                   | Update OpenAPI spec to match actual API response                         |
| "No operations selected"                         | Empty `--operations` parameter                             | Specify operations in correct format: `METHOD /path`                     |
| "File not found" during `wiqd agent add action`  | Local path is not relative to `--folder`                   | Use an absolute path or a path relative to `--folder`                    |
| "File not found in zip archive" during provision | Manual plugin creation with incorrect spec path            | **Use `wiqd agent add action` command** - do not manually create plugins |
| OpenAPI spec path resolution fails               | Path conflicts between zipAppPackage and M365 service      | The wiqd CLI handles this correctly - always use `wiqd agent add action` |

### Why Manual Plugin Creation Fails

If you try to manually create API plugin files, you'll encounter path resolution conflicts:

1. **zipAppPackage** resolves spec paths relative to the plugin file location
2. **M365 extendToM365** resolves spec paths relative to the zip archive root

These different resolution strategies make manual path configuration nearly impossible. The `wiqd agent add action` command handles this complexity automatically by:

- Placing the OpenAPI spec in `apiSpecificationFile/`
- Using the correct relative path `apiSpecificationFile/openapi.yaml` in the plugin
- Ensuring the zip archive structure matches the path expectations

---

## Configure and Verify API Plugin Authentication

When adding an API action or configuring authentication for an existing action:

1. **Use the authentication declared in the OpenAPI spec.** If the user
  requests authentication or supplies credentials but the selected operations
  have no applicable security scheme, explain that `wiqd agent add action`
  cannot configure authentication from credentials alone and clarify the
  intended setup. Do not add or change authentication without an explicit
  request. Otherwise, the absence of security requirements alone does not
  require provider research or a clarification question.

2. **Use the CLI to generate authentication configuration.** Use
  `wiqd agent add action` to add the API, then inspect the generated
  authentication configuration. Do not call `wiqd agent add auth` as a
  follow-up to adding an action or to fill missing credentials. Use
  `wiqd agent add auth` only when the user explicitly asks to configure
  authentication for an existing API specification with no authentication
  configured. Otherwise, report missing authentication configuration without
  invoking that command. Check the active command's `--help` for supported
  options; do not assume another backend's flags are available.

3. **Check credentials deferred for manual entry before provisioning.** During
  `wiqd agent add action`, the user may choose to enter credentials manually
  in the generated environment files instead of supplying them to the command.
  Inspect the inputs of the generated `oauth/register` or `apiKey/register`
  action and check whether the client ID, client secret, API key, or other
  user-supplied values required by that authentication mode are still missing
  for the requested environment. Tell the user the exact missing variable
  names and generated file locations to complete securely before provisioning
  can succeed. Do not treat registration IDs or other values produced by
  earlier lifecycle steps as credentials the user must fill in. Never request
  secrets in chat, print their values, or commit them.

4. **Respect the requested stopping point.** For generation-only requests,
  leave the project intact and report any remaining authentication setup.
  If provisioning was requested and required manual inputs are missing,
  report the blocker and wait for the user to set them securely before running
  provisioning. Successful generation or provisioning
  does not prove that OAuth sign-in or authenticated API calls work.

Consult [authentication.md](./authentication.md) only for provider-specific
OAuth details needed for the requested setup. This section's explicit-request,
secret-handling, and CLI-generation rules take precedence over conflicting
instructions in that guide. Do not invent scopes or replace CLI-generated
registration steps with its examples. Dynamic Client Registration is optional:
use it only when supported by the provider and chosen flow, and authorized by
the user; existing or manually registered clients do not require it.

---

## Related Documentation

- [Authentication Guide](authentication.md)
- [Plugin Manifest Schema](schema.md) — see "Discovering the current published version" for how to find the current Learn page and versioned JSON Schema
- [OpenAPI Specification](https://www.openapis.org/what-is-openapi)
- [Repairs API Example](https://repairshub.azurewebsites.net/openapi.json)
- [JSON Schema Reference](schema.md)
