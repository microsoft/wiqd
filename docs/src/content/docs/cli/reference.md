---
title: Command reference
description: Reference for every Work IQ Dev Tools CLI command — synopsis, options, and examples for the full command tree.
---

# Command reference

This page lists every `wiqd` command with its synopsis, options, and a few
example invocations. It mirrors the default `wiqd --help` surface — the host
commands plus the bundled extensions that are active out of the box. Each
command notes the extension that contributes it.

:::note
Commands contributed by extensions you add yourself (`wiqd ext add`) and
hidden or experimental commands are not listed here; run `wiqd --help` (or
`wiqd <command> --help`) to see the exact surface in your environment. The
examples show command syntax, not guaranteed-valid argument combinations —
some commands have requirements (such as mutually exclusive options) that are
described in each command's options table.
:::

## Exit codes

Exit codes are not repeated per command. Every `wiqd` command follows the
standard convention:

| Code | Meaning |
| --- | --- |
| `0` | Success |
| `1` | User or upstream error (bad input, tool failure, postcondition failure) |
| `2` | Configuration or infrastructure error (binary missing, version mismatch, not a project, or a required provider definitively reports signed out) |
| `130` | Cancelled (Ctrl+C) |

See [Exit codes & output](/concepts/exit-codes-output/) for the full
contract.

For [`wiqd changelog`](#wiqd-changelog), a missing single version (explicit
`--version`, or the installed version by default) exits `1` and reports the
versions available in the installed changelog. With `--json`, this is an error
envelope, not a successful empty result. By contrast, a `--from`/`--to` range
with no matching releases exits `0`; JSON contains an empty `releases` array.
Both queries are offline and only inspect the changelog shipped with the installed
package; unreleased notes do not substitute for a missing release.
An existing maintenance-release section without bullet entries is still a valid
version: lookup exits `0`, JSON returns `entries: []`, and the version remains
available in version lists and matching ranges.

## Host plugin lifecycle

