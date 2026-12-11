---
title: Plugin authoring reference
description: Reference material for authoring M365 Copilot plugins with wiqd — package anatomy, SKILL.md frontmatter rules, companion-file limits, connector requirements, auth types, and the validation codes that gate publishing.
---

# Plugin authoring reference

This page is a **reference**, not a how-to — for the step-by-step walkthrough, see
[Build a Plugin](/getting-started/build-a-plugin/). It documents the constraints of the M365 app-package format
itself, and maps each one to where `wiqd plugin` surfaces it.

## Package anatomy

The table below lists the files under the project's `appPackage/` directory — the same layout
`wiqd plugin create` scaffolds, with `wiqd plugin add agent` for an optional
declarative-agent component. Alongside it, at the project root, sit the lifecycle
file `m365agents.yml` and the per-environment `env/.env.<env>` files that
`provision` writes. WIQD derives project identity and capabilities from these
structural files and the root app manifest.

| Path (under `appPackage/`)   | Purpose                                                                 |
| ----------------------------- | ------------------------------------------------------------------------ |
| `manifest.json`               | The top-level Teams app manifest — declares the app and its components |
| `color.png`                   | Full-color app icon, 192×192                                            |
| `outline.png`                 | Transparent outline icon, 32×32                                        |
| `declarativeAgent.json`       | The declarative-agent component (if the plugin composes an agent)      |
| `instruction.txt`             | The declarative agent's instructions, referenced by `declarativeAgent.json` |
| `skills/<slug>/SKILL.md`      | A skill component — one folder per skill                               |
| `ai-plugin.json`              | An API-plugin manifest, at the package root — present only when a composed agent brings API-plugin `actions[]` |
| `apiSpecificationFile/`       | The OpenAPI spec(s) backing those API-plugin actions                   |

