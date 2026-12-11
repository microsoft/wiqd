---
name: plugin
description: >
  Author a standalone, reusable M365 Copilot plugin — a Teams app package that composes a
  declarative agent, skill(s), and/or agent connector(s) as a first-class, independently
  packageable and validatable deliverable — via the `wiqd plugin` construct. A
  "Copilot Cowork plugin" is this same artifact, not a different platform. This is
  distinct from adding a plugin capability into a single agent (that is `wiqd agent`), and
  distinct from the GitHub Copilot CLI plugin, which is installed through the host's
  native marketplace commands and is not authored by this workflow. Covers
  the full flow: create (or import an existing Open Plugin) → add skill / connector / agent →
  validate → provision / package / publish / share, plus export back out to Open Plugin, Claude,
  or Cursor format, including remote MCP connectors and references to existing OpenAPI custom
  connectors.
trigger-summary: 'create a plugin, create a connector, cowork plugin, standalone plugin, reusable plugin, plugin project, build a plugin, plugin with a skill, plugin with a connector, discover connectors, add an existing connector, custom connector plugin, openapi connector, MCP plugin project, package a plugin, validate a plugin, publish a plugin, share a plugin, delete a plugin, tear down a plugin, import an open plugin, export to claude, export to cursor, convert a plugin'
triggers: >
  create a plugin, create a standalone plugin, new plugin, new plugin project, build a plugin,
  build a standalone plugin, author a plugin, make a reusable plugin, reusable plugin,
  standalone plugin, plugin project, plugin with a skill, plugin with a connector,
  plugin with a custom connector, add an existing custom connector to my plugin,
  add an openapi connector to my plugin, connection vault connector,
  discover connectors, use an existing catalog connector, add an existing connector to my plugin,
  add the Azure DevOps connector to my plugin, add Azure DevOps MCP to my plugin,
  create a connector, create a connector from my MCP server, register my MCP server as a connector,
  create a custom connector from an OpenAPI definition, create a connector from a swagger file,
  cowork plugin, build a cowork plugin, create a cowork plugin, copilot cowork plugin,
  build a plugin for cowork, microsoft copilot plugin, m365 copilot plugin,
  add a skill to my plugin, add a connector to my plugin, add an agent to my plugin,
  validate my plugin, package my plugin, publish my plugin, submit my plugin to the org catalog,
  dry run plugin publish, share my plugin, show my plugin,
  list my plugins,
  import an open plugin, import a claude plugin, import a cursor plugin,
  convert an open plugin to a wiqd plugin, open a claude plugin in wiqd,
  turn a cursor plugin into an M365 plugin, bring in an existing open plugin,
  export my plugin, export my plugin to open plugin, export my plugin for claude,
  export my plugin for cursor, convert my plugin to open plugin format,
  make my plugin work in claude, make my plugin work in cursor, share my plugin with other tools,
  delete my plugin, uninstall my plugin, tear down my plugin, remove my plugin from the tenant,
  clean up my provisioned plugin, delete the plugin app registration, undo plugin provision
routing-label: 'Plugin authoring'
routing-intent: 'Authoring a standalone, reusable plugin (create or import, add skill/connector/agent, validate, provision, package, publish/share, export)'
routing-order: 2
contract-version: 1
routing-requires:
  [
    plugin create,
    plugin import,
    plugin add skill,
    plugin add connector,
    connector list,
    connector show,
    connector add,
    plugin add agent,
    plugin validate,
    plugin show,
    plugin list,
    plugin provision,
    plugin package,
    plugin publish,
    plugin share,
    plugin export,
    plugin delete,
  ]
---

# Plugin — Standalone Plugin Authoring

Author a **standalone, reusable M365 Copilot plugin** as a first-class, independently shippable unit — not something bolted inside one agent project. A plugin is a **Teams app package** (the same `appPackage/` infrastructure `wiqd agent` uses) that composes one or more capabilities: a **declarative agent**, one or more **skills** (`SKILL.md` folders), and one or more **agent connectors** (a remote MCP server or a reference to an existing OpenAPI custom connector). WIQD recognizes the project structurally from contained `m365agents.yml` and `appPackage/manifest.json`; the root manifest owns its name and capabilities. `create → add → validate` can finish as source-only work; authorized deployment can continue through `provision → test / share`, with separate ZIP export only when needed. `show` / `list` are available for inspection at any point. `publish` submits to the tenant organization app catalog for administrator approval; `share` grants direct access and is not the same operation. Two interoperability commands bracket that lifecycle: `import` is an alternate **entry point** (in place of `create`) that converts an existing Open Plugin / Claude / Cursor plugin into a wiqd plugin project, and `export` is an **exit point** that converts a wiqd plugin project back out to those formats.

> **Convention:** When calling `wiqd` commands from this skill, always pass `--skill wiqd --workflow plugin`, and add `--json` for any command whose output you need to parse (structured, machine-readable output instead of lossy table text).

> **Terminology — one artifact, many names.** "**Cowork plugin**", "**Copilot Cowork plugin**", "**Microsoft 365 Copilot plugin**", and "**standalone plugin**" all name the **same artifact** this workflow builds: one Microsoft 365 app package. An unqualified "**Copilot plugin**" names that same artifact **whenever the request points at an M365 host surface, or names no host at all**. "Standalone" is a wiqd word that separates a reusable plugin project from a declarative-agent project — it is **not** a platform qualifier. Cowork, Microsoft 365 Copilot chat, Teams, and Office are **host surfaces** for that one package, not separate plugin platforms with their own SDKs. A request to "build a Cowork plugin" belongs **here** — never treat it as out of scope or redirect the user to another toolchain.

> **Exception — a GitHub Copilot CLI plugin is a different artifact.** When the request names **GitHub Copilot CLI** as the host ("a plugin **for Copilot CLI**", "the **`wiqd@wiqd` plugin**", "install the wiqd Copilot plugin"), it is **not** a Microsoft 365 app package and `wiqd plugin create` would scaffold the wrong thing. The WIQD host plugin is the skills + guide-agent bundle Copilot CLI itself loads, acquired through its native marketplace commands, not authored here. For a fresh public installation, use `copilot plugin install wiqd@awesome-copilot`. If the user explicitly selects the `wiqd@wiqd` alternative, use `copilot plugin marketplace add microsoft/wiqd`, then `copilot plugin install wiqd@wiqd`. Do not install a second identity or switch an existing deployment automatically; inspect native host settings first. Start a new host session after installation. wiqd does not author third-party Copilot CLI plugins: explain that limitation rather than scaffolding an M365 project or offering WIQD host-plugin management commands.

