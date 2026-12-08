# Plugin Share

**Telemetry:** `--skill wiqd` on every `wiqd` command.

Share a provisioned plugin with specific people, a security group, or the entire tenant.

## Guided target selection (inspection-first)

When the user asks to share, resolve the target from what they already said before asking anything:

- They named or supplied **email addresses** (`--email`, or "share with alice@…") → direct user share, below. Do not ask again.
- They asked to share with a **team / group / distribution list** → security-group share, below. Collect the group's mail address if it wasn't given.
- They asked to share with **everyone / the whole org / the tenant** → tenant share (use with caution; confirm first).
- Nothing is explicit → ask **one** question. This target-agnostic question offers three targets: _"Share with specific email address(es), a security group, or your whole tenant?"_ — then collect only the missing input. On a **first-party** install a separate overlay **extends this same question with a fourth, discoverable menu item** (a supported common audience); that fourth option is owned entirely by the overlay (see the note below).

> First-party agents have an **additional** common-audience target contributed by a separate first-party overlay when installed. This core reference stays **target-agnostic**: it covers only the email/group/tenant targets exposed by `wiqd plugin share`, and deliberately does **not** name the specific common audiences or the package sidecar that back them. When the active install includes the overlay, that overlay **extends this one question with a fourth, discoverable menu item** on 1P installs (it is not a hidden path requiring magic words) and owns the common-audience branch end-to-end — including its execution dependency. On a pure third-party install the menu stays at the three targets above.

### Composition handoff — where the fourth target comes from

This reference is the **routing owner** for share intent, including the generic
"share my agent" request. The fourth menu item is not defined here; it is
composed in from the first-party overlay. Resolve it like this:

1. **Before presenting the guided question, check whether the `1P agent authoring`
   workflow is in the active routing set** (it ships only from the first-party
   `microsoft.1p-agents` extension).
2. **If it is present** — read its _Common-audience sharing_ section and present a
   **single four-item menu**: the three targets above plus the overlay's target.
   The overlay owns that branch end-to-end; do not re-derive it here. This applies
   to a plain "share my agent" request too, not only to a request that already
   names the overlay's audience — a generic share intent MUST still surface all
   four options on a 1P install.
3. **If it is absent** (pure third-party install) — present exactly the three
   targets above. Never mention or promise a fourth target that no active
   extension contributes.

This reference is the active owner for the three standard share targets. The optional
first-party overlay may extend the guided menu, but all standard branches continue through the
core-backed `wiqd plugin share` commands below.

## Shared deployment readiness

This checkpoint applies to **direct sharing**, not command-help or read-only
collaborator-list requests. For a standalone plugin, use the same checks with
`wiqd plugin validate --mode source`, `wiqd plugin provision`, and `wiqd plugin share`; do not
substitute retired agent commands or invent access-list subcommands.
For standalone-plugin authoring with no selected environment, default to shared
`dev` without asking the user to choose or confirm that default. Preserve the
environment already selected for the current workflow and explicit personal/local
or custom choices; the personal-to-shared preparation checkpoint below still
applies. Default selection does not authorize additional cloud provisioning or
tenant-wide sharing.

1. Resolve the existing project path and intended environment. Explain the
   standard scaffold defaults before any provisioning: `local` is personal
   testing; `dev` is shared deployment. Inspect the effective lifecycle scope
   and selected environment's `AGENT_SCOPE`, using the configured
   `environmentFolderPath` (default `./env`). Names alone do not establish scope.
   Missing, malformed, unresolved, or conflicting configuration is a blocker:
   explain the exact file/setting to correct, without dumping secrets or silently
   overwriting it.
2. If the selected deployment is personal, explain that it cannot be shared.
   Respect an explicitly selected shared environment; otherwise propose the
   scaffold's shared `dev` environment after checking its configuration.
   Do not change a personal deployment's scope in place or copy its provisioned
   IDs into another environment. Additional cloud provisioning requires
   confirmation unless the user already explicitly authorized that preparation.
   Declining or cancellation means no provisioning or sharing.
3. Establish readiness for the shared environment: its scope configuration must
   be shared and its provisioning evidence must include non-empty, resolved
   `TEAMS_APP_ID` and `M365_TITLE_ID`. If readiness is already established and no
   deployment update is needed, share without re-provisioning or separate ZIP
   export. Do not insert `plugin package`, `plugin export` or ZIP-only validation
   into an ordinary share request. If provisioning
   is needed and authorized, read `references/wiqd-core/provision.md`, apply
   shared-version handling when applicable, validate, and provision. A successful
   validation is required before provision; a successful provision result and
   populated IDs are required before share. An env file alone is not proof.
4. Pass the **same explicit `--path` and shared `--env`** to preparation and
   share commands. Stop on validation/provisioning errors or cancellation.
   `--scope users|tenant` selects who receives access; it does not configure
   deployment scope. Never invent `provision --scope shared`.

Tenant-wide audience confirmation remains mandatory and separate from permission
to prepare a shared environment. For help-only requests, explain this flow
without running it. For read-only access requests, follow the listing section
below without provisioning.