Copilot and Claude plugins are managed by their native marketplaces, independently
of WIQD CLI installation and extension activation. See
[marketplace installation](/getting-started/installation/#path-1-install-from-the-marketplace).
WIQD does not compose, refresh, or remove a host plugin. Managed extension CLIs
remain available through normal first-use resolution and `wiqd doctor`.

## Feedback destination and consent

Preview a report before sending it:

```bash
wiqd feedback submit --title "Short summary" --description "Actual feedback" --dry-run --json
```

The preview shows the full report, destination, and disclosure category. The
default `github.com/microsoft/wiqd` is public. `WIQD_FEEDBACK_REPO` overrides
`feedbackRepo` in `~/.wiqd/.wiqd.json`; custom repositories require an explicit
`host/owner/repo` or HTTPS repository URL. An installed internal distribution
may supply a legacy-address mapping. If it is absent, wiqd requires explicit
host selection rather than guessing or falling back to public publication.
Submit and list authenticate against the selected host, without cross-host fallback.

Public-default submission requires existing `feedback` and `cli-submitted`
labels. A known private destination supplied by installed internal routing data
also requires `needs-triage`, including direct selection. Missing mandatory labels
stop submission before creating an issue; ask the repository owner to provision
them. Optional type/sentiment labels and other custom repositories retain
existing-label tolerance.

Live terminal submission displays the destination and disclosure warning and
defaults to No. JSON/headless submission requires `--yes` after reviewing and
approving the complete preview. Decline, EOF, and Ctrl+C exit 130.

After an uncertain create result, retry the **identical command**. The
content-free journal in `~/.wiqd/feedback-submissions/` returns the prior issue
or reconciles its operation marker, including closed issues and later pages.
Unresolved or unreadable state blocks another create. Preserve that state and
inspect prior submissions; do not bypass it by changing the report or calling
`gh issue create` separately. This duplicate guard applies only to identical
requests sharing the local journal, not across machines.

## Local diagnostic evidence

Before changing a failing installation, collect its existing local state:

```bash
wiqd diagnostics collect --output ./incident.json.gz --json
wiqd diagnostics collect --output ./incident-with-log.json.gz --log ./incident.ndjson
```

The output directory must already exist, and existing destinations are never
overwritten. Collection needs neither sign-in nor EULA acceptance. It does not
run health checks, execute upstream tools, repair the installation, change
configuration, send telemetry, or upload evidence.

The gzip JSON archive contains runtime/OS versions and architecture, installation
fingerprints without absolute paths, registered extension participation and
available managed-tool metadata. It omits credentials, configuration contents,
environment values, project/customer content, plugin/VSIX inventory and installer
history. Optional logs must be selected explicitly (up to four regular files);
only typed timestamps, levels, exit/HTTP codes and redacted correlation markers
are retained. Messages, stacks and arbitrary fields are excluded. Each log is
limited to its last 64 KiB, 100 records and the preceding two hours.

Acquisition has a 10-second budget; both uncompressed JSON and the archive are
limited to 1 MiB. Output is private to the current user (POSIX mode 0600 or a
protected Windows DACL); filesystems unable to protect or exclusively publish the
file fail explicitly. Ctrl+C cancels collection. Exit 0 means an archive was
written, **not** that the installation is healthy. Inspect `partial`, each source's
`status`, `errors`, `omissions` and `truncated` before interpreting missing evidence.
If the CLI or runtime cannot start, retain manual version and component intake.

Review and redact the archive before sharing. Transfer it only through your
organization's approved restricted incident channel and follow its retention
policy; do not attach it to public issues or paste raw content into chat.

<!-- BEGIN: command-reference -->

## Global options

These options are accepted by every command and are omitted from the
per-command tables below.

| Option | Description |
| --- | --- |
| `-v, --version` | Output the version number and exit |
| `--json` | Emit machine-readable JSON output (default is a human-readable table) (default: false) |
| `--verbose` | Show verbose output (default: false) |
| `--no-banner` | Suppress the ASCII art banner |
| `--account <email>` | Global account hint; provider-specific account selection is not implemented |
| `--log-level <level>` | Set logging level (choices: "trace", "debug", "info", "warning", "error", "critical", "none") |
| `--log-format <format>` | Set log output format (choices: "json", "text") |
| `-h, --help` | display help for command |

## Command index

**wiqd agent**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd agent`](#wiqd-agent) | wiqd (core) | Configure embedded agents and inspect deployed declarative agents |
| [`wiqd agent add`](#wiqd-agent-add) | wiqd Core | Augment an existing declarative agent with an action, skill, or auth config. |
| [`wiqd agent add action`](#wiqd-agent-add-action) | wiqd Core | Add an OpenAPI or remote MCP action to a declarative agent. |
| [`wiqd agent add auth`](#wiqd-agent-add-auth) | wiqd Core | Add an auth configuration to a plugin manifest. |
| [`wiqd agent add skill`](#wiqd-agent-add-skill) | wiqd Core | Add a skill to a declarative agent. |
| [`wiqd agent eval`](#wiqd-agent-eval) | Copilot Eval | Run quality evaluations against a deployed declarative agent. |
| [`wiqd agent eval init`](#wiqd-agent-eval-init) | Copilot Eval | Initialize an evaluation prompts.json for a project (drops a fixed seven-item bootstrap for the default declarative-agent template, plus env/.env.<env>.user from your Azure OpenAI / tenant env vars). This is not manifest-aware count-based generation. |
| [`wiqd agent info`](#wiqd-agent-info) | wiqd Core | Show MOS3 launch / acquisition info for a deployed agent. Accepts --agent-id (e.g. P_xxx.declarativeAgent), --title-id, or --manifest-id; emits the raw launch-info JSON. Used by the DevUI portal. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`. |
| [`wiqd agent list`](#wiqd-agent-list) | Work IQ | List declarative agents deployed in the tenant. |
| [`wiqd agent monitor`](#wiqd-agent-monitor) | Work IQ | Query the GA Insights Agent about a provisioned agent's performance and usage. |
| [`wiqd agent show`](#wiqd-agent-show) | Work IQ | Retrieve the real Work IQ A2A agent card by deployed agent ID or name. |

**wiqd auth**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd auth`](#wiqd-auth) | wiqd (core) | Manage authentication for wiqd and its extensions |
| [`wiqd auth compare-cowork`](#wiqd-auth-compare-cowork) | wiqd Core | Check if the signed-in Core and Cowork sessions use the same account and tenant without disclosing either identity. |
| [`wiqd auth compare-workiq`](#wiqd-auth-compare-workiq) | wiqd Core | Check whether Core and Work IQ will use the same account and effective tenant for live agent validation. |
| [`wiqd auth login`](#wiqd-auth-login) | wiqd (core) | Sign in to all active auth providers (requires a terminal) |
| [`wiqd auth logout`](#wiqd-auth-logout) | wiqd (core) | Sign out of wiqd services |
| [`wiqd auth status`](#wiqd-auth-status) | wiqd (core) | Show authentication status |
| [`wiqd auth token`](#wiqd-auth-token) | wiqd Core | token |
| [`wiqd auth token get`](#wiqd-auth-token-get) | wiqd Core | Interactively obtain and deliberately reveal a delegated Microsoft 365 refresh token for caller-managed CI lifecycle authentication. Requires a local terminal; no project or prior login needed. |

**wiqd changelog**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd changelog`](#wiqd-changelog) | wiqd (core) | Show wiqd release changelog |

**wiqd completion**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd completion`](#wiqd-completion) | wiqd (core) | Output a shell tab-completion script (bash, zsh, powershell, fish) |

**wiqd component**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd component`](#wiqd-component) | wiqd (core) | Manage the Work IQ VS Code extension |
| [`wiqd component vscode`](#wiqd-component-vscode) | wiqd (core) | Manage the Work IQ VS Code extension |
| [`wiqd component vscode info`](#wiqd-component-vscode-info) | wiqd (core) | Report the VS Code extension install location (stable + insiders) |
| [`wiqd component vscode install`](#wiqd-component-vscode-install) | wiqd (core) | Install the VS Code extension |
| [`wiqd component vscode uninstall`](#wiqd-component-vscode-uninstall) | wiqd (core) | Uninstall the VS Code extension |

**wiqd config**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd config`](#wiqd-config) | wiqd (core) | Manage wiqd configuration settings |
| [`wiqd config flags`](#wiqd-config-flags) | wiqd (core) | Manage wiqd feature flags |
| [`wiqd config flags list`](#wiqd-config-flags-list) | wiqd (core) | List all registered feature flags and their resolved values |
| [`wiqd config flags reset`](#wiqd-config-flags-reset) | wiqd (core) | Clear a persisted feature flag value |
| [`wiqd config flags set`](#wiqd-config-flags-set) | wiqd (core) | Persist a feature flag value |
| [`wiqd config flags show`](#wiqd-config-flags-show) | wiqd (core) | Show definition and resolved value for a single feature flag |
| [`wiqd config reset`](#wiqd-config-reset) | wiqd (core) | Reset all configuration to defaults |
| [`wiqd config set`](#wiqd-config-set) | wiqd (core) | Set configuration values |

**wiqd connector**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd connector`](#wiqd-connector) | wiqd (core) | Discover catalog connectors and create MCP or REST API connectors |
| [`wiqd connector add`](#wiqd-connector-add) | wiqd Core | Create a connector for a remote MCP server or Swagger 2.0 REST API through production MCP Platform. |
| [`wiqd connector list`](#wiqd-connector-list) | wiqd Core | Discover remote MCP and preview OpenAPI connectors from the Microsoft 365 catalog. |
| [`wiqd connector show`](#wiqd-connector-show) | wiqd Core | Show a canonical catalog agentConnector node. |

**wiqd devui**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd devui`](#wiqd-devui) | wiqd (core) | Launch the local Work IQ DevUI web experience |
| [`wiqd devui ask`](#wiqd-devui-ask) | Work IQ DevUI | Ask an agent and watch the turn run live in the local Work IQ DevUI (deep-linked + auto-sent). |
| [`wiqd devui config`](#wiqd-devui-config) | Work IQ DevUI | Configure DevUI to mint access tokens with your own Entra app registration (skip the workiq CLI). Running start afterwards forces an initial sign-in. |
| [`wiqd devui start`](#wiqd-devui-start) | Work IQ DevUI | Start (or reuse) the local Work IQ DevUI and open it in the browser. |
| [`wiqd devui stop`](#wiqd-devui-stop) | Work IQ DevUI | Stop the running local Work IQ DevUI (release its server and the install-directory lock). |

**wiqd diagnostics**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd diagnostics`](#wiqd-diagnostics) | wiqd (core) | Collect local diagnostics without changing the installation |
| [`wiqd diagnostics collect`](#wiqd-diagnostics-collect) | wiqd (core) | Write a private, read-only diagnostic evidence archive |

**wiqd doctor**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd doctor`](#wiqd-doctor) | wiqd (core) | Check environment health (Node.js, extensions, auth) |

**wiqd eula**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd eula`](#wiqd-eula) | wiqd (core) | Accept or report WIQD and downstream-tool End User License Agreements (EULAs) |
| [`wiqd eula accept`](#wiqd-eula-accept) | wiqd (core) | Accept one tool’s EULA through the human-confirmed acceptance path |
| [`wiqd eula status`](#wiqd-eula-status) | wiqd (core) | Report EULA-acceptance state for all EULA-gated tools |

**wiqd exec**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd exec`](#wiqd-exec) | wiqd (core) | Run an extension-managed CLI (e.g. workiq) with args forwarded verbatim (use `-- <flags>` to forward flags that collide with wiqd globals) |

**wiqd ext**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd ext`](#wiqd-ext) | wiqd (core) | Manage installed wiqd extensions |
| [`wiqd ext add`](#wiqd-ext-add) | wiqd (core) | Activate an installed extension (registers it in ~/.wiqd/extensions.json) |
| [`wiqd ext list`](#wiqd-ext-list) | wiqd (core) | List discovered and registered extensions |
| [`wiqd ext remove`](#wiqd-ext-remove) | wiqd (core) | Deactivate an extension (removes it from ~/.wiqd/extensions.json) |
| [`wiqd ext show`](#wiqd-ext-show) | wiqd (core) | Show extension details |

**wiqd feedback**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd feedback`](#wiqd-feedback) | wiqd (core) | List and submit feedback about wiqd |
| [`wiqd feedback list`](#wiqd-feedback-list) | GitHub | List feedback you submitted through wiqd. |
| [`wiqd feedback submit`](#wiqd-feedback-submit) | GitHub | Submit feedback about wiqd as a GitHub issue. |

**wiqd marketplace**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd marketplace`](#wiqd-marketplace) | wiqd (core) | Install the public WIQD plugin or OpenCode skill through supported host integrations. |
| [`wiqd marketplace setup`](#wiqd-marketplace-setup) | wiqd Core | Set up the public WIQD plugin or OpenCode wiqd skill from microsoft/wiqd, or keep a supported existing installation. This does not configure your complete WIQD environment. |

**wiqd plugin**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd plugin`](#wiqd-plugin) | wiqd (core) | Build, validate, package, and publish standalone plugins (agent + skills + connector) |
| [`wiqd plugin add`](#wiqd-plugin-add) | wiqd Core | add |
| [`wiqd plugin add agent`](#wiqd-plugin-add-agent) | wiqd Core | Compose one declarative agent into an existing plugin without replacing plugin-owned files. |
| [`wiqd plugin add collaborator`](#wiqd-plugin-add-collaborator) | wiqd Core | Add and read-back verify one M365 plugin title co-owner. |
| [`wiqd plugin add connector`](#wiqd-plugin-add-connector) | wiqd Core | Add a catalog connector (--selector), a remote MCP connector, or an OpenAPI custom connector to the plugin manifest. |
| [`wiqd plugin add environment`](#wiqd-plugin-add-environment) | wiqd Core | Copy an existing plugin environment to a new name. |
| [`wiqd plugin add market-listing`](#wiqd-plugin-add-market-listing) | Validation & LSP | Save .validate/listing.json with approved publishing-only details. Replaces the whole listing; use 'wiqd plugin preview market-listing' afterward for HTML confirmation. Does not validate or publish. |
| [`wiqd plugin add skill`](#wiqd-plugin-add-skill) | wiqd Core | Scaffold a SKILL.md skill folder and register it in the plugin manifest. |
| [`wiqd plugin ask`](#wiqd-plugin-ask) | Work IQ | Send a message directly to a declarative agent component. |
| [`wiqd plugin create`](#wiqd-plugin-create) | wiqd Core | Scaffold a new, empty standalone plugin project from the built-in blank app template. |
| [`wiqd plugin delete`](#wiqd-plugin-delete) | wiqd Core | Delete a plugin's provisioned cloud resources. Either by env (project-based) or by --title-id (works for any plugin you can administer, no local project required). Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`. |
| [`wiqd plugin eval`](#wiqd-plugin-eval) | Copilot Eval | Evaluate installed Plugin skills and connectors through Copilot mainline. Requires a target-capable Eval CLI build (v2 preview). |
| [`wiqd plugin export`](#wiqd-plugin-export) | wiqd Core | Export a plugin project to Open Plugin (or Claude/Cursor) format. |
| [`wiqd plugin get`](#wiqd-plugin-get) | Validation & LSP | Get plugin resources. |
| [`wiqd plugin get market-listing`](#wiqd-plugin-get-market-listing) | Validation & LSP | Read .validate/listing.json and check any supported schema, including 1.0. Missing files return 404; invalid listings fail explicitly. No policy or media checks. |
| [`wiqd plugin import`](#wiqd-plugin-import) | wiqd Core | Import an Open Plugin (or Claude/Cursor plugin) as a new plugin project. |
| [`wiqd plugin list`](#wiqd-plugin-list) | wiqd Core | List standalone plugin projects under a directory. |
| [`wiqd plugin list collaborators`](#wiqd-plugin-list-collaborators) | wiqd Core | List verified co-owners for the selected M365 plugin title, including standalone plugins. |
| [`wiqd plugin list environments`](#wiqd-plugin-list-environments) | wiqd Core | List environments from the lifecycle-configured environment folder. |
| [`wiqd plugin list templates`](#wiqd-plugin-list-templates) | wiqd Core | List supported templates for 'wiqd plugin add agent'. |
| [`wiqd plugin package`](#wiqd-plugin-package) | wiqd Core | Package the plugin into a .zip. Use --offline for a local-only preview connector/skill package without provisioning or server validation. |
| [`wiqd plugin preview`](#wiqd-plugin-preview) | Validation & LSP | Preview plugin resources. |
| [`wiqd plugin preview market-listing`](#wiqd-plugin-preview-market-listing) | Validation & LSP | Generate a read-only HTML review of an existing valid listing and its local media. Supports legacy listings without recollection; no package, AI or validation execution. |
| [`wiqd plugin provision`](#wiqd-plugin-provision) | wiqd Core | Provision a plugin to an environment after validating bundled DA skill and Worker references. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`. |
| [`wiqd plugin provision package`](#wiqd-plugin-provision-package) | wiqd Core | Prepare or personally sideload a final DA, original connector package or supported MCP test host. |
| [`wiqd plugin publish`](#wiqd-plugin-publish) | wiqd Core | Submit a provisioned plugin or final ZIP to the tenant organization app catalog for administrator approval. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`. |
| [`wiqd plugin remove`](#wiqd-plugin-remove) | wiqd Core | Remove plugin access. |
| [`wiqd plugin remove access`](#wiqd-plugin-remove-access) | wiqd Core | Remove plugin usage or existing shared-access grants. This is not title co-owner removal. |
| [`wiqd plugin repair`](#wiqd-plugin-repair) | Validation & LSP | Apply supported AI fixes to the validated inputs. In a direct terminal, use --review to confirm the proposed edits first. Copilot chat keeps its approval flow. |
| [`wiqd plugin repair package`](#wiqd-plugin-repair-package) | Validation & LSP | Apply explicit hash-bound replacements to a new ZIP without a source project. Preserves the original; does not validate or publish. |
| [`wiqd plugin reset`](#wiqd-plugin-reset) | wiqd Core | Reset plugin state. |
| [`wiqd plugin reset environment`](#wiqd-plugin-reset-environment) | wiqd Core | Reset a plugin environment and its optional .user sidecar. |
| [`wiqd plugin share`](#wiqd-plugin-share) | wiqd Core | Share a plugin with users or the entire tenant. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`. |
| [`wiqd plugin show`](#wiqd-plugin-show) | wiqd Core | Show complete offline details for a local plugin and its optional embedded agent. |
| [`wiqd plugin validate`](#wiqd-plugin-validate) | Validation & LSP | Validate plugin source offline, a final package with TDP (default), or package and Marketplace readiness. Package/Marketplace upload the ZIP and may require Core sign-in. |

**wiqd policy**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd policy`](#wiqd-policy) | wiqd (core) | Work IQ maker-policy operations |
| [`wiqd policy publish`](#wiqd-policy-publish) | wiqd Core | Publish Work IQ policy for an existing title through the native SDK. Requires a compatible SDK and prior Microsoft 365 sign-in. |

**wiqd publish**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd publish`](#wiqd-publish) | wiqd (core) | Publish prepared packages to a registry or marketplace |
| [`wiqd publish pc`](#wiqd-publish-pc) | Partner Center Publishing Foundation | Run the real preflight, Draft preparation, and submission flow in order. Requires --interactive with separate typed submission authorization, or --authorize-submit for unattended submission; Draft confirmation is supplied internally to the composed preparation stage. |
| [`wiqd publish pc access`](#wiqd-publish-pc-access) | Partner Center Publishing Foundation | Show static Marketplace publisher setup guidance; WIQD cannot verify publishing readiness at this time. |
| [`wiqd publish pc init`](#wiqd-publish-pc-init) | Partner Center Publishing Foundation | Scaffold or read partner-center.json; optionally import an explicit validation listing locally, or verify --product-id against the real Product. |
| [`wiqd publish pc preflight`](#wiqd-publish-pc-preflight) | Partner Center Publishing Foundation | Read the real Product/resource-tree and classify the proposed change (listing-only vs. package/version impact). |
| [`wiqd publish pc prepare`](#wiqd-publish-pc-prepare) | Partner Center Publishing Foundation | Create/update the real Draft: configure listing fields, upload package/assets via MCP, and record the Product ID locally. |
| [`wiqd publish pc resume`](#wiqd-publish-pc-resume) | Partner Center Publishing Foundation | Show a synthetic resume result; no operation is read, reconciled, or continued. |
| [`wiqd publish pc status`](#wiqd-publish-pc-status) | Partner Center Publishing Foundation | Read real job/submission/resource-tree state for the selected Product or configure job. |
| [`wiqd publish pc submit`](#wiqd-publish-pc-submit) | Partner Center Publishing Foundation | Submit a prepared Draft for certification. Requires --yes AND either --interactive with typed confirmation at a real terminal or --authorize-submit for unattended authorization. Re-verifies the exact prepared Draft before dispatch. |
| [`wiqd publish pc update`](#wiqd-publish-pc-update) | Partner Center Publishing Foundation | Preview or apply selected listing fields, package changes and media to the offer bound in partner-center.json. Run in the project/appPackage directory or select --path. Every applied update carries a higher-version package; never submits. |

**wiqd update**

| Command | Extension | Description |
| --- | --- | --- |
| [`wiqd update`](#wiqd-update) | wiqd (core) | Update wiqd to the latest version |

## wiqd agent

Configure embedded agents and inspect deployed declarative agents

**Extension:** wiqd (core)

```bash
wiqd agent <command>
```

**Examples**

```bash
wiqd agent
wiqd agent add
wiqd agent --help
```

### wiqd agent add

Augment an existing declarative agent with an action, skill, or auth config.

**Extension:** wiqd Core

```bash
wiqd agent add <command>
```

**Examples**

```bash
wiqd agent add action
wiqd agent add skill
wiqd agent add auth
wiqd agent add --help
```

### wiqd agent add action

Add an OpenAPI or remote MCP action to a declarative agent.

**Extension:** wiqd Core

```bash
wiqd agent add action [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--openapi-spec <value>` | OpenAPI spec path or URL |
| `--mcp-server-url <value>` | Remote MCP server HTTPS URL |
| `--mcp-auth-type <value>` | MCP authentication type (choices: "none", "oauth", "oauth-dynamic", "entra-sso", "bearer-token", default: "none") |
| `--mcp-client-id <value>` | Static OAuth or Entra SSO client ID |
| `--mcp-client-secret <value>` | Static OAuth client secret |
| `--mcp-scopes <value>` | Space-separated static OAuth scopes |
| `--operations <value>` | OpenAPI operation selectors as METHOD /path (comma-separated; required with --openapi-spec) |
| `--api-key <value>` | Optional API-key or bearer credential; omitted values are added as environment placeholders |
| `--openapi-auth-identity-provider <value>` | OpenAPI OAuth identity provider (choices: "oauth", "microsoft-entra") |
| `--openapi-auth-client-id <value>` | Optional OAuth or Microsoft Entra client ID |
| `--openapi-auth-client-secret <value>` | Optional confidential OAuth client secret |
| `--openapi-auth-scopes <value>` | Optional space-separated OAuth scopes |
| `--openapi-auth-pkce` | Enable PKCE for generic OAuth (default: false) |
| `-f, --folder <value>` | Project folder |

**Examples**

```bash
wiqd agent add action --openapi-spec <path-or-url> --operations <selectors>
wiqd agent add action --mcp-server-url <https-url>
wiqd agent add action --mcp-server-url <https-url> --mcp-auth-type oauth --mcp-client-id <id> --mcp-client-secret <secret> [--mcp-scopes <scopes>]
wiqd agent add action --openapi-spec <path-or-url> --operations <selectors> --json
```

### wiqd agent add auth

Add an auth configuration to a plugin manifest.

**Extension:** wiqd Core

```bash
wiqd agent add auth [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--plugin-manifest <value>` | Plugin manifest path |
| `--auth-name <value>` | Auth configuration name |
| `--operations <value>` | Plugin function IDs to secure (comma-separated; inferred when only one is available) |
| `--auth-type <value>` | Authentication type (choices: "bearer-token", "api-key", "oauth", "microsoft-entra", default: "bearer-token") |
| `--api-key-in <value>` | API-key location (used only with --auth-type api-key) (choices: "header", "query", default: "header") |
| `--api-key-name <value>` | API-key header or query parameter name (required for api-key auth). The Authorization header is not supported for api-key auth; use --auth-type bearer-token to send the key as a bearer token |
| `--api-key <value>` | Optional API-key or bearer credential; omitted values are added as environment placeholders |
| `--openapi-spec <value>` | OpenAPI spec path used to resolve the selected operations |
| `--authorization-url <value>` | OAuth authorization URL |
| `--token-url <value>` | OAuth token URL |
| `--scope <value>` | OAuth scope |
| `--refresh-url <value>` | Optional OAuth refresh URL |
| `--oauth-pkce` | Enable PKCE for generic OAuth (default: false) |
| `--oauth-client-id <value>` | Optional OAuth or Microsoft Entra client ID |
| `--oauth-client-secret <value>` | Optional confidential OAuth client secret |
| `-f, --folder <value>` | Project folder |

**Examples**

```bash
wiqd agent add auth --plugin-manifest <value> --auth-name <value>
wiqd agent add auth --plugin-manifest <value> --auth-name <value> --operations <value> --auth-type bearer-token
wiqd agent add auth --plugin-manifest <value> --auth-name <value> --json
```

### wiqd agent add skill

Add a skill to a declarative agent.

**Extension:** wiqd Core

```bash
wiqd agent add skill [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--name <value>` | Skill name (required unless --from is used) |
| `--description <value>` | Skill description |
| `--from <value>` | Register a skill directory under appPackage, or import an external .zip |
| `-f, --folder <value>` | Project folder |

**Examples**

```bash
wiqd agent add skill
wiqd agent add skill --name <value> --description <value>
wiqd agent add skill --json
```

### wiqd agent eval

Run quality evaluations against a deployed declarative agent.

**Extension:** Copilot Eval

```bash
wiqd agent eval [options] <command>
```

**Options**

| Option | Description |
| --- | --- |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Project path (defaults to CWD) |
| `-c, --config <value>` | Path to eval prompts file (runevals format) (default: "evals/prompts.json") |
| `-o, --output <value>` | Result file path relative to --path. The eval skill uses a timestamped .html path to produce a scorecard; .json remains available for automation. (default: ".evals/results.json") |
| `--concurrency <value>` | Optional concurrent scenario override (1-5). When omitted, runevals uses its own default. |
| `--threshold <value>` | Minimum pass-rate (0-1) to succeed |
| `--agent-id <value>` | Title ID of a deployed agent to evaluate directly (e.g. T_xxx). When set, the title ID is sourced from this option instead of env/.env.<env>. |
| `--account <value>` | Optional email/UPN forwarded to runevals to select the intended cached MSAL account or prefill interactive sign-in. |
| `--judge-backend <value>` | LLM-as-judge backend forwarded to runevals. 'github-copilot' authenticates via 'gh auth login' (or GITHUB_TOKEN), uses model 'auto' unless GITHUB_COPILOT_JUDGE_MODEL is set, and never activates Foundry routing. Select 'azure'—including when explicitly requesting Azure LLMs as judge—to use local Azure OpenAI or, when AZURE_AI_PROJECT_ENDPOINT + AZURE_AI_MODEL_NAME are set, Microsoft Foundry cloud evaluation. Custom .prompty evaluators always require the Azure path. (choices: "github-copilot", "azure", default: "github-copilot") |
| `--eval-log-level <value>` | runevals log verbosity. Kept distinct from wiqd's global --log-level option and defaults to 'debug' so failures carry enough detail to diagnose without re-running. (choices: "debug", "info", "warning", "error", default: "debug") |

**Examples**

```bash
wiqd agent eval
wiqd agent eval --env <value> --path <value>
wiqd agent eval --help
```

### wiqd agent eval init

Initialize an evaluation prompts.json for a project (drops a fixed seven-item bootstrap for the default declarative-agent template, plus env/.env.<env>.user from your Azure OpenAI / tenant env vars). This is not manifest-aware count-based generation.

**Extension:** Copilot Eval

```bash
wiqd agent eval init [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project path (defaults to CWD) |
| `--env <value>` | Target environment (controls env/.env.<env>.user filename) (default: "local") |
| `--output <value>` | Output prompts file (runevals auto-discovers evals/prompts.json) (default: "evals/prompts.json") |

**Examples**

```bash
wiqd agent eval init
wiqd agent eval init --path <value> --env <value>
wiqd agent eval init --json
```

### wiqd agent info

Show MOS3 launch / acquisition info for a deployed agent. Accepts --agent-id (e.g. P_xxx.declarativeAgent), --title-id, or --manifest-id; emits the raw launch-info JSON. Used by the DevUI portal. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`.

**Extension:** wiqd Core

```bash
wiqd agent info [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--agent-id <value>` | Full agent id (e.g. P_xxx.declarativeAgent); the title id is derived from it. |
| `--title-id <value>` | Title ID of the agent (e.g. P_xxx). |
| `--manifest-id <value>` | Manifest ID of the agent (GUID). |

**Examples**

```bash
wiqd agent info
wiqd agent info --agent-id <value> --title-id <value>
wiqd agent info --json
```

### wiqd agent list

List declarative agents deployed in the tenant.

**Extension:** Work IQ

```bash
wiqd agent list [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--name <value>` | Filter by name (substring) |
| `--id <value>` | Filter by ID (substring) |
| `--top <value>` | Maximum number of results |

**Examples**

```bash
wiqd agent list
wiqd agent list --name <value> --id <value>
wiqd agent list --json
```

### wiqd agent monitor

Query the GA Insights Agent about a provisioned agent's performance and usage.

**Extension:** Work IQ

```bash
wiqd agent monitor [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-q, --query <value>` | Natural language query |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Project path (or run standalone) |

**Examples**

```bash
wiqd agent monitor
wiqd agent monitor --query <value> --env <value>
wiqd agent monitor --json
```

### wiqd agent show

Retrieve the real Work IQ A2A agent card by deployed agent ID or name.

**Extension:** Work IQ

```bash
wiqd agent show [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--id <value>` | Deployed agent ID (takes precedence over --name) |
| `--name <value>` | Deployed agent name |

**Examples**

```bash
wiqd agent show --id <deployed-agent-id>
wiqd agent show --name "<deployed-agent-name>"
wiqd agent show --id <deployed-agent-id> --json
```

## wiqd auth

Manage authentication for wiqd and its extensions

**Extension:** wiqd (core)

```bash
wiqd auth <command>
```

**Examples**

```bash
wiqd auth
wiqd auth compare-cowork
wiqd auth --help
```

### wiqd auth compare-cowork

Check if the signed-in Core and Cowork sessions use the same account and tenant without disclosing either identity.

**Extension:** wiqd Core

```bash
wiqd auth compare-cowork
```

**Examples**

```bash
wiqd auth compare-cowork
wiqd auth compare-cowork --json
```

### wiqd auth compare-workiq

Check whether Core and Work IQ will use the same account and effective tenant for live agent validation.

**Extension:** wiqd Core

```bash
wiqd auth compare-workiq
```

**Examples**

```bash
wiqd auth compare-workiq
wiqd auth compare-workiq --json
```

### wiqd auth login

Sign in to all active auth providers (requires a terminal)

**Extension:** wiqd (core)

```bash
wiqd auth login [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--interactive` | Allow provider interactive sign-in (may reuse cached sessions; requires a terminal) |
| `--tenant <tenant-id>` | Select a tenant for providers that explicitly support tenant-scoped sign-in |

**Examples**

```bash
wiqd auth login
wiqd auth login --tenant <tenant-id> --interactive
wiqd auth login --json
```

### wiqd auth logout

Sign out of wiqd services

**Extension:** wiqd (core)

```bash
wiqd auth logout
```

**Examples**

```bash
wiqd auth logout
wiqd auth logout --json
```

### wiqd auth status

Show authentication status

**Extension:** wiqd (core)

```bash
wiqd auth status
```

**Examples**

```bash
wiqd auth status
wiqd auth status --json
```

### wiqd auth token

token

**Extension:** wiqd Core

```bash
wiqd auth token <command>
```

**Examples**

```bash
wiqd auth token
wiqd auth token get
wiqd auth token --help
```

### wiqd auth token get

Interactively obtain and deliberately reveal a delegated Microsoft 365 refresh token for caller-managed CI lifecycle authentication. Requires a local terminal; no project or prior login needed.

**Extension:** wiqd Core

```bash
wiqd auth token get [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--tenant <value>` | Microsoft Entra tenant GUID |
| `--show-token` | Request one terminal disclosure after human confirmation (never JSON or CI) (default: false) |

**Examples**

```bash
wiqd auth token get
wiqd auth token get --tenant <value> --show-token
wiqd auth token get --json
```

## wiqd changelog

Show wiqd release changelog

**Extension:** wiqd (core)

```bash
wiqd changelog [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--version <version>` | Show changelog for a specific version (not with --from/--to) |
| `--from <version>` | Range start, exclusive — releases AFTER this one (not with --version) |
| `--to <version>` | Range end, inclusive (not with --version); defaults to latest |
| `--markdown` | Emit canonical markdown (paste-ready; never ANSI-rendered) |
| `--no-markdown-render` | Disable inline markdown rendering in text output (always raw markdown) |

**Examples**

```bash
wiqd changelog                          # the latest release
wiqd changelog --version <version>      # one specific release
wiqd changelog --from <version>         # everything AFTER that release
```

## wiqd completion

Output a shell tab-completion script (bash, zsh, powershell, fish)

**Extension:** wiqd (core)

```bash
wiqd completion shell
```

**Arguments**

| Argument | Description |
| --- | --- |
| `shell` | Target shell: bash, zsh, powershell, or fish |

**Examples**

```bash
wiqd completion <shell>
wiqd completion <shell> --json
```

## wiqd component

Manage the Work IQ VS Code extension

**Extension:** wiqd (core)

```bash
wiqd component <command>
```

**Examples**

```bash
wiqd component
wiqd component vscode
wiqd component --help
```

### wiqd component vscode

Manage the Work IQ VS Code extension

**Extension:** wiqd (core)

```bash
wiqd component vscode <command>
```

**Examples**

```bash
wiqd component vscode
wiqd component vscode info
wiqd component vscode install
wiqd component vscode uninstall
wiqd component vscode --help
```

### wiqd component vscode info

Report the VS Code extension install location (stable + insiders)

**Extension:** wiqd (core)

```bash
wiqd component vscode info
```

**Examples**

```bash
wiqd component vscode info
wiqd component vscode info --json
```

### wiqd component vscode install

Install the VS Code extension

**Extension:** wiqd (core)

```bash
wiqd component vscode install [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--insiders` | Target VS Code Insiders instead of stable |
| `--force` | Reinstall even if already present |

**Examples**

```bash
wiqd component vscode install
wiqd component vscode install --insiders --force
wiqd component vscode install --json
```

### wiqd component vscode uninstall

Uninstall the VS Code extension

**Extension:** wiqd (core)

```bash
wiqd component vscode uninstall [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--insiders` | Target VS Code Insiders instead of stable |

**Examples**

```bash
wiqd component vscode uninstall
wiqd component vscode uninstall --insiders
wiqd component vscode uninstall --json
```

## wiqd config

Manage wiqd configuration settings

**Extension:** wiqd (core)

```bash
wiqd config <command>
```

**Examples**

```bash
wiqd config
wiqd config flags
wiqd config reset
wiqd config set
wiqd config --help
```

### wiqd config flags

Manage wiqd feature flags

**Extension:** wiqd (core)

```bash
wiqd config flags <command>
```

**Examples**

```bash
wiqd config flags
wiqd config flags list
wiqd config flags --help
```

### wiqd config flags list

List all registered feature flags and their resolved values

**Extension:** wiqd (core)

```bash
wiqd config flags list [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--enabled-only` | Show only boolean flags currently evaluating true (default: false) |

**Examples**

```bash
wiqd config flags list
wiqd config flags list --enabled-only
wiqd config flags list --json
```

### wiqd config flags reset

Clear a persisted feature flag value

**Extension:** wiqd (core)

```bash
wiqd config flags reset name [options]
```

**Arguments**

| Argument | Description |
| --- | --- |
| `name` | Flag name (mutually exclusive with --all) |

**Options**

| Option | Description |
| --- | --- |
| `--all` | Clear all persisted feature flag values (default: false) |

**Examples**

```bash
wiqd config flags reset
wiqd config flags reset --all
wiqd config flags reset [name]
```

### wiqd config flags set

Persist a feature flag value

**Extension:** wiqd (core)

```bash
wiqd config flags set name value
```

**Arguments**

| Argument | Description |
| --- | --- |
| `name` | Flag name |
| `value` | Value to persist (validated against the flag type) |

**Examples**

```bash
wiqd config flags set <name> <value>
wiqd config flags set <name> <value> --json
```

### wiqd config flags show

Show definition and resolved value for a single feature flag

**Extension:** wiqd (core)

```bash
wiqd config flags show name
```

**Arguments**

| Argument | Description |
| --- | --- |
| `name` | Flag name (e.g. my-flag) |

**Examples**

```bash
wiqd config flags show <name>
wiqd config flags show <name> --json
```

### wiqd config reset

Reset all configuration to defaults

**Extension:** wiqd (core)

```bash
wiqd config reset
```

**Examples**

```bash
wiqd config reset
wiqd config reset --json
```

### wiqd config set

Set configuration values

**Extension:** wiqd (core)

```bash
wiqd config set pairs
```

**Arguments**

| Argument | Description |
| --- | --- |
| `pairs` | Key=value pairs to set |

**Examples**

```bash
wiqd config set
wiqd config set [pairs...]
```

## wiqd connector

Discover catalog connectors and create MCP or REST API connectors

**Extension:** wiqd (core)

```bash
wiqd connector <command>
```

**Examples**

```bash
wiqd connector
wiqd connector add
wiqd connector list
wiqd connector show
wiqd connector --help
```

### wiqd connector add

Create a connector for a remote MCP server or Swagger 2.0 REST API through production MCP Platform.

**Extension:** wiqd Core

```bash
wiqd connector add [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--prepare-for-certification` | Prepare a tenant service connector and OAuth credentials through the certification API; does not certify or approve it |
| `--prepareForCertification` | Alias for --prepare-for-certification |
| `--input-file <value>` | Private JSON with displayName, authentication and either serverUrl (MCP, with optional per-connection parameters) or apiDefinition (Swagger 2.0) |
| `--dry-run` | Validate input offline without authentication or creation |

**Examples**

```bash
wiqd connector add --input-file <value>
wiqd connector add --input-file <value> --prepare-for-certification --prepareForCertification
wiqd connector add --input-file <value> --json
```

### wiqd connector list

Discover remote MCP and preview OpenAPI connectors from the Microsoft 365 catalog.

**Extension:** wiqd Core

```bash
wiqd connector list [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--search <value>` | Filter title, connector, description, ID, or reference ID |
| `--auth-type <value>` | Filter by exact connector authorization type |
| `--top <value>` | Maximum number of connectors to return |

**Examples**

```bash
wiqd connector list
wiqd connector list --search <value> --auth-type <value>
wiqd connector list --json
```

### wiqd connector show

Show a canonical catalog agentConnector node.

**Extension:** wiqd Core

```bash
wiqd connector show selector
```

**Arguments**

| Argument | Description |
| --- | --- |
| `selector` | Selector emitted by 'connector list' |

**Examples**

```bash
wiqd connector show
wiqd connector show [selector]
```

## wiqd devui

Launch the local Work IQ DevUI web experience

**Extension:** wiqd (core)

```bash
wiqd devui <command>
```

**Examples**

```bash
wiqd devui
wiqd devui ask
wiqd devui --help
```

### wiqd devui ask

Ask an agent and watch the turn run live in the local Work IQ DevUI (deep-linked + auto-sent).

**Extension:** Work IQ DevUI

```bash
wiqd devui ask [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-q, --query <value>` | Prompt to send to the agent |
| `--agent <value>` | Agent id or name to target (deep-link) |
| `--transport <value>` | Connection transport: direct (A2A cloud) \| cli (choices: "direct", "cli", default: "direct") |
| `--port <value>` | Loopback port to serve DevUI on (default: 7317) |
| `--no-open` | Do not open a browser; print the URL instead |

**Examples**

```bash
wiqd devui ask --query <value>
wiqd devui ask --query <value> --agent <value> --transport direct
wiqd devui ask --query <value> --json
```

### wiqd devui config

Configure DevUI to mint access tokens with your own Entra app registration (skip the workiq CLI). Running start afterwards forces an initial sign-in.

**Extension:** Work IQ DevUI

```bash
wiqd devui config [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--client-id <value>` | Your Entra public-client app id used to mint the WorkIQ access token |
| `--tenant <value>` | Tenant id or domain to sign in against (default: organizations) |
| `--clear` | Clear the client id and fall back to the workiq CLI |

**Examples**

```bash
wiqd devui config
wiqd devui config --client-id <value> --tenant <value>
wiqd devui config --json
```

### wiqd devui start

Start (or reuse) the local Work IQ DevUI and open it in the browser.

**Extension:** Work IQ DevUI

```bash
wiqd devui start [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--agent <value>` | Agent id or name to preselect (deep-link) |
| `--transport <value>` | Connection transport: direct (A2A cloud) \| cli (choices: "direct", "cli", default: "direct") |
| `--port <value>` | Loopback port to serve DevUI on (default: 7317) |
| `-q, --query <value>` | Prompt to prefill in the GUI |
| `--no-send` | With --query, prefill the composer without auto-sending |
| `--no-open` | Do not open a browser; print the URL instead |
| `--no-window` | Never open a separate console window (Windows); run the server headless |

**Examples**

```bash
wiqd devui start
wiqd devui start --agent <value> --transport direct
wiqd devui start --json
```

### wiqd devui stop

Stop the running local Work IQ DevUI (release its server and the install-directory lock).

**Extension:** Work IQ DevUI

```bash
wiqd devui stop [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--port <value>` | Loopback port the DevUI is served on (default: 7317) |

**Examples**

```bash
wiqd devui stop
wiqd devui stop --port <value>
wiqd devui stop --json
```

## wiqd diagnostics

Collect local diagnostics without changing the installation

**Extension:** wiqd (core)

```bash
wiqd diagnostics <command>
```

**Examples**

```bash
wiqd diagnostics
wiqd diagnostics collect
wiqd diagnostics --help
```

### wiqd diagnostics collect

Write a private, read-only diagnostic evidence archive

**Extension:** wiqd (core)

```bash
wiqd diagnostics collect [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--output <archive.json.gz>` | New local gzip JSON archive (existing parent required) |
| `--log <file>` | Existing structured JSON-lines log (repeat up to four times) (default: []) |

**Examples**

```bash
wiqd diagnostics collect --output <archive.json.gz>
wiqd diagnostics collect --output <archive.json.gz> --log <file>
wiqd diagnostics collect --output <archive.json.gz> --json
```

## wiqd doctor

Check environment health (Node.js, extensions, auth)

**Extension:** wiqd (core)

```bash
wiqd doctor
```

**Examples**

```bash
wiqd doctor
wiqd doctor --json
```

## wiqd eula

Accept or report WIQD and downstream-tool End User License Agreements (EULAs)

**Extension:** wiqd (core)

```bash
wiqd eula <command>
```

**Examples**

```bash
wiqd eula
wiqd eula accept
wiqd eula status
wiqd eula --help
```

### wiqd eula accept

Accept one tool’s EULA through the human-confirmed acceptance path

**Extension:** wiqd (core)

```bash
wiqd eula accept tool [options]
```

**Arguments**

| Argument | Description |
| --- | --- |
| `tool` | The EULA-gated tool to accept (run `wiqd eula status` to list them) |

**Options**

| Option | Description |
| --- | --- |
| `--yes` | Explicitly accept current terms without prompting, including in CI. Supports WIQD and manifest-opted-in downstream tools; mock refused. |
| `--consent <phrase>` | A non-TTY phrase matching the complete affirmative template for the named EULA, exact URL, and current version when surfaced. No default or additional language; TTY use, CI, and --mock are refused. |

**Examples**

```bash
wiqd eula accept wiqd --yes --json
# Work IQ terms are separate from WIQD. Obtain agreement-specific authorization before invocation.
# CI: the job owner must review the terms and explicitly authorize the exact acceptance step before queuing.
# Accepted product/legal scope does not establish release readiness or authorize an individual acceptance.
wiqd eula accept workiq --yes --json
# Exit 0 and acceptanceCommandCompleted: true confirm only native-command completion, not verified acceptance.
# Before dependent work, separately run status and require a matching Work IQ row reporting accepted:
wiqd eula status --json
# Missing, unresolved or unaccepted Work IQ status stops dependent work; do not automatically retry acceptance.
# Full CI procedure: https://microsoft.github.io/wiqd/getting-started/ci-cd-pipelines/#work-iq-explicit-acceptance
wiqd eula accept <tool>
wiqd eula accept <tool> --consent "<complete human affirmation>"
```

### wiqd eula status

Report EULA-acceptance state for all EULA-gated tools

**Extension:** wiqd (core)

```bash
wiqd eula status
```

**Examples**

```bash
wiqd eula status
wiqd eula status --json
```

## wiqd exec

Run an extension-managed CLI (e.g. workiq) with args forwarded verbatim (use `-- <flags>` to forward flags that collide with wiqd globals)

**Extension:** wiqd (core)

```bash
wiqd exec cli args
```

**Arguments**

| Argument | Description |
| --- | --- |
| `cli` | Name of the managed CLI to run (e.g. workiq) |
| `args` | Arguments forwarded to the CLI unchanged |

**Examples**

```bash
wiqd exec <cli> --help
wiqd exec <cli> <subcommand> [args...]
wiqd exec <cli> <subcommand> -- --json   # forward a flag that collides with a wiqd global
```

## wiqd ext

Manage installed wiqd extensions

**Extension:** wiqd (core)

```bash
wiqd ext <command>
```

**Examples**

```bash
wiqd ext
wiqd ext add
wiqd ext --help
```

### wiqd ext add

Activate an installed extension (registers it in ~/.wiqd/extensions.json)

**Extension:** wiqd (core)

```bash
wiqd ext add id
```

**Arguments**

| Argument | Description |
| --- | --- |
| `id` | Extension manifest ID or npm package name |

**Examples**

```bash
wiqd ext add <id>
wiqd ext add <id> --json
```

### wiqd ext list

List discovered and registered extensions

**Extension:** wiqd (core)

```bash
wiqd ext list
```

**Examples**

```bash
wiqd ext list
wiqd ext list --json
```

### wiqd ext remove

Deactivate an extension (removes it from ~/.wiqd/extensions.json)

**Extension:** wiqd (core)

```bash
wiqd ext remove id
```

**Arguments**

| Argument | Description |
| --- | --- |
| `id` | Extension manifest ID or npm package name |

**Examples**

```bash
wiqd ext remove <id>
wiqd ext remove <id> --json
```

### wiqd ext show

Show extension details

**Extension:** wiqd (core)

```bash
wiqd ext show id
```

**Arguments**

| Argument | Description |
| --- | --- |
| `id` | Extension ID |

**Examples**

```bash
wiqd ext show <id>
wiqd ext show <id> --json
```

## wiqd feedback

List and submit feedback about wiqd

**Extension:** wiqd (core)

```bash
wiqd feedback <command>
```

**Examples**

```bash
wiqd feedback
wiqd feedback list
wiqd feedback submit
wiqd feedback --help
```

### wiqd feedback list

List feedback you submitted through wiqd.

**Extension:** GitHub

```bash
wiqd feedback list [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-n, --top <value>` | Number of items to show |
| `--status <value>` | Filter by status (open, closed, all) |

**Examples**

```bash
wiqd feedback list
wiqd feedback list --top <value> --status <value>
wiqd feedback list --json
```

### wiqd feedback submit

Submit feedback about wiqd as a GitHub issue.

**Extension:** GitHub

```bash
wiqd feedback submit [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--type <value>` | Feedback type (bug, feature, improvement, question, docs, performance). Security issues: see SECURITY.md instead. |
| `--title <value>` | Feedback title |
| `--description <value>` | Feedback description |
| `--sentiment <value>` | Feedback sentiment (positive, negative) |
| `--no-context` | Omit auto-collected environment context |
| `--dry-run` | Show what would be submitted |
| `--yes` | Confirm the configured destination and disclosure without prompting (required for JSON or non-interactive submission) |

**Examples**

```bash
wiqd feedback submit
wiqd feedback submit --type <value> --title <value>
wiqd feedback submit --json
```

## wiqd marketplace

Install the public WIQD plugin or OpenCode skill through supported host integrations.

**Extension:** wiqd (core)

```bash
wiqd marketplace <command>
```

**Examples**

```bash
wiqd marketplace
wiqd marketplace setup
wiqd marketplace --help
```

### wiqd marketplace setup

Set up the public WIQD plugin or OpenCode wiqd skill from microsoft/wiqd, or keep a supported existing installation. This does not configure your complete WIQD environment.

**Extension:** wiqd Core

```bash
wiqd marketplace setup [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--host <value>` | Select one supported host: copilot, claude, codex, opencode, or antigravity (default: detect all). Codex requires an existing CODEX_HOME profile. |
| `--marketplace <value>` | Public acquisition source (default and only accepted value: microsoft/wiqd) |
| `--dry-run` | Inspect host state and report planned actions without downloading or changing content (default: false) |

**Examples**

```bash
wiqd marketplace setup
wiqd marketplace setup --host <value> --marketplace <value>
wiqd marketplace setup --json
```

## wiqd plugin

Build, validate, package, and publish standalone plugins (agent + skills + connector)

**Extension:** wiqd (core)

```bash
wiqd plugin <command>
```

**Examples**

```bash
wiqd plugin
wiqd plugin add
wiqd plugin --help
```

### wiqd plugin add

add

**Extension:** wiqd Core

```bash
wiqd plugin add <command>
```

**Examples**

```bash
wiqd plugin add
wiqd plugin add agent
wiqd plugin add --help
```

### wiqd plugin add agent

Compose one declarative agent into an existing plugin without replacing plugin-owned files.

**Extension:** wiqd Core

```bash
wiqd plugin add agent [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-t, --template <value>` | Agent template from 'wiqd plugin list templates' (choices: "declarative-agent", default: "declarative-agent") |
| `-n, --name <value>` | Embedded agent name (defaults to the plugin name) |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin add agent
wiqd plugin add agent --template declarative-agent --name <value>
wiqd plugin add agent --json
```

### wiqd plugin add collaborator

Add and read-back verify one M365 plugin title co-owner.

**Extension:** wiqd Core

```bash
wiqd plugin add collaborator [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--email <value>` | One directory email or UPN |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin add collaborator --email <value>
wiqd plugin add collaborator --email <value> --env <value> --path <value>
wiqd plugin add collaborator --email <value> --json
```

### wiqd plugin add connector

Add a catalog connector (--selector), a remote MCP connector, or an OpenAPI custom connector to the plugin manifest.

**Extension:** wiqd Core

```bash
wiqd plugin add connector [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--selector <value>` | Catalog connector selector emitted by 'wiqd connector list' (replaces the manual connector options) |
| `-n, --name <value>` | Connector display name (required unless --selector) |
| `--description <value>` | Connector description (required unless --selector) |
| `--kind <value>` | Connector kind (choices: "remote-mcp", "openapi", default: "remote-mcp") |
| `--url <value>` | Remote MCP server https:// URL (required for remote-mcp) |
| `--tool-description <value>` | Existing tool-description file, relative to appPackage/ |
| `--auth-type <value>` | Remote MCP authorization type (omission with a reference uses ConnectionVault, which needs manifest 1.31+ or devPreview; otherwise none) (choices: "none", "oauth", "api-key", "dcr") |
| `--auth-reference-id <value>` | Existing connector reference (ConnectionVault when auth-type is omitted; manifest 1.31+ or devPreview), explicit MCP credential reference, or OpenAPI logical name |
| `--dev-preview` | Explicitly move the manifest to devPreview for OpenAPI or inferred remote MCP ConnectionVault |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin add connector --name "Contoso Tools" --description "MCP toolbelt" --url https://tools.contoso.com/mcp
wiqd plugin add connector --kind openapi --name "Contoso Kusto" --description "Existing custom connector" --auth-reference-id shared_kusto --dev-preview
wiqd plugin add connector --kind openapi --name "Contoso Kusto" --description "Existing custom connector" --auth-reference-id shared_kusto --dev-preview --json
```

### wiqd plugin add environment

Copy an existing plugin environment to a new name.

**Extension:** wiqd Core

```bash
wiqd plugin add environment [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--name <value>` | New environment name |
| `--from <value>` | Source environment (default: "local") |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin add environment --name <value>
wiqd plugin add environment --name <value> --from <value> --folder <value>
wiqd plugin add environment --name <value> --json
```

### wiqd plugin add market-listing

Save .validate/listing.json with approved publishing-only details. Replaces the whole listing; use 'wiqd plugin preview market-listing' afterward for HTML confirmation. Does not validate or publish.

**Extension:** Validation & LSP

```bash
wiqd plugin add market-listing [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--agent-folder <value>` | Agent project or ZIP-only folder; output is .validate/listing.json |
| `--package-file <value>` | Exact final ZIP; otherwise require one ZIP in appPackage/build or the ZIP-only folder |
| `--language <value>` | Package default locale only (default package locale or en-US) |
| `--app-name <value>` | Approved Marketplace title (default manifest name.short) |
| `--developer-name <value>` | Approved developer name (default manifest developer.name) |
| `--offer-type <value>` | Offer type (default microsoft-365); shown in the complete HTML review without a separate collection question (choices: "microsoft-365", "other") |
| `--short-description <value>` | Approved short description as plain text (default package value) |
| `--full-description <value>` | Approved full description as plain text (default package value) |
| `--privacy-policy-url <value>` | Approved privacy policy URL (default package value) |
| `--terms-of-use-url <value>` | Approved terms URL (default package value) |
| `--support-document-link <value>` | Approved public HTTPS support documentation URL |
| `--screenshots <value>` | Comma-separated local PNG paths, 1–20; omission records incomplete coverage |
| `--video-url <value>` | Optional approved YouTube/Vimeo HTTPS product-video URL. Recommend 60-90 seconds for value/demo guidance, not a duration cap. Native validation owns the host check. |
| `--categories <value>` | 1-3 comma-separated Partner Center categories: Accounting + finance, Collaboration, Content management, CRM, Data + analytics, File managers, IT/admin, Legal + HR, Maps, News + weather, Productivity, Project management, Reference, Sales + marketing, Site Design, Social, Training & Tutorial, Utilities + tools, Workflow & Process Management |
| `--industries <value>` | Up to 2 comma-separated industries, or none: Agriculture, Distribution, Education, Finance, Government, Healthcare, Manufacturing, Professional Services, Retail, Sustainability |
| `--requires-associated-service-purchase <value>` | Confirmed associated service or additional in-app purchases requirement; publishing only (choices: "true", "false") |
| `--use-standard-contract <value>` | true selects Microsoft's Standard Contract EULA at https://go.microsoft.com/fwlink/?linkid=2041178; conflicts with a different explicit terms URL (choices: "true", "false") |
| `--search-terms <value>` | Up to 3 distinct comma-separated complementary Marketplace search keywords; omitted means none |
| `--test-instructions <value>` | Private certification instructions as plain text, without credentials; required unless a PDF is supplied; publishing only |
| `--test-instructions-file <value>` | Local certification PDF, at most 5 MiB; copied and linked in the preview, never evaluated by validation |
| `--offer-id <value>` | Internal Partner Center lookup ID; lowercase letters, digits, dashes or underscores, max 50, not ending -preview; default generated from app name and app ID |
| `--offer-alias <value>` | Internal Partner Center lookup alias, not public display copy; default approved app name |
| `--availability-date <value>` | Publishing-only UTC date YYYY-MM-DD; omit to store null (publish when ready), without scheduling publication |
| `--publish-markets <value>` | worldwide (default), or distinct comma-separated two-letter country/region codes to include, e.g. US,CA; confirmed through natural-language collection |
| `--exclude-markets <value>` | Distinct comma-separated two-letter country/region codes excluded from worldwide; cannot combine with --publish-markets |

**Examples**

```bash
wiqd plugin add market-listing --agent-folder <value> --categories <value> --industries <value> --requires-associated-service-purchase true
wiqd plugin add market-listing --agent-folder <value> --categories <value> --industries <value> --requires-associated-service-purchase true --package-file <value> --language <value>
wiqd plugin add market-listing --agent-folder <value> --categories <value> --industries <value> --requires-associated-service-purchase true --json
```

### wiqd plugin add skill

Scaffold a SKILL.md skill folder and register it in the plugin manifest.

**Extension:** wiqd Core

```bash
wiqd plugin add skill [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-n, --name <value>` | Skill display name |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin add skill --name <value>
wiqd plugin add skill --name <value> --folder <value>
wiqd plugin add skill --name <value> --json
```

### wiqd plugin ask

Send a message directly to a declarative agent component.

**Extension:** Work IQ

```bash
wiqd plugin ask [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--component <value>` | Plugin component to invoke (currently: agent) (choices: "agent") |
| `-q, --query <value>` | Message to send to the agent |
| `--agent-id <value>` | Agent ID |
| `--agent-name <value>` | Agent name |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Project path |
| `--devui` | Proxy the ask through the local Work IQ DevUI (A2A) so the call is captured and inspectable there; falls back to a direct ask if DevUI isn't running. |
| `--developer` | Include Work IQ developer execution metadata; may contain sensitive diagnostics |

**Examples**

```bash
wiqd plugin ask --component agent --query <value>
wiqd plugin ask --component agent --query <value> --agent-id <value> --agent-name <value>
wiqd plugin ask --component agent --query <value> --json
```

### wiqd plugin create

Scaffold a new, empty standalone plugin project from the built-in blank app template.

**Extension:** wiqd Core

```bash
wiqd plugin create [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-n, --name <value>` | Plugin project name |
| `-o, --output <value>` | Output directory (defaults to CWD) |
| `--force` | Re-scaffold over a non-empty destination, discarding what is there now |

**Examples**

```bash
wiqd plugin create --name <value>
wiqd plugin create --name <value> --output <value> --force
wiqd plugin create --name <value> --json
```

### wiqd plugin delete

Delete a plugin's provisioned cloud resources. Either by env (project-based) or by --title-id (works for any plugin you can administer, no local project required). Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`.

**Extension:** wiqd Core

**Aliases:** `uninstall`

```bash
wiqd plugin delete [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-e, --env <value>` | Environment to delete (ignored when --title-id is set) (default: "local") |
| `--path <value>` | Plugin project path (ignored when --title-id is set) |
| `--title-id <value>` | Title ID of the plugin to delete (e.g. T_xxx or T_xxx.declarativeAgent). When set, deletes via title-id mode and skips project/env checks. |
| `--keep-env-file` | Keep the local env file after deletion (project mode only) |
| `--yes` | Skip confirmation prompt |

**Examples**

```bash
wiqd plugin delete
wiqd plugin delete --env <value> --path <value>
wiqd plugin delete --json
```

### wiqd plugin eval

Evaluate installed Plugin skills and connectors through Copilot mainline. Requires a target-capable Eval CLI build (v2 preview).

**Extension:** Copilot Eval

```bash
wiqd plugin eval [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--env <value>` | Evaluation environment (default: "local") |
| `--path <value>` | Evaluation workspace path (defaults to CWD) |
| `-c, --config <value>` | Plugin eval document path (default: "evals/plugin-evals.json") |
| `-o, --output <value>` | Result path relative to --path (default: ".evals/results.json") |
| `--concurrency <value>` | Optional concurrent scenario override (1-5) |
| `--threshold <value>` | Minimum pass-rate (0-1) to succeed |
| `--account <value>` | Optional email/UPN selecting the Eval CLI's cached MSAL account |
| `--judge-backend <value>` | LLM-as-judge backend (choices: "github-copilot", "azure", default: "github-copilot") |
| `--eval-log-level <value>` | runevals log verbosity (choices: "debug", "info", "warning", "error", default: "debug") |

**Examples**

```bash
wiqd plugin eval
wiqd plugin eval --env <value> --path <value>
wiqd plugin eval --json
```

### wiqd plugin export

Export a plugin project to Open Plugin (or Claude/Cursor) format.

**Extension:** wiqd Core

```bash
wiqd plugin export [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-p, --path <value>` | Plugin project path (defaults to CWD) |
| `-o, --output <value>` | Output Open Plugin directory (defaults to <path>/export/<format>) |
| `--format <value>` | Export format (choices: "open-plugin", "claude-plugin", "cursor-plugin", default: "open-plugin") |

**Examples**

```bash
wiqd plugin export
wiqd plugin export --path <value> --output <value>
wiqd plugin export --json
```

### wiqd plugin get

Get plugin resources.

**Extension:** Validation & LSP

```bash
wiqd plugin get <command>
```

**Examples**

```bash
wiqd plugin get
wiqd plugin get market-listing
wiqd plugin get --help
```

### wiqd plugin get market-listing

Read .validate/listing.json and check any supported schema, including 1.0. Missing files return 404; invalid listings fail explicitly. No policy or media checks.

**Extension:** Validation & LSP

```bash
wiqd plugin get market-listing [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--agent-folder <value>` | Agent project or ZIP-only folder containing .validate/listing.json |
| `--listing-file <value>` | Explicit listing JSON to read instead of .validate/listing.json |

**Examples**

```bash
wiqd plugin get market-listing --agent-folder <value>
wiqd plugin get market-listing --agent-folder <value> --listing-file <value>
wiqd plugin get market-listing --agent-folder <value> --json
```

### wiqd plugin import

Import an Open Plugin (or Claude/Cursor plugin) as a new plugin project.

**Extension:** wiqd Core

```bash
wiqd plugin import [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-p, --path <value>` | Source Open Plugin directory |
| `-o, --output <value>` | Destination project directory (defaults to ./<plugin-name>) |
| `--privacy-url <value>` | Privacy statement URL (required unless the source carries the round-trip block) |
| `--terms-url <value>` | Terms-of-use URL (required unless the source carries the round-trip block) |
| `--website-url <value>` | Website URL (falls back to plugin.json homepage/author URL) |
| `--app-id <value>` | Teams/M365 app id (UUID) to stamp |
| `--default-auth-type <value>` | Default plugin auth type (default: Auto) (choices: "Auto", "None", "OAuthPluginVault", "ApiKeyPluginVault") |
| `--package-name <value>` | Reverse-DNS package name |

**Examples**

```bash
wiqd plugin import --path <value>
wiqd plugin import --path <value> --output <value> --privacy-url <value>
wiqd plugin import --path <value> --json
```

### wiqd plugin list

List standalone plugin projects under a directory.

**Extension:** wiqd Core

```bash
wiqd plugin list [options] <command>
```

**Options**

| Option | Description |
| --- | --- |
| `-n, --name <value>` | Filter by plugin name substring |
| `--top <value>` | Limit the number of results |
| `--root <value>` | Root directory to scan (defaults to CWD) |

**Examples**

```bash
wiqd plugin list
wiqd plugin list --name <value> --top <value>
wiqd plugin list --help
```

### wiqd plugin list collaborators

List verified co-owners for the selected M365 plugin title, including standalone plugins.

**Extension:** wiqd Core

```bash
wiqd plugin list collaborators [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin list collaborators
wiqd plugin list collaborators --env <value> --path <value>
wiqd plugin list collaborators --json
```

### wiqd plugin list environments

List environments from the lifecycle-configured environment folder.

**Extension:** wiqd Core

```bash
wiqd plugin list environments [options]
```

**Options**

| Option | Description |
| --- | --- |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin list environments
wiqd plugin list environments --folder <value>
wiqd plugin list environments --json
```

### wiqd plugin list templates

List supported templates for 'wiqd plugin add agent'.

**Extension:** wiqd Core

```bash
wiqd plugin list templates
```

**Examples**

```bash
wiqd plugin list templates
wiqd plugin list templates --json
```

### wiqd plugin package

Package the plugin into a .zip. Use --offline for a local-only preview connector/skill package without provisioning or server validation.

**Extension:** wiqd Core

```bash
wiqd plugin package [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--prepare-for-certification` | Emit primary references without the tenant suffix and .validation.zip references with the full returned ID; both output paths must be new |
| `--prepareForCertification` | Alias for --prepare-for-certification |
| `--offline` | Build a local-only connector/skill ZIP (devPreview or manifest 1.31+); automatically persist a local package ID without provisioning (default: false) |
| `--env <value>` | Environment to resolve variables from; output label only with --offline (default: "local") |
| `--output <value>` | Output path for the zip package |
| `--include-file <value>` | Include one regular project file unchanged at the ZIP root |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin package
wiqd plugin package --env <value> --output <value>
wiqd plugin package --json
```

### wiqd plugin preview

Preview plugin resources.

**Extension:** Validation & LSP

```bash
wiqd plugin preview <command>
```

**Examples**

```bash
wiqd plugin preview
wiqd plugin preview market-listing
wiqd plugin preview --help
```

### wiqd plugin preview market-listing

Generate a read-only HTML review of an existing valid listing and its local media. Supports legacy listings without recollection; no package, AI or validation execution.

**Extension:** Validation & LSP

```bash
wiqd plugin preview market-listing [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--agent-folder <value>` | Workspace for .validate/reviews; defaults to reading its .validate/listing.json |
| `--listing-file <value>` | Explicit existing listing JSON to review without modifying it or its assets |
| `--verify-preview <value>` | Check current listing and media against this exact previously displayed previewPath instead of creating a new HTML review |

**Examples**

```bash
wiqd plugin preview market-listing --agent-folder <value>
wiqd plugin preview market-listing --agent-folder <value> --listing-file <value> --verify-preview <value>
wiqd plugin preview market-listing --agent-folder <value> --json
```

### wiqd plugin provision

Provision a plugin to an environment after validating bundled DA skill and Worker references. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`.

**Extension:** wiqd Core

```bash
wiqd plugin provision [options] <command>
```

**Options**

| Option | Description |
| --- | --- |
| `-e, --env <value>` | Target environment (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin provision
wiqd plugin provision --env <value> --path <value>
wiqd plugin provision --help
```

### wiqd plugin provision package

Prepare or personally sideload a final DA, original connector package or supported MCP test host.

**Extension:** wiqd Core

```bash
wiqd plugin provision package [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--package-file <value>` | Final DA or connector package ZIP |
| `--output <value>` | Private preparation directory |
| `--packaged-da` | Use the declared DA from the unchanged ZIP, including when a root connector is also present |
| `--original-connector` | Personally install the original root tool connector package unchanged; do not generate a DA host |
| `--connector-auth-type <value>` | Explicit anonymous selection only for omitted connector authorization (choices: "None") |
| `--dry-run` | Prepare locally without installation; no authentication unless --inspect-identity is supplied |
| `--reconcile` | Read retained sideload status without another upload |
| `--preparation-sha256 <value>` | Require the exact preparation-record hash |
| `--inspect-identity` | With --dry-run, check the signed-in Core account for a prepared DA and return an identity binding |
| `--expected-identity <value>` | Require the account and tenant bound to this DA preparation by --inspect-identity |
| `--expected-tenant <value>` | Require the currently signed-in tenant |
| `--expected-account <value>` | Require the currently signed-in account |
| `--install-if-missing <value>` | With --original-connector, check current Cowork absence and allow one personal upload for this live validation run UUID |
| `--previous-acquisition <value>` | With --install-if-missing, also require the previously reused T_ acquisition ID to be absent in both catalog views |

**Examples**

```bash
wiqd plugin provision package --package-file <value> --output <value>
wiqd plugin provision package --package-file <value> --output <value> --connector-auth-type None --preparation-sha256 <value>
wiqd plugin provision package --package-file <value> --output <value> --json
```

### wiqd plugin publish

Submit a provisioned plugin or final ZIP to the tenant organization app catalog for administrator approval. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`.

**Extension:** wiqd Core

```bash
wiqd plugin publish [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--env <value>` | Environment to publish (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |
| `--manifest <value>` | Contained app manifest file override |
| `--package-file <value>` | Existing final ZIP, without a source project; conflicts with --path, --manifest and explicit --env |
| `--dry-run` | Run the validation pipeline and report readiness without submitting (default: false) |
| `--no-runtime` | Skip Phase 3 (agent response sampling) and Phase 4 (browser) in dry-run mode |
| `--no-network` | Skip Phase 2 (URL reachability) in dry-run mode |
| `--browser` | Opt in to Phase 4 headless-browser checks (requires Playwright; bundled tabs only) (default: false) |
| `--prompts <value>` | Path to a YAML file overriding the 5 canonical Phase 3 prompts |
| `--artifacts <value>` | Restrict report artifacts (choices: "md", "html", "json", "all", default: "all") |

**Examples**

```bash
wiqd plugin publish
wiqd plugin publish --env <value> --path <value>
wiqd plugin publish --json
```

### wiqd plugin remove

Remove plugin access.

**Extension:** wiqd Core

```bash
wiqd plugin remove <command>
```

**Examples**

```bash
wiqd plugin remove
wiqd plugin remove access
wiqd plugin remove --help
```

### wiqd plugin remove access

Remove plugin usage or existing shared-access grants. This is not title co-owner removal.

**Extension:** wiqd Core

```bash
wiqd plugin remove access [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--users <value>` | Comma-separated usage recipients to revoke |
| `--owners <value>` | Comma-separated existing shared-access owners to revoke |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin remove access
wiqd plugin remove access --users <value> --owners <value>
wiqd plugin remove access --json
```

### wiqd plugin repair

Apply supported AI fixes to the validated inputs. In a direct terminal, use --review to confirm the proposed edits first. Copilot chat keeps its approval flow.

**Extension:** Validation & LSP

```bash
wiqd plugin repair [options] <command>
```

**Options**

| Option | Description |
| --- | --- |
| `--mode <value>` | Required. Exact validation scope; no default. (choices: "source", "package", "marketplace") |
| `--validation-report <value>` | Required. Exact completed validation JSON. Standalone repair needs a locally bound plugin validate --json result. |
| `--ai-mode <value>` | Terminal proposals: auto (default) or copilot sends bounded field context to Copilot immediately. Off makes no model call. (choices: "auto", "copilot", "off") |
| `--review` | Direct terminal only: inspect proposed edits and choose whether to apply them. Without this flag, supported edits are applied automatically. |
| `--package-output <value>` | Package: export a new ZIP; omit for guarded replacement of the confirmed original. Required for ZIP-changing Marketplace repairs only. |
| `--path <value>` | Bound source project or confirmed source-backed build project. |
| `--env <value>` | Bound source environment or confirmed build environment. |
| `--listing-file <value>` | Confirmed working Marketplace listing, not a retained report copy. |

**Examples**

```bash
wiqd plugin repair --mode source --validation-report <value>
wiqd plugin repair --mode source --validation-report <value> --ai-mode auto --package-output <value>
wiqd plugin repair --help
```

### wiqd plugin repair package

Apply explicit hash-bound replacements to a new ZIP without a source project. Preserves the original; does not validate or publish.

**Extension:** Validation & LSP

```bash
wiqd plugin repair package [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--package-file <value>` | Original final ZIP |
| `--changes-file <value>` | JSON with packageSha256 and replacements [{path,contentPath}] |
| `--output <value>` | Previously absent output ZIP path |

**Examples**

```bash
wiqd plugin repair package --package-file <value> --changes-file <value> --output <value>
wiqd plugin repair package --package-file <value> --changes-file <value> --output <value> --json
```

### wiqd plugin reset

Reset plugin state.

**Extension:** wiqd Core

```bash
wiqd plugin reset <command>
```

**Examples**

```bash
wiqd plugin reset
wiqd plugin reset environment
wiqd plugin reset --help
```

### wiqd plugin reset environment

Reset a plugin environment and its optional .user sidecar.

**Extension:** wiqd Core

```bash
wiqd plugin reset environment [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--env <value>` | Environment to reset |
| `-f, --folder <value>` | Plugin project folder (defaults to CWD) |

**Examples**

```bash
wiqd plugin reset environment --env <value>
wiqd plugin reset environment --env <value> --folder <value>
wiqd plugin reset environment --env <value> --json
```

### wiqd plugin share

Share a plugin with users or the entire tenant. Requires Microsoft 365 sign-in; use `wiqd auth login --interactive`.

**Extension:** wiqd Core

```bash
wiqd plugin share [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--scope <value>` | Share scope: 'users' or 'tenant' (choices: "users", "tenant", default: "users") |
| `--email <value>` | Comma-separated email addresses |
| `--env <value>` | Target environment (default: "local") |
| `--path <value>` | Plugin project path (defaults to CWD) |

**Examples**

```bash
wiqd plugin share
wiqd plugin share --scope users --email <value>
wiqd plugin share --json
```

### wiqd plugin show

Show complete offline details for a local plugin and its optional embedded agent.

**Extension:** wiqd Core

```bash
wiqd plugin show [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Plugin project path (defaults to CWD) |
| `-n, --name <value>` | Plugin name to locate under CWD (exact match) |
| `--env <value>` | Filter environments shown |

**Examples**

```bash
wiqd plugin show
wiqd plugin show --path <value> --name <value>
wiqd plugin show --json
```

### wiqd plugin validate

Validate plugin source offline, a final package with TDP (default), or package and Marketplace readiness. Package/Marketplace upload the ZIP and may require Core sign-in.

**Extension:** Validation & LSP

```bash
wiqd plugin validate [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--mode <value>` | source (offline project), package (default; uploads ZIP), or marketplace (package and policy checks) (default: "package") |
| `--path <value>` | Project root for package discovery (defaults to CWD) |
| `--env <value>` | Project environment context; does not select a marketplace package (default: "local") |
| `--package-file <value>` | Exact ZIP to audit, relative to CWD; otherwise require one appPackage/build/*.zip |
| `--listing-file <value>` | Package-bound AppSource listing evidence JSON |
| `--browser-path <value>` | Absolute local Edge, Chrome or Chromium executable for this Marketplace invocation; no automatic fallback or AI replay |
| `--ai-mode <value>` | StoreOps AI evidence mode (default auto; off still permits deterministic network checks) (choices: "auto", "copilot", "off") |
| `--ai-timeout <value>` | Planner and independent audit acquisition/AI budgets in seconds, 1–1200 each (default 240); collection is separately bounded |
| `--ai-evidence-file <value>` | Request-bound AI evidence JSON; requires --ai-mode off |
| `--agent-id <value>` | Exact deployed target for automatic read-only functional collection; up to 12 scenarios, default 180 seconds total (marketplace only) |
| `--functional-timeout <value>` | Overall functional collection budget in seconds, 1–900 (default 180); requires --agent-id and marketplace |
| `--functional-request-timeout <value>` | Per-request collection timeout in seconds, 1–900 (default 60); requires --agent-id and marketplace, bounded by the overall budget |
| `--connector-plan-file <value>` | Use a reviewed, package-bound read-only operation and concrete public or synthetic-fixture inputs; requires --agent-id and marketplace |
| `--cowork-test-file <value>` | Explicit package-bound reviewed Cowork diagnostic; default connectors disabled, approvals denied, not an enforced read-only sandbox (marketplace only) |
| `--cowork-evidence-file <value>` | Replay protected Cowork diagnostic evidence without target calls (marketplace only) |
| `--connector-inventory-file <value>` | Include a package-bound operation-name inventory in the Marketplace report; does not select or run tools |
| `--cowork-transcript-file <value>` | Local native transcript for metadata page counts or a public MCP lookup; requires Cowork evidence replay and --ai-mode off |
| `--cowork-assessment-file <value>` | Bound independent current-host per-tool judgments; requires Cowork evidence replay and --ai-mode off |
| `--connector-scenario <value>` | Approve one bounded public-example read-only connector test using existing access; requires --agent-id and marketplace, never signs in or modifies data (choices: "public-example") |
| `--functional-batch` | Collect independent conversational questions in one shared structured request; requires --agent-id and marketplace, with no retry or fallback |
| `--functional-batch-allow-duplicate-json` | Allow two identical complete batch JSON documents, preserving raw evidence and marking normalization; requires --functional-batch (default off) |
| `--functional-evidence-file <value>` | Replay package-bound observations without target calls; mutually exclusive with --agent-id |
| `--repair-context <value>` | Explicit previous report/hash, original modes and authorized changes JSON for cumulative repair history (Marketplace required) |
| `--autofix-telemetry` | Telemetry-only marker for authorized Auto Fix revalidation; does not apply repairs |

**Examples**

```bash
wiqd plugin validate
wiqd plugin validate --mode <value> --path <value>
wiqd plugin validate --json
```

## wiqd policy

Work IQ maker-policy operations

**Extension:** wiqd (core)

```bash
wiqd policy <command>
```

**Examples**

```bash
wiqd policy
wiqd policy publish
wiqd policy --help
```

### wiqd policy publish

Publish Work IQ policy for an existing title through the native SDK. Requires a compatible SDK and prior Microsoft 365 sign-in.

**Extension:** wiqd Core

```bash
wiqd policy publish [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--title-id <value>` | Explicit existing MOS title ID |
| `--file <value>` | Policy JSON file validated and captured by the native SDK |
| `--caller-id <value>` | Explicit runtime App ID used for Work IQ policy binding |

**Examples**

```bash
wiqd policy publish --title-id <value> --file <value> --caller-id <value>
wiqd policy publish --title-id <value> --file <value> --caller-id <value> --json
```

## wiqd publish

Publish prepared packages to a registry or marketplace

**Extension:** wiqd (core)

```bash
wiqd publish <command>
```

**Examples**

```bash
wiqd publish
wiqd publish pc
wiqd publish --help
```

### wiqd publish pc

Run the real preflight, Draft preparation, and submission flow in order. Requires --interactive with separate typed submission authorization, or --authorize-submit for unattended submission; Draft confirmation is supplied internally to the composed preparation stage.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc [options] <command>
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Listing file used for binding, publishing inputs, and the prepared Product (default partner-center.json). |
| `--package <value>` | Candidate ZIP path; bypasses fresh package generation and is validated, frozen, and uploaded during Draft preparation. |
| `--package-env <value>` | Agent lifecycle environment used to build a fresh ZIP when --package is omitted. (default: "local") |
| `--release-notes <value>` | Explicit release-note override. |
| `--availability-date <value>` | ISO timestamp with seconds and timezone. |
| `--listing-only` | Assert a listing-only change; still cross-checked by the real preflight. |
| `--interactive` | Requests typed submission authorization at a real terminal after Draft verification. Choose this or --authorize-submit, not both. |
| `--authorize-submit` | Explicitly authorizes submission of the verified Draft for this invocation without a prompt. Choose this or --interactive, not both. Does not grant authentication or bypass certification. |

**Examples**

```bash
wiqd publish pc
wiqd publish pc --path <value> --listing <value>
wiqd publish pc --help
```

### wiqd publish pc access

Show static Marketplace publisher setup guidance; WIQD cannot verify publishing readiness at this time.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc access
```

**Examples**

```bash
wiqd publish pc access
wiqd publish pc access --json
```

### wiqd publish pc init

Scaffold or read partner-center.json; optionally import an explicit validation listing locally, or verify --product-id against the real Product.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc init [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Destination partner-center.json path (default partner-center.json); scaffolded if absent. |
| `--product-id <value>` | Canonical product/<GUID> binding; verified with a real REST read. |
| `--validation-folder <value>` | Directory containing listing.json and local assets to reuse. Local-only; preserves existing values and reports unresolved choices. Cannot combine with --product-id. |

**Examples**

```bash
wiqd publish pc init
wiqd publish pc init --path <value> --listing <value>
wiqd publish pc init --json
```

### wiqd publish pc preflight

Read the real Product/resource-tree and classify the proposed change (listing-only vs. package/version impact).

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc preflight [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Listing file read for the bound Product (default partner-center.json). |
| `--package <value>` | Candidate ZIP path; bypasses fresh package generation and is hashed for the change classification. |
| `--package-env <value>` | Agent lifecycle environment used to build the temporary preflight ZIP when --package is omitted. (default: "local") |
| `--release-notes <value>` | Explicit release-note override. |
| `--availability-date <value>` | ISO timestamp with seconds and timezone. |
| `--listing-only` | Assert a listing-only change; still cross-checked against the real classification. |

**Examples**

```bash
wiqd publish pc preflight
wiqd publish pc preflight --path <value> --listing <value>
wiqd publish pc preflight --json
```

### wiqd publish pc prepare

Create/update the real Draft: configure listing fields, upload package/assets via MCP, and record the Product ID locally.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc prepare [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Listing context (default partner-center.json); read for binding and written with the Draft Product ID. |
| `--package <value>` | Candidate ZIP path; bypasses fresh package generation and is uploaded via MCP when package changes are required. |
| `--package-env <value>` | Agent lifecycle environment used to build and retain a fresh ZIP when --package is omitted. (default: "local") |
| `--release-notes <value>` | Explicit release-note override. |
| `--availability-date <value>` | ISO timestamp with seconds and timezone. |
| `--listing-only` | Assert a listing-only change; still cross-checked against the real classification. |
| `--interactive` | Guided shape only; no prompts. |
| `--yes` | Required for Draft updates. Does not authorize submission. |

**Examples**

```bash
wiqd publish pc prepare
wiqd publish pc prepare --path <value> --listing <value>
wiqd publish pc prepare --json
```

### wiqd publish pc resume

Show a synthetic resume result; no operation is read, reconciled, or continued.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc resume [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .); no files are read. |
| `--listing <value>` | Binding context (default partner-center.json); no file is read. |
| `--operation <value>` | Operation selector; no receipt is read. |
| `--interactive` | Guided shape only; no prompts or consent. |

**Examples**

```bash
wiqd publish pc resume --operation <value>
wiqd publish pc resume --operation <value> --path <value> --listing <value>
wiqd publish pc resume --operation <value> --json
```

### wiqd publish pc status

Read real job/submission/resource-tree state for the selected Product or configure job.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc status [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Binding context (default partner-center.json); read when no other selector is given. |
| `--product-id <value>` | Canonical product/<GUID> to read status for. |
| `--job-id <value>` | Configure job ID to read status for. |
| `--watch` | Poll until a terminal state is reached instead of a single read. |

**Examples**

```bash
wiqd publish pc status
wiqd publish pc status --path <value> --listing <value>
wiqd publish pc status --json
```

### wiqd publish pc submit

Submit a prepared Draft for certification. Requires --yes AND either --interactive with typed confirmation at a real terminal or --authorize-submit for unattended authorization. Re-verifies the exact prepared Draft before dispatch.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc submit [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project context (default .). |
| `--listing <value>` | Listing file read for the prepared Product ID (default partner-center.json). |
| `--product-id <value>` | Canonical product/<GUID> of the Product to submit; must match the Product recorded by a prior `pc prepare`. |
| `--yes` | Required ordinary-preparation confirmation, identical gating to `pc prepare`. Does NOT by itself authorize submission, accept legal terms, or establish Live intent — choose --interactive or --authorize-submit. |
| `--interactive` | In addition to --yes, requests an explicit "submit" confirmation at a real terminal after Draft verification. Choose this or --authorize-submit, not both. |
| `--authorize-submit` | In addition to --yes, explicitly authorizes submission of the verified Draft for this invocation without a prompt. Mutually exclusive with --interactive. Does not grant authentication or bypass certification. |

**Examples**

```bash
wiqd publish pc submit --product-id <value>
wiqd publish pc submit --product-id <value> --path <value> --listing <value>
wiqd publish pc submit --product-id <value> --json
```

### wiqd publish pc update

Preview or apply selected listing fields, package changes and media to the offer bound in partner-center.json. Run in the project/appPackage directory or select --path. Every applied update carries a higher-version package; never submits.

**Extension:** Partner Center Publishing Foundation

```bash
wiqd publish pc update [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--path <value>` | Project root or its appPackage directory (default current directory). Reads the offer's Product ID from partner-center.json. |
| `--listing <value>` | Listing file bound to the offer (default partner-center.json). |
| `--fields <value>` | Comma-separated partner-center.json fields to update: listing.title, listing.description, listing.searchResultSummary, listing.categories, listing.legal.privacyPolicyUrl, listing.legal.supportDocumentUrl, listing.legal.termsConditions, listing.legal.termsOfUseUrl, listing.certification.notesToReviewer, availabilityDate. Unselected fields are preserved. |
| `--update-package` | Rebuild and replace the package from the local project even without listing or media changes. Manifest descriptions do not overwrite store descriptions. |
| `--package <value>` | Project-contained prebuilt ZIP instead of a fresh build. Its manifest version must exceed the local manifest and recorded successful updates; source ZIP and local manifest are unchanged. |
| `--package-env <value>` | Agent lifecycle environment used to build a fresh ZIP when --package is omitted. (default: "local") |
| `--release-notes <value>` | Submission input required with --package; does not change Draft listing fields or submit. |
| `--availability-date <value>` | ISO timestamp with seconds and timezone; requires --fields availabilityDate. |
| `--listing-only` | States that only listing content changed. The package version is still bumped and the package rebuilt. |
| `--dry-run` | Read the offer and show what an update would do, including the proposed package version. Writes nothing. |
| `--logo` | Update only the listing logo selected by assets.logo in partner-center.json; app-package icons are not edited. |
| `--screenshots` | Upload the screenshots in partner-center.json, up to five total on the resulting listing. Ask the user whether to add or replace before choosing --screenshot-mode. |
| `--screenshot-mode <value>` | add preserves existing screenshots; replace replaces the set. Requires --screenshots. If omitted, --interactive asks the user in a real terminal. |
| `--yes` | Apply explicitly selected fields/media and the required package to Draft. Never submits. |
| `--submit` | Also submit the updated Draft for certification. Requires --yes and --interactive. Not supported yet. |
| `--interactive` | Ask add versus replace for screenshots in a real terminal when --screenshot-mode is omitted. Never authorizes submission. |

**Examples**

```bash
wiqd publish pc update
wiqd publish pc update --path <value> --listing <value>
wiqd publish pc update --json
```

## wiqd update

Update wiqd to the latest version

**Extension:** wiqd (core)

```bash
wiqd update [options]
```

**Options**

| Option | Description |
| --- | --- |
| `--version <version>` | Install specific version |
| `--check` | Check for updates without installing |
| `--channel <channel>` | Release channel: latest, preview, dev (npm alpha) |
| `--force` | Deprecated: update always reinstalls; kept for compatibility |
| `--dry-run` | Show what would be done without doing it |
| `--skip-extension` | Skip VS Code extension update |
| `--skip-plugin` | Skip installer-owned plugin updates |

**Examples**

```bash
wiqd update
wiqd update --version <version> --channel <channel>
wiqd update --json
```

<!-- END: command-reference -->

### Update outcomes

The CLI can update successfully even if an optional VS Code extension or
Copilot/Claude plugin could not be set up. In that case, you can keep using
`wiqd`, but the affected integration may not be ready.

If you see `Some optional setup did not complete.`, read the details below the
warning and rerun the displayed installer command to retry setup. You do not
need a special flag to continue using the CLI.

Use `--skip-plugin` to skip plugin setup, or `--skip-extension` to skip the
VS Code extension. Errors that prevent the CLI itself from being installed
still fail the update. With `--json`, any setup warnings and retry commands
are included in `data.warnings`.

## Feature flags

Feature flags are typed toggles that gate experimental or environment-specific CLI behavior. The host
registry defines cross-extension flags, and active extensions contribute capability flags (for example
`devui` from the DevUI extension). They resolve with strict precedence — **env var > persisted > registry default** — where the
env var name is `WIQD_FLAG_<UPPER_SNAKE_CASE_NAME>` (so `workiq-monitor` is overridden by
`WIQD_FLAG_WORKIQ_MONITOR`). Persisted values live under the `"flags"` key in `~/.wiqd/.wiqd.json` and are
never sent in telemetry. Manage flags with [`wiqd config flags`](#wiqd-config-flags) `list|show|set|reset`.

[`wiqd agent add skill`](#wiqd-agent-add-skill) is behind the `agent-skills` flag (declared by the core
FxCore extension, off by default): the declarative-agent skills manifest schema is not yet worldwide (WW),
so the command stays opt-in until it is. Enable it with
`wiqd config flags set agent-skills true` or the `WIQD_FLAG_AGENT_SKILLS` env var.

[`wiqd connector add`](#wiqd-connector-add) is an alpha preview behind the
`connector-add` flag, off by default. Enable it with
`wiqd config flags set connector-add true`, inspect it with
`wiqd config flags show connector-add`, and restore its default with
`wiqd config flags reset connector-add`. `WIQD_FLAG_CONNECTOR_ADD=true|false`
overrides the saved setting; clear it to use the saved/default value again.
The gate covers creation, certification preparation, dry-run, and mock mode,
but not `connector list|show` or `plugin add connector`. Enabling it does not
grant service access. See the [connector guide](/cli/connector/#create-a-connector-from-an-mcp-server).

Flag changes do not trigger a plugin reinstall.

<!-- BEGIN: generated-flag-table -->
| Flag | Type | Default | Stage | Owner | Since | Description |
|---|---|---|---|---|---|---|
| `frontier` | `boolean` | `false` | `alpha` | wiqd-core | 0.14.0 | Enables preview capabilities across wiqd and participating extensions. |
| `connector-add` | `boolean` | `false` | `alpha` | microsoft.wiqd.core | — | Enables preview connector creation and certification preparation through MCP Platform. |
| `agent-skills` | `boolean` | `false` | `beta` | microsoft.wiqd.core | 0.12.2 | Enables `wiqd agent add skill` and fx-core inclusion of DA-only `agent_skills` folders during agent/plugin package, provision, and publish. The DA manifest schema for skills is not yet worldwide (WW); off by default until the schema is generally available. |
| `devui` | `boolean` | `false` | `beta` | microsoft.devui | 0.5.0 | Enables the `wiqd devui` commands (the local Work IQ DevUI web experience). Opt-in while the experience is in preview. |
| `eval.skill-discovery` | `boolean` | `false` | `alpha` | microsoft.eval | 1.1.0 | Enables the preview SkillDiscovery evaluator for Plugin evaluations (`wiqd plugin eval`) by setting EVALS_ENABLE_SKILL_DISCOVERY for runevals. Off by default; requires an Eval CLI build that includes the evaluator. |
| `eval.agent-orchestration` | `boolean` | `false` | `alpha` | microsoft.eval | 1.1.0 | Enables the preview AgentOrchestration evaluator for Plugin evaluations (`wiqd plugin eval`) by setting EVALS_ENABLE_AGENT_ORCHESTRATION for runevals. Off by default; requires an Eval CLI build that includes the evaluator. |
| `partner-center-publishing` | `boolean` | `true` | `alpha` | microsoft.marketplace | 0.17.0 | Expose Marketplace authentication and Partner Center publishing (real REST/MCP actions for init, preflight, prepare, submit, status, and composed publish; static access guidance; simulated resume). |
| `workiq-monitor` | `boolean` | `true` | `beta` | microsoft.workiq | 0.2.2 | Enables the `wiqd agent monitor` command (Insights Agent query) inside the Work IQ extension. On by default; can be set to false to hide the command. `plugin ask --component agent` and `agent list` are always available. |
<!-- END: generated-flag-table -->

Every registered flag has a corresponding env var of the form `WIQD_FLAG_<UPPER_SNAKE_CASE_NAME>`:

<!-- BEGIN: generated-env-table -->
| Flag | Env var |
|---|---|
| `frontier` | `WIQD_FLAG_FRONTIER` |
| `connector-add` | `WIQD_FLAG_CONNECTOR_ADD` |
| `agent-skills` | `WIQD_FLAG_AGENT_SKILLS` |
| `devui` | `WIQD_FLAG_DEVUI` |
| `eval.skill-discovery` | `WIQD_FLAG_EVAL_SKILL_DISCOVERY` |
| `eval.agent-orchestration` | `WIQD_FLAG_EVAL_AGENT_ORCHESTRATION` |
| `partner-center-publishing` | `WIQD_FLAG_PARTNER_CENTER_PUBLISHING` |
| `workiq-monitor` | `WIQD_FLAG_WORKIQ_MONITOR` |
<!-- END: generated-env-table -->