**A key divergence from hand-authoring:** `wiqd plugin create` uses the numbered, GA Teams
`manifestVersion` and `$schema` from the bundled toolchain (currently 1.31) rather than
hand-editing `1.28` or `devPreview`. That version choice has a real behavioral consequence for
connectors: from **1.29**, `agentConnectors[]` entries can be **URL-only** and `mcpToolDescription`
becomes optional; at **1.28**, `mcpToolDescription` is required, and if its referenced file isn't
included in the upload ZIP the upload fails with an HTTP 400. A URL-only connector relies on dynamic
tool discovery, which also depends on the experience you target — see
[Remote MCP servers](#remote-mcp-servers).

The numbered default remains. `wiqd plugin add connector --dev-preview` is the explicit exception:
it updates both `manifestVersion` and `$schema` to the canonical devPreview values. It is required
for an existing OpenAPI custom connector, because the published 1.31 schema does not define
`openApiConnector`. Remote MCP `ConnectionVault` is part of the 1.31 schema, so it needs
`--dev-preview` only on an older numbered project. Explicit OAuth/API-key and anonymous remote MCP
behavior is unchanged.

## SKILL.md frontmatter rules

Every skill's `SKILL.md` starts with YAML frontmatter. Two fields are load-bearing:

| Field         | Constraint                                                                                 |
| ------------- | ------------------------------------------------------------------------------------------- |
| `name`        | 1–64 characters, kebab-case, **must match its containing folder name exactly**              |
| `description` | 1–1024 characters, should contain the trigger phrases that should surface the skill        |

The single most common authoring mistake is a `name` that doesn't match its folder — the two are
required to agree, and a mismatch is easy to introduce by renaming one without the other.

**Kebab-case, precisely:** lowercase alphanumeric characters and hyphens only. No underscores, no
uppercase letters, no leading/trailing hyphens, and no consecutive hyphens.

| `name`             | Valid? | Why                                    |
| ------------------ | ------ | --------------------------------------- |
| `triage-issues`     | ✅     | lowercase, hyphen-separated             |
| `triage-issues-v2`  | ✅     | digits are fine after a hyphen          |
| `Triage_Issues`     | ❌     | uppercase letters and an underscore     |
| `-triage-issues`    | ❌     | leading hyphen                          |
| `triage--issues`    | ❌     | consecutive hyphens                     |
| `triage-issues-`    | ❌     | trailing hyphen                         |

## Three-layer context-loading model

A skill's content loads progressively, not all at once — this keeps a busy plugin's context
footprint small until a specific skill is actually needed:

1. **Frontmatter** — loaded for every skill at startup, always. This is why `description` must
   carry the trigger phrases: it's the only part of an unused skill an agent has already seen.
2. **`SKILL.md` body** — loaded only once a trigger phrase matches and the skill activates.
3. **`references/`** — loaded on demand, only when the active skill's instructions point at a
   specific reference file.

A fourth category, **`scripts/`**, is never loaded into context at all — scripts are executed, and
only their output (not their source) becomes part of the conversation.

## Companion-file limits

Agent Skills requires `SKILL.md`. `references/`, `scripts/`, and `assets/` are organizational
conventions, not an exhaustive folder allowlist. Custom descendant directories such as
`playbooks/` or `workflows/`, and companion files directly under the skill folder, are
format-valid. Host-specific restrictions still apply to their content.

### Cowork plugin limits (`manifest.json#agentSkills[]`)

For a skill registered in the root Teams manifest's `agentSkills[]`, Microsoft 365 Copilot Cowork
allows at most **20 companion files** per skill, **5 MB** per companion file, and **10 MB** total
across all companions. `SKILL.md` is mandatory and does not count as one of the 20 companion
files. Every other descendant file counts regardless of its directory name.

[`wiqd plugin package --offline`](/cli/plugin-package/#offline-cowork-skill-limits) warns, without
failing, when a root-registered skill exceeds these limits; it reads MB as 1,000,000 bytes.
Normal packaging and `wiqd plugin validate --mode source` do not check them, and the service
remains authoritative at upload.

Every companion-file path must additionally be:

- **Relative** — no absolute paths.
- Free of `..` path segments, backslashes, and null bytes.
- Not a **hidden file** — no leading `.` in the filename.
- Not a **Windows reserved name** — `CON`, `PRN`, `AUX`, `NUL`, `COM1`–`COM9`, `LPT1`–`LPT9` (with
  or without an extension) are all rejected.
- Composed of safe filename characters only.

### Declarative-agent limits (`declarativeAgent.json#agent_skills[]`)

A skill referenced only by a declarative agent's `declarativeAgent.json#agent_skills[]` follows the
DA limits instead: at most 8 skills per agent, 350 files across all skills, and directory depth 3.
Agent Builder accepts files up to 25 MB and a skill ZIP up to 50 MB. Agents Toolkit uses a skill
directory and limits the complete application package to 10 MB. Cowork's 20-companion limit does
not apply to a DA-only skill.

If the same folder is registered on both surfaces, it must satisfy both sets of constraints. These
limits and distinctions were verified on October 14, 2026 against the
[Cowork plugin development documentation](https://learn.microsoft.com/microsoft-365/copilot/cowork/cowork-plugin-development),
the
[declarative-agent custom skills documentation](https://learn.microsoft.com/microsoft-365/copilot/extensibility/declarative-agent-skills),
and the [Agent Skills specification](https://agentskills.io/specification).

## Discover and compose catalog connectors

Microsoft 365 catalog titles can publish complete `agentConnectors` nodes. Discover those
definitions directly instead of asking the user to manually provide an MCP URL or authorization
details. Discovery is the top-level [`wiqd connector`](/cli/connector/) command, which needs no
plugin project; composition is `wiqd plugin add connector --selector`:

```bash
wiqd connector list --search "Azure DevOps"
wiqd connector show "Azure DevOps MCP"
wiqd plugin add connector --selector "Azure DevOps MCP"
```

Discovery uses the same Microsoft 365 identity as the core lifecycle commands and calls the titles
catalog directly. It does not use Work IQ, Graph external connections, Power Platform
environment enumeration, or a user-facing environment selector.

Keep the identities distinct:

| Identity | Example | Purpose |
| --- | --- | --- |
| Selector | `Azure DevOps MCP` | Copyable input emitted by `wiqd connector list` |
| Catalog title ID | `P_8d7e60b7-...` | Internal source-package provenance |
| Connector element ID | `5947d764-...` | `agentConnectors[]` element |
| Vault reference ID | `shared_adomcpserver` | Managed connector connection |

Connector **type** and **connection** answer different questions. Type describes how the agent calls
the tool: a Remote MCP endpoint or an existing OpenAPI custom connector. Connection describes how
the platform obtains access: managed connection, OAuth, API key, dynamic registration, or anonymous.
The same managed `ConnectionVault` mechanism can therefore appear on either connector type.

`show` returns the canonical node, including its `toolSource`. Composition with
`wiqd plugin add connector --selector` copies that exact validated node, preserves its returned
authorization definition, makes the capability visible from the root collection, and moves the app manifest to
`devPreview`. It does not acquire the title, register credentials, sign in to the connector,
create a connection, or mutate tenant state.
If the catalog node carries an inline tool list or references a title-owned file that is unavailable
in the target package, composition fails without writes and directs the author to materialize that
file through the manual connector path. `--selector` cannot be combined with the manual connector
options.

When the same MCP is published through multiple titles with equivalent tool and reuse definitions,
`list` deduplicates it and retains the friendly display-name selector. If materially different
connectors share a display name, `list` emits opaque composite selectors such as
`P_abc...::6c00...`. Copy the emitted name or composite selector directly into `show` or
`--selector`; users never need a separate title-ID option.

Catalog composition accepts `remoteMcpServer` nodes using `ConnectionVault`, `OAuthPluginVault`,
`ApiKeyPluginVault`, `DynamicClientRegistration`, or `None`. `openApiConnector` nodes are visible to
`list` and `show`, but catalog composition refuses them because runtime support is not yet broad.
After the user explicitly confirms the preview choice, use the result's displayed `referenceId`
through the manual `--kind openapi --dev-preview` path below.

## Connector requirements

`wiqd plugin add connector` supports two explicit kinds, plus `--selector` for reusing an exact
[catalog connector](#discover-and-compose-catalog-connectors):

| Kind | Inputs | Manifest shape |
| ---- | ------ | -------------- |
| `remote-mcp` (default) | HTTPS `--url`, optional tool description and MCP auth | `toolSource.remoteMcpServer` |
| `openapi` | Existing custom-connector logical name in `--auth-reference-id`; explicit devPreview eligibility | `toolSource.openApiConnector.authorization` with `type: "ConnectionVault"` |

### Remote MCP servers

An agent connector that fronts a remote MCP server must satisfy:

- **HTTPS** with **TLS 1.2 or later**.
- **Streamable HTTP** transport, speaking **JSON-RPC 2.0**.
- Support for both the `tools/list` and `tools/call` methods.
- Each tool call completing in **under 30 seconds**.

**wiqd's divergence:** `wiqd plugin add connector` writes a **URL-only** entry unless you pass
`--tool-description`, because the 1.29 schema marks `mcpToolDescription` optional.

> **A URL-only connector relies on dynamic tool discovery.** The host retrieves tool definitions
> from your server's `tools/list` at runtime instead of reading a packaged file. App manifest 1.29
> and later, including `devPreview`, allow this, and
> [Copilot Cowork discovers connector tools dynamically](https://learn.microsoft.com/copilot/cowork/cowork-plugin-development#describe-your-connectors-tools-mcptooldescription)
> without using a tool-description file, even when one is present. Dynamic discovery also needs a
> [target experience that supports it](https://learn.microsoft.com/plugins/configure-plugin-mcp-servers#use-dynamic-tool-discovery);
> Cowork is the experience whose current documentation confirms this for plugin connectors, so
> check the documentation of any other experience you target. If it requires packaged tool
> definitions, save the server's `tools/list` output to a file under `appPackage/` and pass
> `--tool-description <file>`. The file doesn't restrict which tools Cowork exposes; limit tools
> on the MCP server itself. `add connector` prints this advisory when you
> leave the option out. Source and package validation don't exercise runtime tool discovery, so
> test the connector in each experience you target.

The path is relative to `appPackage/`; a leading `./` is also accepted.
Include the referenced file in the ZIP to avoid a *"not found in the app package"* error.

`add connector` also enforces caps before writing, so an out-of-bounds entry never reaches the
manifest in the first place:

| Field                          | Cap                        |
| -------------------------------- | ---------------------------- |
| Connectors per manifest          | ≤ 10                       |
| `id` (derived from `--name`)     | ≤ 64 characters            |
| `displayName` (from `--name`)    | ≤ 128 characters           |
| `description` (from `--description`) | ≤ 4000 characters       |
| `mcpServerUrl` (from `--url`)    | ≤ 2048 characters          |
| `ConnectionVault.referenceId` (remote MCP reference or OpenAPI logical name) | ≤ 128 characters |

### Existing OpenAPI custom connectors

Use this path only when the custom connector already exists:

```bash
wiqd plugin add connector --kind openapi --name "<Connector Name>" \
  --description "<what the existing custom connector does>" \
  --auth-reference-id "<logical-name>" --dev-preview
```

The command writes:

```json
{
  "toolSource": {
    "openApiConnector": {
      "authorization": {
        "type": "ConnectionVault",
        "referenceId": "<logical-name>"
      }
    }
  }
}
```

The reference is the custom connector's logical name. It is not a URL, secret, connection
instance, OAuth registration id, OpenAPI file, or operation list. The platform resolves the
endpoint and OpenAPI description at runtime. URL, tool-description, and MCP `--auth-type` inputs
are rejected on this path.

This shape is currently **devPreview-only**. A numbered project, including 1.31, must use
`--dev-preview`, which updates both app-manifest version fields explicitly. The same explicit
opt-in can repair those fields for an identical existing connector without duplicating it; the
command reports a manifest update, while a later unchanged invocation is a no-op. Package
validation is the relevant check; source validation does not inspect root connectors. The
CLI supports local devPreview packaging of OpenAPI
and remote MCP connectors using `ConnectionVault`, preserving their fields in the ZIP without
changing the source manifest. Local packaging does not establish whether server-side
AVL accepts the package. With a built ZIP, use `wiqd plugin validate --mode package
--package-file <zip>` and inspect the actual server verdict. Do not rewrite or drop the connector
to bypass the local schema. Public schema docs, runtime invocation, and Store/Partner Center
acceptance are separate checks. Open Plugin export fails explicitly because that format has no verified
representation for the `ConnectionVault` logical reference.

## Remote MCP auth types

A remote MCP connector can declare these authentication types (API plugins have a separate contract):

- **`None`** — no authentication.
- **`ConnectionVault`** — an existing connector reference, inferred when `--auth-reference-id` is supplied without `--auth-type`. Requires manifest **1.31 or later** with its matching `$schema`, or `devPreview`; an older numbered project must update to 1.31 or use `--dev-preview`. The command writes the supplied URL and reference; it does not create or look up the connector.
- **`OAuthPluginVault`** — OAuth, with tokens managed by the plugin vault.
- **`ApiKeyPluginVault`** — API-key authentication, with the key managed by the plugin vault. Note
  that API-key auth is **not yet available in Cowork** — use OAuth or Dynamic Client Registration
  (DCR) there instead.
- **`DynamicClientRegistration`** — the connector registers its own OAuth client at runtime
  instead of using a pre-configured client ID. **This enum value is not how you enable DCR**, and
  against Entra it does not work at all. Cowork's own guidance is to *omit* the `authorization`
  node, which is what `--auth-type dcr` emits. And
  Entra publishes no RFC 7591 `registration_endpoint`, so DCR is unusable against **any**
  Entra-protected MCP server — including every first-party Microsoft one. If your server's
  authorization server is `login.microsoftonline.com`, skip DCR and register a client by hand.

There is deliberately **no `microsoftEntra` type here.** `composeExtensions` has one; `agentConnectors`
does not. The explicit `OAuthPluginVault` registration path needs a
client ID you own — including first-party Microsoft APIs. An existing `ConnectionVault` connector
reference does not require a new OAuth registration through this command. Because Entra publishes no RFC 7591
`registration_endpoint`, DCR is not a workaround for that: an Entra-protected server always costs a
hand-registered app.

`wiqd plugin add connector` wires the manifest side of this for you:

```bash
wiqd plugin add connector --name "GitHub MCP" --description "Authenticated GitHub access" \
  --url https://api.githubcopilot.com/mcp/ \
  --auth-type oauth --auth-reference-id <reference-id>
```

To reference an existing remote MCP connector without registering another credential:

```bash
wiqd plugin add connector --kind remote-mcp --name "Contoso MCP" \
  --description "Existing Contoso connector" --url "https://contoso.example.com/mcp" \
  --auth-reference-id "shared_contoso"
```

This writes `remoteMcpServer.authorization` with `type: "ConnectionVault"` and
`referenceId: "shared_contoso"`. A 1.31+ or devPreview manifest keeps both version fields
unchanged. An older numbered or inconsistent manifest fails before any writes: update
`manifestVersion` and `$schema` to 1.31 or later, or add `--dev-preview` to move both to
devPreview. An identical re-add is unchanged, while `--dev-preview` can repair noncanonical
version/schema fields without duplicating the connector. The schema defines this shape but does
not establish live schema deployment, runtime acceptance, or packaging readiness.
Open Plugin export refuses remote MCP `ConnectionVault` because the pinned exporter would
otherwise lose its reference. Explicit OAuth/API-key and anonymous connectors retain their
existing numbered-schema and export behavior.
Replace both the example URL and reference with the actual values for your connector.
The reference is trimmed, must be nonblank, and has a 128-character limit.

`--auth-type` accepts `none`, `oauth`, `api-key`, and `dcr`. With neither auth option, no
authorization node is written. With only `--auth-reference-id`, `ConnectionVault` is inferred.
Explicit `oauth` and `api-key` remain authoritative and require a credential reference;
explicit `none` and `dcr` write no authorization node and reject a reference.

**For explicit OAuth/API-key authentication, register the credential first.** The reference id comes from the Teams Developer Portal
(**Tools → OAuth client registration**) or from an `oauth/register` step in `m365agents.yml`.
`add connector` writes only that **pointer** — a client ID, client secret, or token must never appear
in the manifest. wiqd does not create the app registration or discover OAuth endpoints for you.

## Validation codes

`wiqd plugin validate --mode source` covers saved declarative-agent diagnostics and plugin project
guards, not full API/OpenAPI, skill, connector or app-manifest content. Everything below
surfaces at `wiqd plugin validate --mode package` or at upload/submission
time — knowing when each check runs tells you where in your workflow a given failure will
actually appear. The `ASKILL-*` codes are the Microsoft 365 Copilot platform's own Agent Skills
validation codes (emitted by AVL and at upload), not wiqd-defined — wiqd surfaces them by running
package validation against that platform. `--mode marketplace` adds StoreOps policy/evidence
checks and uses the same package validation first. The default is `package` and uploads the ZIP;
choose `source` explicitly for offline checks. Old `static`/`deep` modes are rejected.

### Manifest-level codes

These fire against the manifest's `agentSkills[]` array itself, before the package is even
inspected — all are severity Error:

| Code          | Meaning                                                                  |
| ------------- | ------------------------------------------------------------------------- |
| `ASKILL-M001` | An `agentSkills[]` entry is missing its required `folder` property        |
| `ASKILL-M002` | The `agentSkills` array declares more than 20 entries                    |
| `ASKILL-M003` | An `agentSkills[]` entry's `folder` path is longer than 256 characters   |

### Package-level codes

These fire once the referenced skill folders are actually opened inside the ZIP — all are
severity Error:

| Code          | Meaning                                                                  |
| ------------- | ------------------------------------------------------------------------- |
| `ASKILL-P001` | The folder an `agentSkills[]` entry points at doesn't exist in the package |
| `ASKILL-P002` | That folder has no `SKILL.md` file                                       |
| `ASKILL-P003` | `SKILL.md`'s frontmatter isn't valid, `---`-delimited YAML               |
| `ASKILL-P004` | `SKILL.md` frontmatter has no `name` field                               |
| `ASKILL-P005` | `SKILL.md` frontmatter has no `description` field                       |
| `ASKILL-P006` | `SKILL.md`'s `name` doesn't match its containing folder's name           |
| `ASKILL-P007` | `SKILL.md`'s `name` isn't valid kebab-case                               |
| `ASKILL-P008` | Two or more `agentSkills[]` entries point at the same `folder`           |

Companion-file size and path violations aren't part of this numbered set — they're rejected under
the rules in [Companion-file limits](#companion-file-limits) instead.

### Connector validation

Connectors are validated as part of the same package-first pass, against a separate set of
platform rules rather than numbered `ASKILL-*` codes:

- Every connector needs both an `id` and a `displayName`, and `id`s must be unique across the
  manifest's connector list.
- A connector must pick exactly one tool source — `plugin`, `remoteMcpServer`, `localMcpServer`, or
  `openApiConnector` — never multiple and never none.
- `mcpServerUrl` must be a well-formed HTTPS URL.
- On manifest **1.28**, a `remoteMcpServer` connector must also carry `mcpToolDescription`, and the
  file it names must be present in the uploaded ZIP. wiqd's `add connector` targets the pinned
  **1.29** schema and writes URL-only entries by default, so wiqd-authored connectors do not carry
  this field unless you pass `--tool-description` — see [Package anatomy](#package-anatomy). When
  you do declare one, `zipAppPackage` collects the referenced file into the app package.
- `authorization.referenceId` is required whenever the auth type isn't `None`, and conversely must
  be absent when the type is `None`.
- `openApiConnector.authorization.type` must be `ConnectionVault`, with a nonblank logical
  `referenceId` no longer than 128 characters.

### Where each surfaces

| Failure class                                                                | Surfaces at                                                                        |
| ----------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| Saved declarative-agent schema, syntax and file-reference errors | `wiqd plugin validate --mode source` (offline shared native diagnostics) |
| Full API/OpenAPI content, `ASKILL-*` codes and connector platform rules | `wiqd plugin validate --mode package` (Core/TDP), and at upload/submission |
| Top-level manifest `additionalProperties` rejections (a field the Cowork plugin schema doesn't define, under manifest 1.28) | `wiqd plugin validate --mode package`, and at upload/submission — a separate, unnumbered schema rejection, not an `ASKILL-*` code |

## Cross-platform SKILL.md portability

`SKILL.md` follows the open Agent Skills standard, which is not wiqd- or Copilot-specific — the same
file format is understood by Claude Code, VS Code / GitHub Copilot, Gemini CLI, Cursor, JetBrains
Junie, OpenAI Codex, and other agent hosts. Authoring a skill once and exporting it (see
[Import / export](/getting-started/build-a-plugin/#import--export-interop)) is how you carry it to those other
tools without hand-translating the format.

## Skill-authoring best practices

- **Be specific about triggers.** Phrase `description` as "Use when the user asks to…" rather than
  a generic capability summary — vague descriptions produce skills that either never activate or
  activate for the wrong requests.
- **Write numbered workflow steps** that map to concrete, executable actions, not abstract
  guidance.
- **Define an explicit output format** so the agent's response is predictable and testable.
- **Reference connector tools by name.** If the skill drives an MCP connector, name its tools
  explicitly rather than describing them vaguely — inspect the server's advertised tool list before
  writing the instructions.
- **Keep `SKILL.md` lean.** Move detailed or rarely-needed material into `references/` — remember
  the body loads on every trigger, but references load only on demand.
- **Never embed secrets** in `SKILL.md` or any companion file. Use connector auth (see
  [Remote MCP auth types](#remote-mcp-auth-types)) instead.

## Learn-parity table

Every section of the Microsoft Learn "Build plugins for Copilot Cowork" page, mapped to its wiqd
equivalent:

| Learn section                     | Status                                                                                              |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------- |
| Package anatomy                      | **Covered here** — [Package anatomy](#package-anatomy)                                                  |
| Convert a Claude plugin               | **Covered** — [`wiqd plugin import`](/getting-started/build-a-plugin/#import--export-interop) replaces `Convert-ClaudePluginToMOS3.ps1` |
| Create a skill                       | **Covered** — [Build a Plugin → Path 1 & 2](/getting-started/build-a-plugin/), [SKILL.md frontmatter rules](#skillmd-frontmatter-rules) |
| Reference materials                  | **Covered** — [Three-layer context-loading model](#three-layer-context-loading-model)                   |
| Connector (MCP)                      | **Covered** — [Remote MCP servers](#remote-mcp-servers)  |
| Connector (existing OpenAPI custom connector) | **Covered** — [Existing OpenAPI custom connectors](#existing-openapi-custom-connectors) |
| Manifest                             | **Covered** — [Package anatomy](#package-anatomy)                                                       |
| Icons                                 | **Covered** — [Package anatomy](#package-anatomy) (192×192 / 32×32)                                    |
| Package (zip with Compress-Archive)   | **Covered, different mechanism** — `wiqd plugin package` replaces hand-zipping                          |
| Test / sideload                       | **Covered, different mechanism** — `wiqd plugin provision` + `wiqd plugin share` replace raw `atk install` sideloading |
| Publish to tenant                     | **Covered** — [Build a Plugin → Publishing paths](/getting-started/build-a-plugin/#publishing-paths)                    |
| Publish a standalone plugin to the public store | Use Partner Center's portal; this plugin lifecycle does not submit it. Plugins that contain a declarative agent use the separate [direct publishing flow](/getting-started/publish-partner-center/). Certification remains external. |
| Test connector via dev tunnels         | **Out of scope for wiqd** — wiqd does not manage dev tunnels; expose your MCP server yourself and pass its public `https://` URL to `wiqd plugin add connector` |
| Packaging patterns                    | **Covered** — [Package anatomy](#package-anatomy)                                                       |
| Skill best practices                  | **Covered** — [Skill-authoring best practices](#skill-authoring-best-practices)                          |
| Validation rules                      | **Covered** — [Validation codes](#validation-codes)                                                     |
| Cross-platform (Claude, Cursor, etc.) | **Covered** — [Cross-platform SKILL.md portability](#cross-platform-skillmd-portability), [`wiqd plugin export`](/getting-started/build-a-plugin/#import--export-interop) |
| MCP annotations                       | **Out of scope for wiqd** — `wiqd plugin add connector` does not scaffold tool-level MCP annotations; the remote server owns them, or you declare them in a `--tool-description` file |
| Common questions                      | **Covered** — spread across this page and [Build a Plugin](/getting-started/build-a-plugin/); ask the conversational path (see [Path 1](/getting-started/build-a-plugin/#path-1--build-it-conversationally)) for anything not covered |

## Go deeper

- [Build a Plugin](/getting-started/build-a-plugin/) — the step-by-step walkthrough (agentic and CLI paths)
- [What is a plugin?](/concepts/plugins/) — the mental model and the three meanings of "skill"
- [`wiqd plugin`](/cli/reference/#wiqd-plugin) — the full command reference
- [`wiqd plugin validate`](/cli/reference/#wiqd-plugin-validate) — source, package and Marketplace validation
