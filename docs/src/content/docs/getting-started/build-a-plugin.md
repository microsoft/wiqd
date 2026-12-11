---
title: Build a Plugin
description: Build a Microsoft 365 Copilot plugin — an app package composing an agent, skills, and connectors — by describing it to the wiqd Copilot CLI plugin, or with the wiqd plugin CLI directly. Replaces the "Build plugins for Copilot Cowork" Learn walkthrough end to end.
banner:
  content: 'New: watch WIQD build a Copilot plugin from a prompt to the Agent Store in <a href="https://aka.ms/copilot.dev?page=%2Fwork-iq%2Fdev-tools">Interactive Demo</a>'
---

# Build a Plugin

A **plugin** is a Microsoft 365 app package that composes a declarative agent, one or more skills,
and/or agent connectors (remote MCP servers or references to existing OpenAPI custom connectors)
into a single, independently shippable unit. This guide
gets you from nothing to a validated, provisioned, and shared plugin — the same outcome the
Microsoft Learn "Build plugins for Copilot Cowork" walkthrough targets, reached the wiqd way. If
you haven't yet, read [What is a plugin?](/concepts/plugins/) first for the mental model.

## Prerequisites

1. **Install wiqd** (the CLI, optional VS Code extension, and public WIQD plugin
   for detected native coding-assistant hosts):

   **Windows (PowerShell):**

   ```powershell
   iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') }"
   ```

   **macOS/Linux:**

   ```bash
   curl -fsSL https://aka.ms/wiqd/install.sh | bash
   ```

   See [Installation](/getting-started/installation/) for flags, troubleshooting, and manual steps.

2. **Install the WIQD coding-assistant plugin from its marketplace** if you want
   guided authoring and did not install it in Step 1. This guide plugin is distinct
   from the Microsoft 365 plugin you will create:

   ```bash
   copilot plugin install wiqd@awesome-copilot
   ```

   Or use the WIQD marketplace:

   ```bash
   copilot plugin marketplace add microsoft/wiqd
   copilot plugin install wiqd@wiqd
   ```

   For Claude Code, add `microsoft/wiqd` and install `wiqd@wiqd`. Start a new
   host session.

3. **Sign in** — creation uses your Microsoft 365 display name as the default
   publisher; provisioning and sharing touch your tenant:

   ```bash
   wiqd auth login --interactive
   ```

   See [Authentication](/getting-started/authentication/) for how sign-in works across providers.

   Creation writes your name to `developer.name` in `appPackage/manifest.json`.
   Review the publisher name and URLs before provisioning. This metadata does
   not change remote ownership or Copilot's owner hover-card rendering.

   New plugins retain fx-core's generated manifest version and matching schema.
   WIQD does not override these fields. Toolchain upgrades may advance the default
   for new projects; existing project manifests are not automatically migrated.

4. **Verify your environment**:

   ```bash
   wiqd doctor
   ```

With that done, you have two paths to the same result. **Start with Path 1** — it's the fastest way
to build a plugin and it teaches you the lifecycle as you go. Reach for Path 2 when you need
scripting, CI, or exact reproducibility.

## Path 1 — Build it conversationally

### How it works

Once the wiqd plugin is installed, GitHub Copilot CLI carries a plugin-authoring orchestrator: you
describe what you want in natural language, and it drives the `wiqd` CLI on your behalf —
including the full `wiqd plugin ...` surface — while orienting you on the underlying
Build → Improve → Preview → Publish plugin lifecycle. You never have to remember a flag; you just
say what you want next.

Plugin authoring defaults to **shared scope in `dev`**, without asking you to
choose or confirm that default. The assistant passes `--env dev` explicitly
through source validation, provisioning, packaging, publishing, and sharing.
An explicit personal/`local` or custom environment, or one already selected in
the conversation, is preserved. This is a guided-authoring default, not a change
to bare CLI commands (which still default to `local`), and it does not
automatically deploy, share, publish, or delete anything.

### What to say

Saying any of these in GitHub Copilot CLI routes the conversation into the plugin-authoring
workflow:

> create a standalone plugin · build a plugin with a skill · build a plugin with a connector ·
> add a skill to my plugin · add a connector to my plugin · add an agent to my plugin ·
> validate my plugin · package my plugin · share my plugin ·
> show my plugin · list my plugins · import an open plugin · import a claude plugin ·
> export my plugin for claude · export my plugin for cursor · delete my plugin

### A conversational walkthrough

**You say:** "Create a standalone plugin called Triage Helper."
**wiqd does:** runs `wiqd plugin create --name "Triage Helper"`, `cd`s into the new project, and
reports back — then suggests the logical next moves: add a skill, add an MCP connector, or add a
declarative agent.

**You say:** "Add a skill for triaging incoming issues."
**wiqd does:** runs `wiqd plugin add skill --name "Triage Issues"`, scaffolding
`appPackage/skills/triage-issues/SKILL.md` and registering it in the manifest. It then suggests
adding another capability, or validating what you have so far.

**You say:** "Validate my plugin."
**wiqd does:** runs `wiqd plugin validate --mode source --env dev` (the offline source check). On a clean result, it
suggests provisioning the plugin or exporting it for another tool. There is no shipped command
that merges a whole plugin into an existing agent. For an OpenAPI custom connector
or remote MCP connector using `ConnectionVault`, it omits export because the pinned
exporter cannot preserve the connector reference, and explains that source validation does not establish packaging or
deployment readiness.

**You say:** "Prepare it and share it with my team. I don't need a ZIP."
**wiqd does:** explains that standard projects use `local` for personal testing and `dev`
for shared deployment, selects `dev` without a default-selection question, and checks
the project's actual scope configuration. It validates, runs `wiqd plugin provision --env dev`, then
`wiqd plugin share --env dev --scope users --email <you supply>`. Each step's
report tells you what ran and what's next, so a multi-step request like this one still gives you a
checkpoint after every command.

If you already provisioned in personal `local`, asking to share does not make
that deployment shareable. Copilot explains the restriction and asks permission
for any additional cloud provisioning not already authorized, then validates and
prepares the shared environment before sharing. A ready shared deployment is
reused without redundant provisioning. Custom environment names and scope settings
are respected; missing or conflicting configuration is reported rather than
silently replaced. Help and read-only requests do not deploy anything, and
tenant-wide sharing requires explicit audience confirmation.

Separate ZIP export is not a sharing prerequisite. Provisioning assembles its own
internal upload package; that does not require an additional `wiqd plugin package`.
If you explicitly request a ZIP, WIQD packages it with its normal identity and
validation prerequisites. If you request source changes/checks only, it stops
after those checks without provisioning, export, upload or ZIP-only validation.

An explicit "no ZIP" or "do not provision" boundary is respected. If your requested
consumer actually requires ZIP bytes, WIQD explains the conflict and stops for
authorization, rather than switching to offline packaging or removing your agent.

## Path 2 — Use the CLI directly

Reach for the CLI directly instead of the conversational path when you're scripting a CI/CD
pipeline, need fully deterministic and reproducible non-interactive automation, or you simply
prefer typing commands yourself. Every command below is the same one the conversational path runs
under the hood — nothing here is a different surface, just a different way to drive it.

**Choose the deployment scope first.** The example below uses the standard shared
`dev` environment because it ends in sharing. Use `local` for personal testing,
not sharing. These are scaffold defaults: check the effective lifecycle
configuration and `AGENT_SCOPE` in the selected environment under
`environmentFolderPath` (default `./env`); an environment name alone does not prove
it is shared. `--scope users|tenant` selects the sharing audience, not deployment
scope. There is no `wiqd plugin provision --scope shared` option.

Direct `wiqd plugin share` (and `wiqd plugin remove access`) checks the selected environment
file for `AGENT_SCOPE=shared` before sharing. Missing, invalid, duplicate, or
non-shared scope fails with `INVALID_AGENT_SCOPE` (exit `1`); the CLI does not
provision automatically. Correct the shared deployment configuration, validate,
and provision using the same explicit `--path` and `--env`, then retry sharing.
Do not relabel a personal deployment or copy its IDs to bypass this check.