Direct `wiqd plugin share` also enforces this prerequisite for real execution in
the CLI: the selected environment file must contain `AGENT_SCOPE=shared`.
Missing, invalid, duplicate, or non-shared scope returns `INVALID_AGENT_SCOPE`
(exit `1`) before fx-core sharing. The guard does not apply to access removal.
Mock execution is exempt from the CLI scope guard; mocked success does not
establish real deployment readiness. The CLI does not provision automatically or
accept process environment values as deployment evidence. Correct the shared
deployment configuration, then validate and provision with the same explicit
project path and environment before retrying real sharing; do not relabel an
existing personal deployment.

## Commands

### Share with specific users (recommended starting point)
```bash
# Share with specific users — they get immediate access
wiqd plugin share --json --skill wiqd --scope users --email "user1@org.com,user2@org.com" --env <env>
```

### Share with a security group

The core-backed `--email` input accepts individual users or mail-enabled groups.
There is no separate `--scope group` value. Share with a group by passing the
group's **mail address** through `--email` under `--scope users`:

```bash
# Share with a mail-enabled security group / distribution list
wiqd plugin share --json --skill wiqd --scope users --email "eng-copilot@org.com" --env <env>
```

- Do **not** invent a `--scope group` flag or any group-specific option.
- wiqd does not resolve a group's address from a display name; collect the group's mail address from the user (do not invent it).
- A non-mail-enabled security group has no address to pass; if the user's group isn't mail-enabled, say so rather than guessing.

### Share with entire tenant
```bash
# Share with everyone in the tenant — use with caution
wiqd plugin share --json --skill wiqd --scope tenant --env <env>
```

### Remove shared access
```bash
wiqd plugin remove access --json --skill wiqd --users "user@org.com" --env <env>
```

## Plugin recipient links

After successful `wiqd plugin share`, present both returned links:

- **Cowork** (`data.deepLink`):
  `https://m365.cloud.microsoft/cowork#/extensions/plugins/<M365_TITLE_ID>`
- **Chat** (`data.chatLink`):
  `https://m365.cloud.microsoft/chat/?titleId=<M365_TITLE_ID>`

Both use the exact `M365_TITLE_ID` from the selected environment; never add,
strip, or convert its `T_` or `P_` prefix. These are recipient links, not the
`copilot.cloud.microsoft/plugins` install/test links returned by provisioning.
If either link is missing or unexpected, report it as unavailable or unexpected.
Never fabricate a URL from `TEAMS_APP_ID`, substitute an old `SHARE_LINK`, or
provision again just to obtain a link. Projects containing declarative agents
use these same plugin sharing links.

## Options

| Flag | Description | Default |
|------|-------------|---------|
| `--scope` | Share scope: `users` (individual people or a group address) or `tenant` | `users` |
| `--email` | Comma-separated addresses — individual users and/or a group's mail address (required for `users` scope) | — |
| `--env` | Environment to share | `local` |
| `--path` | Agent project directory | `./` |

`plugin remove access` is a different subcommand with a different option set — it accepts only `--users`, `--owners`, `--env`, `--path`. It does **not** accept `--email` or `--scope`; revoke by listing the addresses in `--users` (or `--owners`).

## Collaborator Management

### Listing who has access (read-only — do this first for "list / show access" requests)

When the user asks to **list collaborators** or **see who can administer the
agent**, this is a read-only lookup. Run the command directly and report — do
NOT enumerate project files, re-provision, or take any mutating action:

```bash
wiqd plugin list collaborators --json --skill wiqd --env <env>
```

The command reports collaborators that can administer the agent. There is no
separate `wiqd plugin share list` command for enumerating the end-user audience;
do not invent one. If no environment is provisioned yet, say so instead of
provisioning.

### Managing collaborators

```bash
wiqd plugin add collaborator --json --skill wiqd --email "dev@org.com" --env <env>
wiqd plugin list collaborators --json --skill wiqd --env <env>
```

The CLI currently exposes collaborator add/list, not a
`plugin remove collaborator` subcommand. `wiqd plugin remove access --owners ...`
uses the SDK's shared-access removal semantics and can affect resources beyond
title co-ownership; it is not the inverse of `plugin add collaborator`. Report
the actual affected resources and do not invent a title-only removal command.

## Audience Management

```bash
wiqd plugin share --json --skill wiqd --scope users --email "new@org.com" --env <env> # Add users
wiqd plugin remove access --json --skill wiqd --users "user@org.com" --env <env>  # Revoke user access
wiqd plugin remove access --json --skill wiqd --owners "dev@org.com" --env <env> # Revoke owner access
```

## Error Recovery

- **404 error during share**: Do not provision automatically. Explain that recovery
  requires an additional cloud mutation and ask for confirmation. If confirmed,
  route through `references/wiqd-core/provision.md` for the same environment and
  path so validation runs before provisioning. Retry share only after provisioning
  succeeds.

## Critical Rules

- Establish shared deployment readiness above before direct sharing. Missing
  provisioning IDs require the confirmed provision workflow, not automatic
  cloud recovery.
- Do NOT share with tenant without explicit user confirmation — this gives access to everyone.
- Collect email addresses for `users` scope — do not invent emails.
- Share with a group by passing the group's mail address to `--email`; do NOT invent a `--scope group` flag or the group's address.

**Exit codes:** 0 = success, 1 = command error, 2 = infra error, 130 = cancelled.