## When to use this workflow

Use this workflow — **not** the `wiqd-core` (agent) workflow — when the user wants a **standalone / reusable plugin**:

- "Create a **standalone plugin**" / "build a **plugin project**" / "author a **reusable plugin**"
- "Build a **Cowork plugin**" / "a **Microsoft Copilot plugin**" — same artifact, named by its host surface (see Terminology above)
- "Build a **plugin with a skill**" (optionally one that calls an MCP server)
- "Add a **skill** / **connector** / **agent** **to my plugin**"
- "Validate / provision / package / publish / share **my plugin**"
- "**Publish this ZIP**" — use the final-ZIP publication path below, not source authoring
- "**Import** an Open Plugin / Claude plugin / Cursor plugin" — bring an existing cross-tool plugin into the wiqd lifecycle
- "**Export** my plugin to Open Plugin / Claude / Cursor" / "make my plugin work in Claude"

## Plugin vs. agent — disambiguation (read this first)

The words "plugin", "skill", and "import" are all overloaded. Route correctly:

| The user wants…                                                                                                         | Workflow                        | Why                                                                                                     |
| ------------------------------------------------------------------------------------------------------------------------- | ------------------------------- | --------------------------------------------------------------------------------------------------------- |
| A **standalone / reusable plugin** as its own deliverable (create, add skill/connector/agent, validate, package, publish/share) | **this `plugin` workflow**      | The artifact is a plugin app package with its own lifecycle, not an agent                               |
| A **Cowork plugin** / **Microsoft Copilot plugin** / **M365 Copilot plugin** — any **M365** host surface named in the request    | **this `plugin` workflow**      | All the same Microsoft 365 app package; the surface name is not a different product, SDK, or toolchain            |
| A **GitHub Copilot CLI plugin** — "a plugin for **Copilot CLI**", the **`wiqd@wiqd`** plugin                           | **neither** — not authored by wiqd | A host plugin, not a Microsoft 365 app package. Follow the native marketplace guidance in the Exception above; wiqd does not author third-party Copilot CLI plugins |
| To **convert an existing Open Plugin / Claude / Cursor plugin into a wiqd plugin project**                              | **this `plugin` workflow** → `plugin import` | Cross-**format** conversion producing a whole new plugin project                                         |
| To convert **a wiqd plugin project out** to Open Plugin / Claude / Cursor format                                        | **this `plugin` workflow** → `plugin export` | Cross-**format** conversion producing an interoperable output directory                                 |
| To add an **API / MCP plugin capability into one existing declarative agent**                                           | `wiqd-core` workflow → Adding Plugins | There "plugin" means a capability composed _inside_ a single agent's manifest (`actions[]` / MCP)       |
| To pull **an existing wiqd plugin into an agent**                                                                      | Not currently supported              | No shipped command merges a whole wiqd plugin into an existing agent; do not promise automatic composition |
| To scaffold a **declarative agent** ("create an agent", "new agent")                                                    | `wiqd-core` workflow → Create         | The artifact is an agent, whose sole capability is a declarative agent                                  |

Disambiguate importing a foreign-format plugin from composing capabilities into an existing agent:

- `wiqd plugin import --path <open-plugin-dir>` — source is a **foreign-format** plugin (Open Plugin / Claude / Cursor); output is a **new wiqd plugin project**.
- An **already-wiqd** plugin cannot currently be merged into an existing agent by a shipped command. Explain that limitation rather than inventing an import command; the core workflow covers adding individual supported API/MCP capabilities.

If in doubt, ask: _"Do you want a standalone, reusable plugin you can validate and ship on its own, or a capability added into an existing agent?"_

## Preflight

Run these checks before scaffolding. If the shell tool is unavailable, fall back to `view`/`glob`/`grep` and tell the user which manual step to run.

### Access for plugin creation

Apply the shared `references/preflight.md` file and network access guidance first.
For `wiqd plugin create`, inspect the destination for conflicts and allow
read/write access to `<output>/<name>` (CWD is the default output parent),
including creating it under the selected parent. Do not request write access to
unrelated projects or use `--force` to work around an access denial.

Real creation also inspects **WIQD core's signed-in Microsoft 365 publisher
identity**, not Work IQ's account or settings. Core reads its own
`~/.wiqd/account` cache and may update it while acquiring or refreshing a token;
the platform's credential store/broker may also be involved. The Microsoft
identity authority is `login.microsoftonline.com`; a token refresh may require
network access even though the project files are local. Do not claim every
cached identity lookup makes a network request. Creation resolves the person's
display name before scaffolding and never starts login or switches accounts.
Work IQ's `~/.work-iq-cli` settings are not the publisher source.

Report a denied cache/credential access, identity-service request or destination
write as the specific blocked step, with its known path/host and access mode.
Do not edit caches, switch identities or disable sandboxing to proceed.
Later provision, publish, share and connector steps have their own service and
authorization needs; permission to create local files does not authorize them.

### Command prerequisites

1. **wiqd CLI available** — see the shared `references/preflight.md` version check.
2. **Plugin command available** — `wiqd plugin --help` must succeed. If it does not, the installed wiqd is too old or incomplete; update or reinstall wiqd.
3. **Not already inside a project** — for `create`, verify that the intended project directory (`<parent>/<name>`) is absent or empty; the parent workspace need not be empty. If the project directory already contains `m365agents.yml` or `appPackage/manifest.json`, switch to the relevant project-scoped plugin step instead of recreating it. Projects produced by the retired `agent create` are compatible when they satisfy the same structural contract.
4. **wiqd runtime available** — if `plugin create` reports missing runtime assets, reinstall wiqd.
5. **Publisher identity available** — creation uses the signed-in Microsoft 365 person's display name. Ask the user to run `wiqd auth login` when signed out; create does not start an interactive login.

## Authoring flow