```bash
# 1. Scaffold the plugin container
wiqd plugin create --name my-plugin
cd my-plugin

# 2. Compose whatever capabilities you need, in any combination
wiqd plugin add agent
wiqd plugin add skill --name "Triage Issues"
wiqd plugin add connector --name "Contoso Tools" \
  --description "Contoso toolbelt over MCP" --url https://tools.contoso.com/mcp

# Or reuse a connector the Microsoft 365 catalog already publishes — the catalog
# supplies its URL and credential reference. Copy the selector from `connector list`.
wiqd connector list --search "Azure DevOps"
wiqd plugin add connector --selector "Azure DevOps MCP"

# Or reference an existing custom connector by its logical name.
# --dev-preview explicitly updates both manifestVersion and $schema.
wiqd plugin add connector --kind openapi --name "Contoso Kusto" \
  --description "Queries the existing Contoso Kusto connector" \
  --auth-reference-id shared_kusto --dev-preview

# 3. Validate offline before you provision or package
wiqd plugin validate --mode source --env dev

# Source-only work stops here. Continue only for an authorized deployment.
# 4. Provision if needed — reuse an already-ready selected deployment
wiqd plugin provision --env dev

# 5. Share the deployment; no separate ZIP export is needed
wiqd plugin share --env dev --scope users --email you@contoso.com
# …or share with your whole tenant:
wiqd plugin share --env dev --scope tenant

# Inspect at any point
wiqd plugin show
wiqd plugin list --root .

# Tear down what provision created (--yes skips the confirmation prompt for non-interactive use)
wiqd plugin delete --env dev --yes
```

After provisioning, wiqd prints a **Cowork install/test** link in
this form:

```text
https://copilot.cloud.microsoft/plugins?pluginsTab=cowork&coworkPage=detail&coworkPluginId=<M365_TITLE_ID>
```

Open that link to install and test the standalone plugin in Cowork. After
`wiqd plugin provision`, wiqd also returns a separate **Chat install/test** link:

```text
https://copilot.cloud.microsoft/plugins?titleId=<M365_TITLE_ID>&pluginsTab=chat
```

After `wiqd plugin share`, wiqd instead returns these two recipient links:

```text
Cowork: https://m365.cloud.microsoft/cowork#/extensions/plugins/<M365_TITLE_ID>
Chat:   https://m365.cloud.microsoft/chat/?titleId=<M365_TITLE_ID>
```

Both commands return `data.deepLink` for Cowork and `data.chatLink` for Chat.
Both links use the
same complete `M365_TITLE_ID` returned by the API, preserving any `T_` or `P_`
prefix without adding or converting it. Standalone declarative-agent commands
retain their separate Microsoft 365 Copilot chat route.
The assistant uses the successful command's returned `data.deepLink`, including
for plugins containing a declarative agent, and the returned `data.chatLink`
after provisioning or sharing. It does not replace the Cowork link with a Chat
URL or an older environment's `SHARE_LINK`. If either link is missing or unexpected,
it reports the problem rather than inventing a URL from the Teams app ID or
provisioning again.

:::note
**When a separate ZIP is needed:** normal `package` requires prior provisioning.
`provision` writes `.env.<env>` under
the `m365agents.yml` `environmentFolderPath` (default `./env`), which `package` needs to resolve
manifest variables and which `share` requires as a preflight. Re-provision detection and
project-mode delete use that same configured folder. The folder must remain inside the plugin
project, and `--env` must be a portable filename segment.
This is an artifact branch, not an extra sharing step:

```bash
wiqd plugin package --env dev --output ./plugin.zip
wiqd plugin validate --mode package --package-file ./plugin.zip
```

Final-ZIP validation uploads the selected ZIP to Core/TDP and may require sign-in.
It never builds a missing ZIP automatically. Source-only success is not final-ZIP,
skill/connector runtime or service acceptance; checks not requested are not
reported as passed. Explicit offline packaging remains connector/skill-only and
does not support declarative agents or establish deployment readiness.
:::