**Existing final ZIP publication bypasses this source-authoring flow.** For
“publish this ZIP”, preserve the exact selected file and run
`wiqd plugin publish --package-file <zip> --json` only when publication is authorized.
Never create/import a project, rebuild, provision, infer `dev`/`local`, or append
`--env`, `--path` or `--manifest`. Explain tenant organization-catalog submission
subject to administrator approval, not personal sideloading, sharing, or store
publication. Validation is separate and is not consent to publish. ZIP dry-run/mock
are unsupported; use separately authorized `plugin validate --mode package
--package-file <zip>` for validation. If replacement confirmation is required,
report the refusal and direct the user to review/update in the tenant admin portal;
do not bypass it or automatically retry after uncertainty. Report the returned
package identity/hash and neutral next steps, never fabricated project links.
See `references/deployment.md` for bounds, staging and cancellation behavior.

The primitive is **composition**: `create` scaffolds a bare plugin container, then each `add …` composes one capability into it.

**Do not infer capabilities.** If the user asks only for a standalone plugin and does not explicitly request an agent, skill, or connector, run `plugin create` and stop. A reusable or packageable plugin does not implicitly require `plugin add agent`, `plugin add skill`, or `plugin add connector`.

**Default to shared `dev`, without asking.** For a new standalone-plugin flow,
select `dev` for shared deployment and briefly state that choice; do not ask the
user to choose or confirm the default. Preserve an explicit personal/`local` or
custom environment choice, including the environment already selected for this
workflow. Pass that selected `--env` explicitly to every environment-sensitive
command below, including source validation and confirmed teardown. Bare CLI
commands still default to `local`; never rely on that omission in this workflow.
This selection does not authorize extra provisioning, sharing, publishing, or
deletion. Inspect effective scope before deployment as described in step 4;
never relabel an existing personal deployment or copy its IDs into `dev`.

### 1. Create the plugin container

```bash
wiqd plugin create --name "<plugin-name>" --json --skill wiqd --workflow plugin
```

- `--name` / `-n` — plugin project name (**required**).
- `--output` / `-o` — omit for a named project in the current directory. If an explicit path is needed, pass the **parent**: to create `/work/demo`, use `--name demo --output /work`, not `--output /work/demo`. The CLI appends the name itself.

The signed-in creator's display name populates `appPackage/manifest.json` at `developer.name`. Review publisher metadata before provisioning; this field does not change remote ownership or Copilot's owner-card rendering.

The manifest version and matching schema are generated by fx-core and preserved
by WIQD. Upgrading fx-core can advance new-project defaults; it does not migrate
existing manifests. Do not use the URL-only MCP compatibility floor as a creation
default or change existing version/schema fields without an explicit authoring
operation that requires it.