Lifecycle and teardown next steps preserve the selected environment in both human
output and JSON `data.nextSteps`, including explicit `--env local` when omitted.
Commands keep the ordinary `wiqd` prefix on every platform. Names containing only
ASCII letters, digits, underscores and hyphens, starting with a letter or digit,
receive directly executable commands such as `wiqd plugin package --env test-west`.
Other valid names, including spaces, dots, Unicode or shell metacharacters, remain
supported with no rename or migration. For those names, environment-sensitive next
steps show the intended operation's `--help` command and a help-only description
identifying the selected environment as a JSON string. Run the intended operation
manually, passing that exact value to `--env` with the quoting/escaping required by
your shell; the JSON representation is not a shell-quoted argument. Do not omit
`--env`, because that would select `local`. These help commands do not execute the
operation. `plugin show` remains environment-neutral, and `plugin package --offline`
recommends only `wiqd plugin show` and `wiqd plugin package --help`.

For every flag on every one of these commands, see
[`wiqd plugin` in the CLI reference](/cli/reference/#wiqd-plugin) rather than duplicating the
full flag set here.

`--kind openapi` does not author an OpenAPI API-plugin action and does not create a custom
connector. It writes a `ConnectionVault` pointer to an existing custom connector. The
`--auth-reference-id` value is its logical name (for example `shared_kusto`), not a URL, secret,
connection instance, or OAuth registration id. This connector shape is currently available only
through explicit `devPreview` authoring; wiqd does not assume a tentative numbered manifest version
supports it.

## Publishing and existing projects

The walkthrough above ends in **sharing**: granting people access to a shared deployment.
**Publishing** is a separate step that submits your plugin to your organization's catalog.
Even `share --scope tenant` is sharing, not catalog publication.

After provisioning and validating your plugin, publish using the same explicit environment:

```bash
wiqd plugin publish --env dev
```

The command runs the selected environment's YAML `publish:` lifecycle. Before publishing
an existing project, check that block: updating wiqd does not rewrite your project files.
For plugin tenant publication, use `copilotAgent/publish` with `scope: tenant`, mapping
`titleId` to `M365_PUBLISHED_TITLE_ID` and `appId` to `M365_PUBLISHED_APP_ID`.
These keep publication IDs separate from the provisioning IDs used by the install/test
link above. Tenant publishing does not generate a share link.

If you use `--manifest`, its path must match every `teamsApp/zipAppPackage` manifest path
in the selected `publish:` block. A mismatch or an unresolved environment token in those
paths fails before submission with `UNSUPPORTED_PACKAGING_MANIFEST`.

## Import / export (interop)

Already have a plugin authored for another host, or want to hand yours to one? Two commands bracket
the lifecycle instead of requiring a hand-rolled conversion script:

```bash
# Bring a foreign-format plugin into wiqd instead of starting from `create`
wiqd plugin import --path ./my-open-plugin \
  --privacy-url https://contoso.com/privacy \
  --terms-url https://contoso.com/terms

# Hand a wiqd plugin project to another host
wiqd plugin export --format claude-plugin
```

`wiqd plugin import` recognizes an Open Plugin, Claude plugin, or Cursor plugin source and produces
a new wiqd plugin project from it. `--privacy-url`/`--terms-url` are only required on a plugin's
**first** import — if the source was produced by a prior `wiqd plugin export`, the round-trip
metadata already carries them. `wiqd plugin export` does the inverse, defaulting to
`--format open-plugin` (also accepts `claude-plugin` and `cursor-plugin`), writing an uncompressed
directory under `<path>/export/<format>`. The output layout uses the core backend:
writes the selected format layout; FxCore always writes `plugin.json` at the export root and uses
`--format` only for the default output directory and reported format.

For re-import into wiqd, the export also carries the declarative agent's API action manifests,
local OpenAPI documents (including local schema references), local MCP tool-description files,
and referenced adaptive cards.
Their relative paths and file contents are preserved. Local OpenAPI URI references such as
`Repair%20Record.yaml` resolve to the actual filename `Repair Record.yaml` without rewriting
the documents. Only actual OpenAPI/JSON Schema references are followed, not `$ref` keys in
example payloads or literal property names; remote URLs remain URLs and are not downloaded.
Schema-position `$dynamicRef` and `$recursiveRef` references also carry local schema
documents and their dependencies; those keywords in example data are not followed.
Schema references honor inherited and nested `$id` base URIs, including HTTPS bases that
keep relative references remote. Boolean JSON Schema documents (`true` and `false`) are
preserved when referenced from schema positions. An empty schema `$ref` refers to its current
resource; runtime specification URLs must still be non-empty. Explicit `file:` references
to physical files are rejected because they would still point to the original project after
import. A `file:` URI identifying an already declared embedded schema resource remains valid
and does not trigger a filesystem lookup.
Missing or unsafe local dependencies fail the operation rather than producing
a successful round trip with broken actions. Dependencies cannot occupy the restored project's
reserved `manifest.json` or `declarativeAgent.json` paths, including directories with those
names (case-insensitively, including Windows trailing-dot/space aliases).
This preservation does not make an M365 API action
executable by another host.

Declarative-agent `agent_skills` registrations also carry their `SKILL.md` and
companion files through export and re-import, without adding root `agentSkills`
registrations. In a WIQD project, these folders are relative to `appPackage`,
even when the DA JSON lives in a nested directory. When import must move a carried
skill, it preserves the skill folder's basename and its matching frontmatter name.
If a carried DA skill would share a destination directory with
converted root content, import automatically chooses an unused DA folder and
updates the agent's registration. Both skills keep their contents and internal
relative paths; use `wiqd plugin show` to inspect the resulting folders.
An intentionally shared source directory registered by both root and DA stays
shared through a root-directory reference in the export. Import verifies the
complete shared contents before preserving that relationship, so flag-off
packaging coverage is unchanged. An overlapping `file()` dependency with identical
bytes is deduplicated only for this established shared directory; differing bytes
fail explicitly without splitting the skill. Independent directories are never merged
merely because their files match. Collisions with other carried dependencies
also relocate the skill while preserving those dependencies' references.
Missing files, escaping or linked skill content, and filenames that cannot be
copied without reinterpretation fail explicitly rather than silently losing data.

The imported project is ready for the full lifecycle. The TeamsFx importer creates its deployment
environment (currently `dev`), and wiqd binds the package manifest to that environment's
`TEAMS_APP_ID`. For a default import with no app ID, continue with `wiqd plugin validate --mode source --env dev`, then run
`wiqd plugin provision --env dev` **before** `wiqd plugin package --env dev`,
`wiqd plugin publish --env dev`, `wiqd plugin share --env dev`, or package validation. Packaging through either backend
fails closed while the selected environment file is missing or its `TEAMS_APP_ID` is empty,
unresolved, or malformed, instead of allowing a random package-only ID.

Mock import follows the same finalized project contract: the package manifest keeps the
`${{TEAMS_APP_ID}}` binding, the generated `dev` environment is present, and an explicit
`--app-id` is written to that environment before provision/package checks run.

If you pass `--app-id`, or a supported source extension carries a real GUID, import writes that ID
into `.env.dev`; the project is already identity-bound for packaging. A wiqd export does not invent
or preserve an unresolved `${{TEAMS_APP_ID}}` token as a round-trip ID, so only a real GUID from a
supported producer qualifies. Provision/update remains the normal tenant lifecycle step before
sharing a newly imported app.

## Validation as a first-class step

Rather than assembling a package and hoping upload-time validation passes, validate continuously as
you build:

- **Source (`--mode source`)** — offline saved declarative-agent diagnostics.
  The project must contain valid `m365agents.yml` and `appPackage/manifest.json`.
  It does not fully validate those schemas, skill/connector content or referenced API/OpenAPI
  content. A skill-only/connector-only plugin reports no DA source coverage; a declared but missing
  DA fails. Use this explicitly before provisioning or packaging.
- **Package (default, `--mode package`)** — checks the final ZIP through Teams Developer Portal. It uploads the
  ZIP and may require sign-in; it does not build the ZIP or sign in automatically.
- **Marketplace (`--mode marketplace`)** — package checks plus StoreOps policy/evidence
  checks on the same captured ZIP. An individual policy with missing evidence remains
  unverified; completed validation without confirmed must-fix findings can still be
  `PASSED`. Incomplete provider execution is `ERROR` unless confirmed blockers make
  the overall result `FAILED`. A report is not official Store approval.

Use [`wiqd plugin validate`](/cli/plugin-validate/) and read
`validation.result` for the overall verdict. Package/Marketplace write
immutable JSON/HTML reports and accept a ZIP without a source project. Supply `--package-file <zip>`
or a structurally recognized project containing exactly one `appPackage/build/*.zip`.
Old `static`/`deep`/`manifest` modes
are rejected with migration guidance; the default is no longer offline.

Source validation does not inspect root `agentConnectors[]`, including `openApiConnector`.
For a preview custom connector, package before package validation. Local devPreview
packaging supports OpenAPI and remote MCP
connectors using `ConnectionVault`, preserving their fields and leaving the source manifest
unchanged. Local packaging success is not a server verdict. Check the built ZIP with
`wiqd plugin validate --mode package --package-file <zip>`. Report the returned findings rather than
assuming every rejection is a rollout issue. Runtime invocation and Store/Partner Center acceptance
remain separate checks. `wiqd plugin export` also fails explicitly for this connector kind
because Open Plugin has no verified representation for the `ConnectionVault` logical reference.

## Publishing paths

wiqd selects source-only, authorized deployment, or artifact delivery rather than requiring a separate ZIP for every outcome. Choose the
tenant path based on how users should receive the plugin:

- **Organization app catalog** — `wiqd plugin publish --env <env>` submits the provisioned plugin
  to the tenant's org admin catalog. Submission succeeds before approval; tenant users can discover
  the plugin only after an administrator approves it.
- **Direct access** — `wiqd plugin share --scope users --email ...` grants access to named users, or
  `wiqd plugin share --scope tenant` grants tenant-wide access. Sharing is a different operation
  from catalog submission.
- **Public store** — run `wiqd plugin package --env <env>` and submit the `.zip` through Partner
  Center. This standalone-plugin lifecycle does not automate public-store submission.
  Plugins that contain a declarative agent have a separate
  [direct Partner Center flow](/getting-started/publish-to-partner-center/).
  Certification and store publication remain Partner Center responsibilities.

Normal publish validates the effective app manifest that it sends to fx-core:
`appPackage/manifest.json` by default, or the contained file selected with
`--manifest`. All DA manifests, skill folders, Worker references, and other
package files resolve from that selected manifest's directory. A valid override
is not blocked by stale or invalid DA references in the unused default
manifest.

Before catalog submission, you can run a no-submit readiness check:

```bash
# Fully offline: project/path checks plus the applicable static DA phase
wiqd plugin publish --dry-run --no-runtime --no-network --env dev

# Full applicable validation for a plugin that contains a declarative agent
wiqd plugin publish --dry-run --env dev
```

Declarative-agent checks are explicitly skipped for skill/connector-only plugins; a skip does not
claim those components received full runtime validation.

**Where wiqd stops:** wiqd automates submission to the tenant organization app catalog, but tenant
administrator approval remains an admin action. For supported plugins that contain a declarative agent,
`wiqd publish pc` prepares, submits, and tracks your offer, while account verification,
certification, and store publication stay with Partner Center. See
[Publish to Partner Center](/getting-started/publish-to-partner-center/).

## What's Next?

- [What is a plugin?](/concepts/plugins/) — the mental model and the three meanings of "skill"
- [`wiqd plugin`](/cli/reference/#wiqd-plugin) — the full command reference
- [Plugin authoring reference](/getting-started/plugin-reference/) — package anatomy, `SKILL.md` rules, connector
  requirements, validation codes, and the section-by-section Learn parity table
- [Quickstart](/getting-started/quickstart/) — a shorter walkthrough for your first plugin
- [Agent component lifecycle](/concepts/agent-lifecycle/) — agent-specific workflows and existing `wiqd agent` projects