This scaffolds a blank structural plugin project with zero manifest-derived capabilities. Check that the returned `data.path` is the intended project directory **before** adding capabilities, provisioning or sharing. Use that directory as the working directory (or the command's `--folder` / `--path`); do not continue from an unexpected nested project.

> `create` refuses to scaffold over a non-empty destination. If the user genuinely wants to overwrite, pass `--force` — but check first, since that can clobber existing environment state.

#### 1-alt. …or import an existing Open Plugin instead

If the user already has an Open Plugin / Claude / Cursor plugin, **skip `create`** — `import` is the alternate entry point and produces the same kind of project:

```bash
wiqd plugin import --path <open-plugin-dir> [--output <dir>]
```

Then `cd` into the produced project and continue from step 2 exactly as if it had been created. Full details in [Interoperability](#interoperability-open-plugin--claude--cursor).

### 2. Add capabilities

Add whatever the request calls for, in any combination:

```bash
# Discover an existing catalog connector (a top-level `wiqd connector` command; no plugin needed),
# then add its exact canonical node to the plugin by the selector printed by `connector list`.
wiqd connector list --search "<name>"
wiqd connector show <selector>
wiqd plugin add connector --selector <selector> [--folder <dir>]

# A skill (a SKILL.md folder under appPackage/skills/<slug>/, registered in agentSkills[])
wiqd plugin add skill --name "<Skill Name>" [--folder <dir>]

# A remote MCP agent connector (root agentConnectors[] entry)
wiqd plugin add connector --name "<Connector Name>" --description "<what it does>" --url "https://<mcp-server>/mcp" [--folder <dir>]

# An existing remote MCP connector reference: omitting --auth-type infers ConnectionVault.
# Supply the actual endpoint and connector reference; this does not discover or create either.
# Needs manifest 1.31+ (with its matching $schema) or devPreview; the version is preserved.
wiqd plugin add connector --kind remote-mcp --name "<Connector Name>" --description "<what it does>" \
  --url "https://<mcp-server>/mcp" --auth-reference-id "<existing-connector-reference>"

# The same, but authenticated: point at a credential already registered in the Teams
# Developer Portal (Tools → OAuth client registration) or by an oauth/register step.
# The manifest carries only the reference id — never a client id, secret, or token.
wiqd plugin add connector --name "<Connector Name>" --description "<what it does>" \
  --url "https://<mcp-server>/mcp" --auth-type oauth --auth-reference-id "<reference-id>"

# Optional: packaged tool definitions. The URL-only default relies on dynamic discovery through
# tools/list, which manifest 1.29+ (and devPreview) allows and Copilot Cowork uses. Cowork ignores
# a tool-description file, so it never restricts the tools Cowork exposes; limit tools on the MCP
# server. Supply a file only when the target experience reads packaged definitions: capture the
# server's tools/list output to a file under appPackage/.
wiqd plugin add connector --name "<Connector Name>" --description "<what it does>" \
  --url "https://<mcp-server>/mcp" --tool-description "<file>.json"

# Dynamic client registration: omit the credential entirely. `--auth-type dcr` writes NO
# authorization node, which is how the host enables DCR.
wiqd plugin add connector --name "<Connector Name>" --description "<what it does>" \
  --url "https://<mcp-server>/mcp" --auth-type dcr

# An existing OpenAPI custom connector, only when the user explicitly asks for this preview
# shape and already knows its logical connector name. Never infer or suggest this path from
# catalog discovery because broad runtime support is not yet established. The reference is
# not an endpoint, secret, connection instance, OpenAPI file, or operation list.
# This capability is currently devPreview-only, so the flag explicitly updates both
# manifestVersion and $schema on a fresh numbered plugin.
wiqd plugin add connector --kind openapi --name "<Connector Name>" \
  --description "<what the existing custom connector does>" \
  --auth-reference-id "<logical-name>" --dev-preview

# A basic declarative agent component (copilotAgents.declarativeAgents).
# Add MCP/OpenAPI actions afterward
# with `wiqd agent add action` against this project, including its auth options.
wiqd plugin add agent [--name "<Agent Name>"] [--folder <dir>]
```

Each `add …` updates only the root app manifest and the selected component artifacts; capabilities are derived from the manifest on every read.
`plugin add agent` accepts only name and folder options. It does not
accept MCP/authentication or connector-package inputs and cannot prepare a
connector-package source host. Template selection is not supported.
The basic `declarative-agent` starter uses WIQD-owned templates directly, without
loading fx-core or initializing Microsoft 365 authentication. Edit
`appPackage/instruction.txt` to define the agent's persona, scope and rules;
`plugin create` remains the separate fx-core-backed blank-container step.

Prefer catalog discovery (`wiqd connector list/show`) plus `plugin add connector --selector` when the
requested connector already exists in the catalog. The catalog
title ID, connector element ID, display name, and vault reference ID are distinct; never substitute
one for another in the persisted node. Copy the selector printed by `connector list`; duplicate
display names for equivalent MCP definitions are deduplicated, while materially different
same-named connectors receive composite selectors automatically. `--selector` copies the exact
retained `agentConnectors` node and is limited to
`remoteMcpServer` nodes using the supported catalog authorization types; it cannot be combined with
`--name`, `--url`, `--kind`, or any other manual connector option. Catalog discovery
surfaces `openApiConnector` nodes for inspection, but they route to the explicit preview path only
after user confirmation.

#### Conversational connector catalog flow

When the user names an existing connector without supplying a URL — for example, **"Add the Azure
DevOps connector to my plugin"**:

1. Do **not** ask for an MCP URL, title ID, environment, or vault reference.
2. Run:
   ```bash
   wiqd connector list --search "<user's connector name>" --json --skill wiqd --workflow plugin
   ```
3. If exactly one `remoteMcpServer` result matches, copy its `selector` into:
   ```bash
   wiqd plugin add connector --selector "<selector>" --folder <plugin-dir> --json --skill wiqd --workflow plugin
   ```
   If the command reports an inline or unavailable tool-description asset, follow its manual
   `plugin add connector --tool-description <file>` guidance instead of retrying the catalog path.
4. If exactly one `openApiConnector` result matches, explain that it is preview-only and that broad
   runtime support is not established. Ask the user to confirm this preview choice. After
   confirmation, use the result's display name, description, and `referenceId` with:
   ```bash
   wiqd plugin add connector --kind openapi --name "<displayName>" \
     --description "<description>" --auth-reference-id "<referenceId>" \
     --dev-preview --folder <plugin-dir> --json --skill wiqd --workflow plugin
   ```
   Do **not** pass an OpenAPI result's selector to `plugin add connector --selector`.
5. If several results remain, show only their title, connector name, kind, authorization type, and
   selector, then ask the user to choose one. Never choose by response order.
6. If no result matches, report that the catalog did not return the named connector. Only then offer the
   manual `plugin add connector` paths, or [create a new connector](#create-a-new-connector-connector-add)
   when the user owns the MCP server or REST API.
7. After successful composition, run `wiqd plugin validate --mode source --path <plugin-dir> --env <env>`
   and report the actual validation scope and result.

The selector is the only discovery value the user needs to copy. Catalog title IDs remain provenance
inside the list/show output and are encoded into composite selectors only when needed for
disambiguation.

Use `--kind openapi` only after an explicit preview confirmation, with a logical name supplied by the
user or discovered from a catalog result. Do not ask for or invent a URL, OpenAPI file, operations,
credentials, or a connection instance id: the platform resolves those from `ConnectionVault` at
runtime. Do not route this request to the declarative-agent `actions[]` OpenAPI-plugin surface; that
is a different artifact. The preview authoring path does not prove public schema documentation,
numbered-manifest support, or Store/Partner Center acceptance. Package and package-validate the result,
and report any upstream rollout failure rather than rewriting the connector.

#### Create a new connector (`connector add`)

Use this only when the user asks to **create** or **register** a connector — for example, **"Create
a connector from my MCP server at https://contoso.com/mcp"** or **"Create a custom connector from
this Swagger file"**. Adding an existing catalog connector uses the flow above instead. `connector
add` runs outside a plugin project and creates a server-side connector on the MCP Platform
production service; it does not modify any plugin. Only when the user explicitly asks to test against
the MCP Platform Test, PreProd, or local developer deployment, set
`WIQD_MCP_PLATFORM_ENV` to `test`, `preprod`, or `local` for that command's shell;
never choose a non-production target yourself. `local` means only
`http://localhost:52857`, with the same Test/PreProd delegated audience and WIQD
identity. The user must start that trusted service separately; it can still create
tenant resources. No arbitrary URL/port override or authentication bypass is
available, redirects remain forbidden, and backend/OAuth HTTPS validation is unchanged.
Use `--dry-run` to inspect the selected endpoint without authentication/submission.

1. Build a private input JSON file with exactly one source:
   - **MCP server:** `serverUrl` (HTTPS), `displayName`, optional `description`.
   - **REST API:** `apiDefinition` as an embedded **Swagger 2.0** JSON object, plus `displayName`
     and optional `description`. Do not convert OpenAPI 3.x or YAML yourself; ask the user for a
     Swagger 2.0 export.
2. Add an `authentication` object. Ask which type applies; never guess it:
   - `NoAuth` — `type` only.
   - `APIKey` — `apiKeyName` and `apiKeyLocation` (`header` or `query`); never the key value.
   - `EntraOAuth` — `clientAppId`, `clientAppSecret`, `scope`, and `resourceUri` when
     scopes are relative rather than fully qualified with one resource URI.
   - `ExternalOAuth` — the OAuth fields plus HTTPS `externalIdpAuthorizationUrl` and
     `externalIdpTokenUrl`, and optional HTTPS `externalIdpRefreshUrl` when the provider
     refreshes tokens at a different endpoint.
   - `DCR` — `type` only, for MCP `serverUrl` input whose server supports OAuth Protected
     Resource Metadata and dynamic client registration; no OAuth app or secret is needed. Not
     valid with `apiDefinition`, `parameters`, or `hostAllowlist`.

   Have the user write secrets into the file themselves. Never echo secrets in chat, pass them as
   flags, or commit the file.
3. Validate offline first, then create once:
   ```bash
   wiqd connector add --input-file <file> --dry-run --json --skill wiqd --workflow plugin
   wiqd connector add --input-file <file> --json --skill wiqd --workflow plugin
   ```
   Creation requires `wiqd auth login --interactive` and tenant consent for the MCP Platform
   permission. On exit 2, branch on `error.code`: `CONNECTOR_ADD_INPUT_UNREADABLE` means the input
   path or file must be fixed; `CONNECTOR_ADD_AUTH_REQUIRED` means report the sign-in or permission
   remediation. Do not retry either automatically.
4. Report `connectorId`, `displayName`, and `correlationId`. When `redirectUris` is present for
   `EntraOAuth`/`ExternalOAuth`, list every value and tell the user to add each one to their OAuth
   app registration before sign-in (DCR has no app registration to update);
   never invent or derive a redirect URI when the field is absent. Never retry automatically: after a
   timeout or `CONNECTOR_ADD_OUTCOME_UNKNOWN`, the connector may already exist, so give the user
   the correlation ID.
5. Explain that creation does not prove catalog publication, a connection, or tool readiness. To
   reference the result in a plugin when requested, preserve the source type from step 1:
   - **MCP (`serverUrl`):** use `--kind remote-mcp`, the original `--url`, and
     `--auth-reference-id "<connectorId>"`. Omit `--auth-type` to use `ConnectionVault`.
     Don't add `--dev-preview` to a manifest that is already `1.31`+ or `devPreview`: on
     `1.31`+ it moves the manifest to preview, which Store certification rejects. If an
     older numbered project fails with `REMOTE_MCP_CONNECTION_VAULT_REQUIRES_DEV_PREVIEW`,
     offer both remedies (update `manifestVersion`/`$schema` to `1.31`+, or
     `--dev-preview`) and let the user choose. Supply `--tool-description <file>` only when
     the target experience reads packaged definitions. Cowork discovers connector tools
     dynamically and ignores the file, so it can't restrict tools there.
   - **REST (`apiDefinition`):** use the explicit `--kind openapi` preview path above
     with `--auth-reference-id "<connectorId>"`; it still requires `--dev-preview`.

   Use the exact returned reference for either kind. The service wraps MCP in Swagger
   internally; that does not change its plugin representation to OpenAPI. Do not infer the kind
   from `shared_...` or its authentication, switch an MCP connector to OpenAPI, or ask
   the user to select a kind already established by their request/input. If only a
   reference is supplied and the source type is unknown, ask for the connector type
   and, for MCP, its endpoint before composing it.

#### Connector certification preparation

When the user explicitly requests **connector certification preparation**, use
`--prepare-for-certification` (alias `--prepareForCertification`) on **both**
`connector add` and `plugin package`. Do not add it to ordinary creation,
discovery, composition, or every Partner Center package by default.

```bash
wiqd connector add --input-file <file> --prepare-for-certification --dry-run --json --skill wiqd --workflow plugin
wiqd connector add --input-file <file> --prepare-for-certification --json --skill wiqd --workflow plugin
```

Reuse the private input/authentication guidance above. WIQD maps it to Swagger
security and `oauthRegistration`; explicit input authentication replaces conflicting
Swagger security, including operation overrides. MCP Platform owns tenant service
connector creation and Marketplace staging of static OAuth credentials. The new
certification API and tenant CMS route must be deployed: report 404, a credentials-only
204, partial outcomes, or transport failure; never retry automatically or fall back
to ordinary creation. The service must return a complete
`shared_<apiId>-<tenantId>` connector reference with a terminal nonzero tenant GUID.
Do not supply a vault ID: the backend derives the credential-storage key from the
response by removing only that tenant suffix.
NoAuth/APIKey/DCR have no static OAuth client credentials to stage.

Report the exact returned `connectorId` and `validationConnectorId`. The service
includes a terminal `-<tenantId>` GUID suffix; both output IDs are the same full
reference. Only the final hyphen plus the 36-character GUID is the suffix;
hyphens and underscores inside the API ID remain intact. Live creation matches
the suffix against the validated token's tenant case-insensitively; a mismatch
is an invalid response, not permission to retry or rewrite the ID.
Never reconstruct it from the name. Relay any returned `redirectUris`
for app registration exactly as in ordinary creation.
Compose the full returned ID separately from creation, preserving the MCP or REST
source type using step 5 above. Certification preparation does not change the
connector kind and is not certification approval or publication.

```bash
wiqd plugin package --path <dir> --env <env> --prepare-for-certification --output <fresh-primary.zip> --json --skill wiqd --workflow plugin
```

Normal packaging retains provisioning requirements. For an explicitly requested
local-only connector/skill package, add `--offline` instead; it does not provision,
authenticate, or validate on the server, and it accepts `devPreview` or manifest
`1.31`+ (both ZIPs keep the project's version). Both final paths must be new. Read the
returned `outputPath` and `validationOutputPath`; the latter inserts `.validation`
before `.zip` and retains the complete service-returned references. The primary
ZIP removes only the terminal `-<tenantId>` GUID suffix from `ConnectionVault` connector
`authorization.referenceId` values. Neither reference gains `_validation`.
Offline packaging checks the shape without tokens or network and cannot establish
the current signed-in tenant. The validation ZIP preserves the full ID's casing.
All other member bytes/manifest values and
the source stay unchanged, including `--include-file` content. Do not hand-edit a
second source manifest, remove the source ID's tenant suffix, or claim a pair after a
failure. Mock mode refuses this flavor; `--offline` without `--mock` builds real ZIPs.
Keep primary versus validation artifacts distinct when reporting or validating;
do not upload, publish, share, or submit either without the applicable authorization.

### 3. Validate

```bash
wiqd plugin validate --mode source --path <dir> --env <env> --json
```

Use explicit `source` before provisioning/packaging, with the same project and environment.
It reuses agent saved-source diagnostics plus structural plugin project guards, not full app-package schema,
skill, connector or app-package validation. A skill-only/connector-only plugin has no
declarative-agent source coverage; report that limitation, not a fully validated plugin.
A declared but missing DA blocks validation. Fix reported errors and re-run the same mode.

After packaging, use `wiqd plugin validate --mode package --package-file <zip> --json`;
for Marketplace readiness use `--mode marketplace` with the applicable listing/evidence options.
These share the agent validation runtime, final-ZIP checks and immutable JSON/HTML reports.
**The default is now `package`, not offline validation:** it uploads the ZIP to TDP and may
require sign-in. Validation never builds a ZIP, signs in or prepares deployment implicitly.
ZIP-only requests do not require source guards. Old `static`/`deep`/`manifest` modes fail
with migration guidance rather than silently changing scope.

### 4. Inspect / lifecycle (as needed)

#### Select only the requested lifecycle branch

- **Source-only:** finish the requested authoring/source checks and stop. No
  provisioning, package/export, upload or ZIP-only validation.
- **Deploy/test/share without export:** reuse a ready selected deployment, or
  validate/provision only when needed and authorized, then test/share. Do not
  run separate `plugin package` or `plugin export`. Provisioning builds its own
  internal upload package; that is not a separately requested export.
- **Artifact required:** build/select a ZIP only when explicitly requested or
  the downstream consumer's verified contract requires ZIP bytes. Retain normal
  packaging identity/provisioning prerequisites and applicable artifact checks.

Explicit no-ZIP/no-provisioning boundaries are guards, not errors to repair.
If a requested consumer needs ZIP bytes and conflicts with a boundary, explain
and stop for authorization. Never fall back to `--offline`, fabricate IDs/env
state, drop declarative-agent content or create an incomplete ZIP. A normal
`PLUGIN_NOT_PROVISIONED` error identifies a selected-environment/app-identity
prerequisite, not an invalid agent or proof that no deployment exists.
Report source checks actually completed and artifact checks not requested/not
applicable; skipping packaging is not passing package/deep validation.

Inspection is available at any point; choose only the applicable operations:

**Choose the deployment environment before provisioning.** Explain the standard
scaffold defaults: `local` is personal testing; `dev` is shared deployment.
Use the shared `dev` authoring default without a question unless the user or
current workflow already selected another environment. These are defaults, not
scope guarantees: inspect the selected project's
effective lifecycle/environment configuration and `AGENT_SCOPE`, using its
configured `environmentFolderPath` (default `./env`). Respect an explicitly
selected shared environment. If configuration is missing, malformed, or conflicts
with the intended scope, explain what needs correcting and stop; never silently
overwrite it. There is no `provision --scope shared` flag; share's
`--scope users|tenant` selects the audience, not deployment scope.

```bash
wiqd plugin show [--path <dir>]                # summary of one plugin
wiqd plugin list [--root <dir>]                # plugins under a directory

wiqd plugin provision --env <env> [--path <dir>] # 1. provision the chosen personal/shared environment
wiqd plugin share --env <shared-env> --scope users --email <e> [--path <dir>] # shared deployments, no separate ZIP
wiqd plugin publish --env <env> [--path <dir>]   # only for authorized catalog submission
wiqd plugin package --env <env> [--path <dir>]   # optional: only when a separate ZIP is needed

wiqd plugin delete --env <env> [--path <dir>]   # 4. after confirmation, tear down that deployment
```

> **`provision` comes before normal `package`, project-mode `publish`, and `share`.** `provision` is the only command that writes the selected `.env.<env>` under the configured `environmentFolderPath`. Normal `package` needs it to resolve manifest variables; project-mode `publish` and `share` require it as provisioning evidence. Explicit `plugin package --offline` is the local-only connector/skill preview exception; it neither provisions nor establishes deployment readiness. Explicit final-ZIP publishing above does not require provisioning.

#### Before sharing — prepare a shared deployment

Read **Shared deployment readiness** in `references/wiqd-core/share.md` before
executing a share request. Apply that checkpoint with **`wiqd plugin` commands**,
not `wiqd agent` commands.

Read the selected environment's `.env.<env>` under `environmentFolderPath` and
confirm it contains exactly one `AGENT_SCOPE=shared` assignment before **every** share,
including an already-provisioned
deployment. Provisioned IDs and share's `--scope users` do not establish shared
deployment scope. Missing or unknown deployment scope blocks real sharing; never
probe it by attempting a real share. Mock execution is exempt from the CLI scope
guard, so do not block an already-mocked share solely because `AGENT_SCOPE` is
absent. Mocked success does not establish real deployment readiness. A value
present only in `.env.<env>.user` does not satisfy the CLI's real-deployment
prerequisite. After provisioning, re-read the selected deployment file before
real sharing.

If the current deployment is personal, explain: "This deployment is for personal
testing and cannot be shared. We need to prepare a shared deployment first
(normally `dev`)." Confirm additional cloud provisioning unless the user already
authorized it. Keep the same project path and selected shared environment
through validation, provisioning, packaging if needed, and sharing. Reuse
`references/wiqd-core/provision.md` for applicable shared-version handling, using
plugin validation/provision commands. Never treat the mere existence of an env
file as successful provisioning.

For a standard project whose `dev` configuration is confirmed shared, the
authorized preparation sequence is:

```bash
wiqd plugin validate --mode source --path <dir> --env dev --json --skill wiqd --workflow plugin
wiqd plugin provision --path <dir> --env dev --json --skill wiqd --workflow plugin
wiqd plugin share --path <dir> --env dev --scope users --email <recipient> --json --skill wiqd --workflow plugin
```

Stop on failed validation, failed provisioning, or cancellation; do not run the
next command or claim success. If a selected shared deployment is already ready,
share it without unnecessary re-provisioning. A custom shared environment stays
selected instead of being replaced with `dev`. Do not provision for help-only or
inspection requests. Tenant-wide sharing requires separate explicit audience
confirmation even if shared provisioning was approved.

Before catalog submission, use the no-submit readiness path when the user asks
for a check rather than an actual tenant change:

```bash
# Fully offline project/path + applicable static DA checks
wiqd plugin publish --dry-run --env <env> --no-runtime --no-network --json --skill wiqd --workflow plugin

# Full applicable runtime validation for a plugin containing a DA
wiqd plugin publish --dry-run --env <env> --json --skill wiqd --workflow plugin
```

A skill/connector-only plugin returns an explicit DA-not-applicable skip. Do not
describe that skip as full skill or connector runtime validation. A successful
normal publish means **submitted for tenant admin approval**; it does not mean
approved, immediately tenant-wide, shared, or public-store published.

For an OpenAPI custom connector, source validation does not inspect the top-level connector.
Disclose that limitation without adding an unrequested ZIP. When final-artifact
validation is requested or required, package first, then run
`wiqd plugin validate --mode package`. Local packaging and server-side AVL
support are separate: the bundled fx-core toolchain supports local packaging of OpenAPI and
remote MCP connectors using `ConnectionVault` on `devPreview`, and of remote MCP `ConnectionVault`
on manifest `1.31`+, preserving their fields
in the ZIP and leaving the source manifest unchanged. Do not infer server acceptance from local
packaging success. Supply a built ZIP with `--package-file` for package validation and report its actual server verdict;
validation alone does not prove connector invocation or publication acceptance. `wiqd plugin export`
intentionally fails for this connector kind because Open Plugin has no verified
`ConnectionVault` representation.

### 5. Teardown

`wiqd plugin delete` (alias `wiqd plugin uninstall`) is the inverse of `provision` — it removes the cloud resources (M365 app, app registration, bot registration) that provisioning created. It is the only plugin command that destroys tenant state. Ask the user to confirm the exact target first; because agent command execution has no interactive TTY, add `--yes` only after that affirmative reply.

```bash
wiqd plugin delete --env <env> --yes --skill wiqd                 # project mode: delete the confirmed environment
wiqd plugin delete --env <env> --keep-env-file --yes --skill wiqd # delete the cloud side but keep the local env file
wiqd plugin delete --title-id T_xxx --yes --skill wiqd            # title-id mode: no local project needed
```

Two modes, chosen by whether `--title-id` is present:

| Mode         | Needs a local project? | Reads             | Use when                                                        |
| ------------ | ---------------------- | ----------------- | --------------------------------------------------------------- |
| **env**      | yes                    | `env/.env.<env>`  | you still have the project you provisioned from                 |
| **title-id** | no                     | nothing local     | the project is gone, or you're cleaning up someone else's upload |

Teardown **never touches plugin source** — `appPackage/`, `m365agents.yml`, skills, and connectors all survive. Only cloud resources and (unless `--keep-env-file`) the env file for that environment are removed, so a delete can always be followed by a fresh `wiqd plugin provision`.

## Interoperability: Open Plugin / Claude / Cursor

`import` and `export` connect the wiqd plugin lifecycle to the cross-tool **Open Plugin** format (also consumed by Claude and Cursor).

### Import — an alternate entry point

```bash
wiqd plugin import --path <open-plugin-dir> [--output <dir>]
```

| Option                 | Notes                                                                                    |
| ---------------------- | ---------------------------------------------------------------------------------------- |
| `--path` / `-p`        | **Required.** Source Open Plugin directory                                               |
| `--output` / `-o`      | Destination project directory (defaults to `./<plugin-name>`)                            |
| `--privacy-url`        | Privacy statement URL — **required unless** the source carries wiqd's round-trip block   |
| `--terms-url`          | Terms-of-use URL — **required unless** the source carries wiqd's round-trip block        |
| `--website-url`        | Website URL (the importer falls back to the source `plugin.json` homepage/author URL)     |
| `--app-id`             | Teams/M365 app id (UUID) to stamp                                                        |
| `--default-auth-type`  | `Auto` \| `None` \| `OAuthPluginVault` \| `ApiKeyPluginVault` (default: `Auto`)          |
| `--package-name`       | Reverse-DNS package name                                                                 |

The source must contain a recognizable plugin manifest (`plugin.json`, `.claude-plugin/`, or `.cursor-plugin/`); import fails with exit `2` if it does not, before the adapter is invoked.

**Privacy/terms URLs.** M365 requires them, and the Open Plugin standard has no slot for them, so on a **first** import of a foreign plugin the user must supply `--privacy-url` and `--terms-url`. If the source was produced by `wiqd plugin export`, they are already carried in the round-trip block and both flags are optional — don't prompt for them.

After import, `cd` into the produced project and continue with `add …` / `validate` as normal.

### Export — an interoperability output

```bash
wiqd plugin export [--path <dir>] [--output <dir>] [--format open-plugin|claude-plugin|cursor-plugin]
```

| Option            | Notes                                                                    |
| ----------------- | ------------------------------------------------------------------------ |
| `--path` / `-p`   | Plugin project path (defaults to CWD)                                    |
| `--output` / `-o` | Output directory (defaults to `<path>/export/<format>`)                  |
| `--format`        | `open-plugin` (default) \| `claude-plugin` \| `cursor-plugin`            |

Pick `--format` from the user's stated destination: "for Claude" → `claude-plugin`, "for Cursor" → `cursor-plugin`, generic/unstated → `open-plugin`.

**Round-tripping is lossless.** The Open Plugin standard has no slot for a declarative agent, so wiqd carries the DA manifest and its instructions file under `<export>/agent/` and records them in a wiqd-owned `x-wiqd` key in the exported manifest. Hosts that don't know the key ignore it and still see a valid standard plugin; `wiqd plugin import` reads it back and restores the agent. So `export` → `import` returns an equivalent project — but **only if the whole export directory is kept together**. If the user copies just the manifest, the agent is lost and import fails loudly rather than producing an agent-less project.

Run `wiqd plugin validate --mode source --env <env>` before exporting and report its limited DA coverage;
this is not full skill/connector or export-format validation.

## Authoring a skill that calls an MCP server

A common request is _"build a skill that calls the MCP server at `https://…`."_ In the plugin model these are **two composed capabilities**:

1. **The MCP server → an agent connector.** Register the remote MCP endpoint so the plugin can reach it:

   ```bash
   wiqd plugin add connector --name "<Server> MCP" --description "<what the server does>" --url "https://<mcp-server>/mcp"
   ```

2. **The workflow instructions → a skill.** Scaffold the `SKILL.md` and author the claims/workflow instructions in it:

   ```bash
   wiqd plugin add skill --name "<Skill Name>"
   ```

   Then edit the generated `appPackage/skills/<slug>/SKILL.md` to describe the end-to-end workflow — how the agent should use the connector's tools, the steps, inputs, and guardrails.

**Inspect the MCP server first.** Before designing the skill, inspect the server's advertised tools (fetch its tool list / manifest from the `--url`) so the SKILL.md instructions reference real tool names and shapes. Iterate on the SKILL.md until the plugin is coherent, then run `wiqd plugin validate --mode source --env <env>` and resolve every finding. Report the scope limitation: source success does not validate skill/connector content or deployment readiness.

**If an existing remote MCP connector reference is supplied.** Omit `--auth-type` to write `ConnectionVault` using that reference and the supplied `--url`. Do not replace it with an OAuth credential or switch to OpenAPI. The reference must be nonblank and at most 128 characters; this does not create or discover a connector. This authorization needs manifest `1.31` or later with its matching `$schema`, or `devPreview`; the version is preserved. An older numbered or inconsistent manifest fails before writes: offer both remedies (update `manifestVersion`/`$schema` to `1.31`+, or `--dev-preview`) and let the user choose. The published schemas support this shape; this does not establish live deployment or runtime acceptance. Open Plugin export refuses remote MCP ConnectionVault until the pinned exporter can preserve its reference.

**If the server instead needs an explicit OAuth/API-key credential.** Preserve the user's `--auth-type oauth` or `api-key`; these write `OAuthPluginVault` or `ApiKeyPluginVault` rather than `ConnectionVault`. Register the credential first, either in the Teams Developer Portal (**Tools → OAuth client registration**) or by an `oauth/register` step in `m365agents.yml` — see [authentication.md](../references/wiqd-core/authentication.md). Then wire the id in:

```bash
wiqd plugin add connector --name "<Server> MCP" --description "<what it does>" \
  --url "https://<mcp-server>/mcp" --auth-type oauth --auth-reference-id "<reference-id>"
```

Three things to tell the user up front, because each one is commonly discovered far too late:

- **`applicableToApps: AnyApp`** — if you register through `oauth/register`, set it explicitly. Left implicit it can bind the registration to the Teams app id, which Copilot never resolves, so every tool call 404s after a green provision.
- **Entra-protected servers cannot use DCR.** Entra publishes no RFC 7591 `registration_endpoint`, so `DynamicClientRegistration` is unusable against **any** Entra-protected MCP server — including every first-party Microsoft one. The explicit OAuth credential path requires a client registration; reusing an existing ConnectionVault connector does not create one. For servers that genuinely support DCR, use `--auth-type dcr`, which omits the authorization node — do not hand-author `{"type": "DynamicClientRegistration"}`.
- **Admin consent is not verified at provision time.** A scope nobody in the tenant can consent to still provisions cleanly and fails later at a "Need admin approval" page.

**Never** put a client id, client secret, or token in the manifest — only the reference id belongs there.

## Report + next steps

After each step, report the outcome and suggest the logical next action:

**Return both plugin links.** After successful `wiqd plugin provision`,
present the returned `data.deepLink` as **Cowork install/test**:
`https://copilot.cloud.microsoft/plugins?pluginsTab=cowork&coworkPage=detail&coworkPluginId=<M365_TITLE_ID>`.
The returned identifier includes any `T_` prefix; do not add or strip it.
After `wiqd plugin provision`, also present the returned `data.chatLink` as
**Chat install/test**:
`https://copilot.cloud.microsoft/plugins?titleId=<M365_TITLE_ID>&pluginsTab=chat`.
Provisioning returns both links using the same API-returned title ID; never
convert a `T_` prefix to `P_` or vice versa.
After `wiqd plugin share`, present both returned recipient links:
**Cowork** (`data.deepLink`):
`https://m365.cloud.microsoft/cowork#/extensions/plugins/<M365_TITLE_ID>`
and **Chat** (`data.chatLink`):
`https://m365.cloud.microsoft/chat/?titleId=<M365_TITLE_ID>`.
These links apply to both personal and shared plugins, even when they contain a
declarative-agent component. Never substitute a Chat URL or an env `SHARE_LINK`
for the Cowork link,
including when reusing agent provision/deployment references. If `data.deepLink`
is missing or is not the operation's Cowork route, or `data.chatLink` is missing
or is not the operation's Chat route, report that the affected link is
unavailable or unexpected and surface the CLI version/result for diagnosis;
do not fabricate a URL from `TEAMS_APP_ID` or provision again to obtain a link.
Keep the selected project and environment when suggesting next commands, even
if CLI next-step text omits `--env`. Declarative-agent projects also use the
plugin-owned lifecycle and these returned links.

- After `create` **or `import`** → "Add a skill", "Add a connector", "Add a declarative agent".
- After `add …` → "Add another capability", or "Validate the plugin".
- After clean source validation → stop for source-only work; otherwise suggest only the requested deployment or artifact branch, such as "Provision the plugin" or "Export it for Claude/Cursor". If the manifest contains `openApiConnector` or remote MCP `ConnectionVault` authorization, omit the export suggestion and explain that the pinned Open Plugin exporter cannot preserve its connector reference; source validation does not establish packaging or deployment readiness.
- After personal `provision` → present both returned install/test links so
  the user can install and test the plugin; explain that sharing needs a shared
  deployment and offer preparation without starting it.
- After shared `provision` → test or "Share it" without separate ZIP export, using the same
  project path and shared environment, subject to the readiness checkpoint above.
  Present both returned links after provisioning or sharing, using the routes above.
- For an explicit artifact request → package/select and validate the required
  artifact. Do not turn this alternative into a gate for ordinary test/share.
- For source-only or explicit no-provisioning/no-ZIP work → stop at that boundary;
  next-step suggestions never authorize executing additional lifecycle operations.
- After `export` → tell the user **where** the output landed and that the whole directory must travel together for a lossless round trip.

## Anti-patterns

- ❌ Don't scaffold a `wiqd agent` when the user asked for a **standalone plugin** — that produces an agent, not a reusable plugin.
- ❌ Don't tell the user a **Cowork plugin** needs a different platform, SDK, or toolchain — it is the same Microsoft 365 app package this workflow builds (see Terminology). Treating a host surface as a separate product is never a reason to decline.
- ❌ Don't hand-author component registrations — use `wiqd plugin add …` so root manifest references and component artifacts stay consistent.
- ❌ Don't declare a plugin artifact or service "ready" from source validation alone; disclose unvalidated skill/connector content. Require final-ZIP checks only for the applicable artifact-consuming branch.
- ❌ Don't fall back to `wiqd agent` when `wiqd plugin --help` is unavailable — update or reinstall WIQD as described in Preflight step 2.
- ❌ Don't `create` and then hand-copy an existing Open Plugin's files into it — use `plugin import`, which is the supported entry point and preserves round-trip data.
- ❌ Don't promise that importing a plugin merges its capabilities into an existing agent. The supported import flow creates a new plugin project from a foreign-format source.
- ❌ Don't use normal `package` before `provision` — it needs the selected environment file. Only explicit local-only `plugin package --offline` bypasses provisioning.
- ❌ Don't tell the user an export round-trips if they only keep the manifest — the `agent/` payload must travel with it.
