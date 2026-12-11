# Changelog

## [1.4.0] — 2026-12-10

> **General availability.** This is a stable release of wiqd.

### Fixes

- qualify the dynamic MCP discovery advisory
- stop implying a tool-description file restricts Cowork tools
- support skills-only ZIP provisioning
- clarify editing-guard activation status after agent create
- check editing-guard status in session and specify the guidance
- pin editing-guard parity and denial handling in the spec
- handle one-time denials and prompt mode in guard guidance
- inspect the editing guard in prompt mode when tools exist
- offer guard reloads and align prompt-mode docs

## [1.3.0] — 2026-12-08

> **General availability.** This is a stable release of wiqd.

### Features

- render external Marketplace policy evidence
- add installer-driven OpenCode skills support
- add installer-driven OpenCode support
- support DCR for MCP connector add
- connector cowork validation
- accept GA 1.31 manifests for remote MCP ConnectionVault
- reuse saved validation listings
- support Antigravity public plugin setup
- prompt for EULA consent without streaming installer logs
- support unattended compliance setup and PDF reports
- apply report-bound plugin repairs and verify outputs

### Fixes

- prevent false missing compatibility metadata errors in M365
- resolve OpenCode integration conflicts with main
- preserve fx-core manifests and backport tar security fixes
- discover stable PowerShell when PATH omits pwsh
- honor persisted banner preference
- report missing single versions as errors
- include current values in flag list JSON
- address listing reuse review findings
- make separate ZIP packaging optional
- correct source-only validation regressions
- close optional ZIP review gaps
- verify deployments with host-owned handlers
- upgrade the Eval CLI to 1.19.0
- parse dotenv deployment bindings correctly
- warn when offline Cowork skills exceed companion-file limits
- reject API-key auth on the Authorization header
- honor tenant selection in core login
- honor tenant selection in Microsoft 365 core

## [1.2.0] — 2026-12-01

> **General availability.** This is a stable release of wiqd.

### Features

- support Codex marketplace setup
- add Cowork CLI integration and consented setup
- require EULA confirmation before Work IQ commands
- gate SkillDiscovery and AgentOrchestration evaluators behind feature flags
- confirm destinations and recover uncertain submissions
- add Partner Center CI/CD guidance
- identify WIQD-launched Evals requests to WorkIQ
- identify WIQD as the Evals launcher with wiqd/<version>

### Fixes

- reject conflicting preview evaluator dotenv flags
- verify the PATH launcher after installation
- distinguish unverified Defender exclusions
- show marketplace setup progress
- list detected hosts during marketplace setup
- report resolved version probe failures truthfully
- keep gated publish optional in artifacts
- secure Partner Center pipeline inputs
- use the Evals launcher User-Agent variable
- protect upstream launcher attribution
- reserve process group control

## [1.1.0] — 2026-11-20

> **General availability.** This is a stable release of wiqd.

### Features

- support M365 platform conditions and clarify skill guidance
- support per-connection parameters in connector add
- publish existing ZIP packages to the org catalog
- declare compatible WIQD CLI versions
- support explicit Work IQ EULA acceptance in CLI and CI

### Fixes

- clarify missing source files and correct eval checks
- preserve environments in lifecycle next steps
- generate factual references and explicit substring thresholds
- use the creator's name as publisher
- avoid diagnostics ACL module startup

## [1.0.0] — 2026-11-16

> **General availability.** wiqd 1.0.0 is the first stable release.

### Features

- add Plugin evaluation workflows and mainline command
- upgrade workflows to Preview V2
- support multiple connector redirect URIs
- prepare connector certification packages
- surface connector OAuth redirect URIs
- allow Test and PreProd MCP Platform targets for connector add

### Fixes

- Keep connector creation behind an explicit opt-in feature flag.
- route monitor to GA Insights Agent
- Validate plugin evaluation paths, environment selection, and target resolution.
- require tool-call coverage in generated datasets
- Honor plugin evaluation tool-call thresholds and apply schema rules to the correct evaluation mode.
- enforce schema 2.0.0 tool-call datasets for Plugins and Agents with tools
- fall back to runevals when wiqd plugin eval is unavailable
- clear inherited Copilot CLI env vars before running Plugin evals
- Offer dataset-source choices and non-blocking plugin evaluation guidance.
- preserve CMS certification vault references
- Preserve supplemental package files during validation-autofix rebuilds.
- correct certification references and enable localhost

## [0.26.0] — 2026-11-12

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Breaking Changes

- unify plugin-owned lifecycle commands
- move policy publish to the root namespace

### Features

- add MCP-backed connector creation
- support nonproduction connector creation
- infer MCP or OpenAPI connector input
- scope Marketplace journey navigation to validation mode
- support purchase disclosure and industries
- route natural-language connector creation to connector add
- support explicit CI acceptance with --yes
- clarify Standard Contract and custom EULA choice
- enable public direct Partner Center publishing

### Fixes

- project connector creation output
- keep connector add uncertain-outcome diagnostics visible
- redraw scoped navigation when requests change
- preserve npm failure operation context
- await connector add auth settlement and address review findings
- default guided authoring to shared dev and Cowork links
- return distinct Cowork and Chat lifecycle links
- integrate plugin lifecycle ownership from main
- add back --template for plugin add agent
- preserve hidden command deprecation guidance
- support conversational WIQD EULA consent and task resumption
- repair staged transforms and eval regression failures
- verify installed Node runtime before backend readiness

## [0.25.0] — 2026-11-09

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- infer ConnectionVault for remote MCP references
- package preview connectors locally without provisioning
- add native marketplace setup command
- implement extension-owned marketplace setup
- make validation summaries concise and actionable
- add standalone Work IQ policy publication

### Fixes

- gate ConnectionVault authoring on DevPreview
- persist automatic offline package identity
- default marketplace setup to detected hosts
- address marketplace review findings
- preserve first-run scope and signal boundaries
- align marketplace setup with latest specification
- preserve public marketplace deployment boundaries
- align marketplace setup with public receipt contract
- retain container command constraints
- retain cleanup ownership and refresh setup verification
- avoid cmdlet loading during diagnostics protection
- preserve offline package path safety and Windows casing

## [0.24.0] — 2026-11-05

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Breaking Changes

- align validation with canonical agent runtime

### Features

- collect autofix inputs before applying repairs
- scope monitor requests to resolved project title
- fall back to Insights Agent v1 when v2 is unavailable
- add read-only incident diagnostics collection

### Fixes

- point agent monitor at Insights Agent v2 and route usage questions
- address monitor review findings
- preserve sanitized installer failure diagnostics
- preserve scoped monitoring when merging main
- isolate Windows diagnostics modules and sync main
- make Marketplace policy checks advisory

## [0.23.0] — 2026-11-02

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- add ten evidence-bound functional policy checks
- add policy repairability and autofix history
- prepare ZIP targets for live validation

### Fixes

- bind StoreOps evidence in host
- recover missing CLI before falling back
- require shared scope before sharing
- point lifecycle links to Cowork
- require title ID for Cowork links

## [0.22.0] — 2026-10-29

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- add ten evidence-bound functional policy checks

### Fixes

- bind StoreOps evidence in host
- recover missing CLI before falling back
- require shared scope before sharing

## [0.21.0] — 2026-10-26

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- publish daily alpha builds with a dev channel

### Fixes

- report optional setup failures as warnings
- prepare shared environments before sharing
- retain default provisioning environment path

## [0.20.0] — 2026-10-22

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- deliver opt-in CLI before workflow cutover
- promote catalog connectors to top-level wiqd connector
- expand Marketplace listing collection and preview
- add agent CI/CD setup workflows
- enable plugin direct publishing

### Fixes

- run on installed Eval CLI and update silently before runs
- add opt-in retained-generation fallback for failed CLI refresh
- require consumer range for retained fallback, centralize notice, add tests
- drop incomplete auth provider from eval manifest
- regenerate retained fallback description
- enforce retained consumer ranges and expose degraded state
- align retained fallback diagnostics
- count additional-namespace commands in ext show
- repair CI/CD packaging and plugin checks
- install the bundled VSIX
- support Windows launchers
- preserve recovery commands in table output
- sanitize JSON diagnostics
- sanitize diagnostics before bounding
- preserve sanitized recovery guidance
- address installer review findings
- preserve installer rollout compatibility
- preserve cancellation and provenance validation
- harden installer recovery
- make eval init idempotent
- hide eval init control fields
- address eval init review findings
- address follow-up review findings
- upgrade fx-core and gate devPreview connector packaging

## [0.19.0] — 2026-10-19

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- add OpenAPI custom connector authoring
- add Copilot autofix loop for Validation Next
- compose catalog connectors
- collect Marketplace listing evidence in plugin workflow
- retain validated inputs with reports
- add local Marketplace listing commands
- enable authenticated direct publishing

### Fixes

- preserve connector and export parity
- address connector authoring review feedback
- address connector feedback and integrate validation updates
- distinguish DA and Cowork skill limits
- match throttling before sign-in in the Work IQ error rules
- reuse listing input in shared Marketplace workflow
- reuse Marketplace audit result for offer creation
- address Partner Center review feedback
- keep Marketplace validation routing focused
- simplify v1 Marketplace listing collection
- simplify listing collection guidance
- ask listing questions sequentially with context
- order Marketplace collection and inspect IP context
- collect listing context before asking
- simplify listing confirmation flow
- address listing collection feedback
- retain listing assets with report inputs
- let listing command own reuse decisions
- show HTML reports as plain file URIs
- announce market listing collection before validation
- address listing feedback and report handoff

## [0.18.0] — 2026-10-13

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Breaking Changes

- retire CLI-managed host plugins

### Features

- expose tenant consistency diagnostics
- add standalone plugin catalog publish
- coordinate Azure OpenAPI servers
- run Manifest and Marketplace through runtime APIs

### Fixes

- reject trailing control characters in tenant groups
- harden publish dry-run safety
- validate manifest before publish
- route publish dry-run text through renderer
- avoid direct renderer console invocation
- clarify provider account login guidance
- treat Cowork plugin requests as in-scope plugin work
- exclude GitHub Copilot CLI plugins from M365 plugin routing
- execute auth checks and correct install routing
- explain invalid project path
- preserve invalid project path
- update expired managed eval CLI to 1.18.0
- reject unprovisioned deletion
- prevent MCP credentials in JSON output
- reject unsupported DA packaging references
- address packaging review findings
- validate selected publish manifest
- close packaging reference gaps
- replay bootstrap provenance to align plugin updates

## [0.17.0] — 2026-09-28

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Fixes

- converge imported plugin lifecycle review
- validate imported package identity
- make package identity authoritative
- align package identity guards
- align package guards across backends
- bind provision mocks to valid app id
- remove duplicate package validation contract
- complete lifecycle review corrections
- close lifecycle containment review gaps
- restore ATK package identity contract
- preserve explicit core app id presence
- keep package guards identical across backends

## [0.16.0] — 2026-09-24

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- support default response mode edits
- add delegated refresh-token CI authentication
- add target-specific CLI install guidance

### Fixes

- preserve relocated markdown links
- Correct agent-authoring guidance for editing, installing, packaging, provisioning, sharing, and publishing plugins
- use form-post login callback

## [0.15.0] — 2026-09-16

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- MCP-client backend for extension commands (Route A)
- interactive OAuth login for MCP client backends
- execute extension MCP client commands securely
- complete managed downstream CLI lifecycle
- add interim manual knowledge-source setup guidance
- add Worker Agent authoring workflow
- add frontier mode for extension environments
- support OpenAPI and MCP auth with TeamsFx SDK update

### Fixes

- preserve empty standalone plugins
- remove obsolete telemetry preflight
- use native broker on macOS
- enforce manifest subcommand option scoping
- enhance help handling for exec command and add related tests

### Changes

- add flag-aware agent skills reference and remove dead --expose-to-copilot

## [0.14.0] — 2026-09-04

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- manage isolated Work IQ and eval CLIs

### Fixes

- use canonical install recovery commands

## [0.13.1] — 2026-09-01

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Fixes

- harden failure isolation and unavailable-command fallback
- correct oauth/register binding and let add connector declare auth
- accept Copilot local marketplace installs

## [0.13.0] — 2026-08-28

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- The `wiqd plugin` lifecycle — `create`, `provision`, `share`, and `delete` — now runs inside wiqd itself instead of shelling out to a separate toolkit, so it starts faster and surfaces failures directly. These commands now ask for Microsoft 365 sign-in rather than a separate toolkit sign-in; use `wiqd auth login --interactive`.
- The built-in agent backend now covers the full lifecycle command surface, so `wiqd agent` and `wiqd plugin` behave consistently whether a command runs inside wiqd or through the Microsoft 365 Agents Toolkit. `wiqd doctor` reports the backend's health alongside its other environment checks.
- Extensions can declare MCP servers in their manifest, and wiqd aggregates them into the composed plugin so they load automatically when your host CLI installs it — no per-server registration and no separate plugin install. `wiqd ext show` lists the servers an extension contributes.
- `wiqd agent show` now runs through wiqd's built-in agent backend, so it works without the Microsoft 365 Agents Toolkit installed. Choose the environment to inspect with `--env`.
- Extensions can contribute Copilot skills, which wiqd composes into the plugin so they reach the host CLI without a separate install.
- Telemetry from the built-in agent backend now flows through wiqd's own consent-aware pipeline, so it honors your telemetry setting and is redacted for personal data and secrets like every other wiqd event.
- Shipped agent-authoring guidance now covers attaching Graph connectors, embedding agent skills, and adding MCP actions with `wiqd` commands, and documents which MCP authentication modes are supported. `wiqd agent add action` now requires explicit `METHOD /path` operation selectors.
- Extension manifests can declare `transformFailureNonFatal`, so a failed post-invocation transform degrades the render instead of failing a write command whose upstream work already succeeded; the `--json` envelope carries `transformFailed` so a consumer can tell that apart from having nothing to report. `@microsoft/wiqd-extension-sdk` adds a `./digest` export with `sha256File`, `sha256Fd`, and `readAndDigestFile` for size-capped SHA-256 hashing of a file or an already-open descriptor.
- `wiqd agent eval` adds `--judge-backend` and `--log-level`. The default `github-copilot` judge runs evaluations with no Azure setup, while `--judge-backend azure` opts into Azure OpenAI for GPT-5.x and o-series models and for custom `.prompty` evaluators. New reference material documents which evaluators work under each backend.
- default lifecycle to wiqd core

### Fixes

- When `wiqd update` fails, it now reports the real cause — a permission problem, a network failure, or an npm error — instead of generic installer boilerplate, and keeps the actionable recovery steps alongside it. The sanitized root cause appears in both the readable output and the `--json` envelope.
- `wiqd agent add auth --auth-type` now accepts an explicit set of values — `bearer-token` (the default), `api-key`, `oauth`, and the new `microsoft-entra` — and rejects anything else up front instead of failing partway through. `microsoft-entra` needs only `--scope`; it does not ask for authorization or token URLs.
- A command whose write already succeeded no longer reports failure when an optional display-only transform fails afterwards, so a formatting error can no longer make completed work look like it needs retrying.
- Commands are listed alphabetically in `wiqd --help` and in the command list shown after a parse error, so a command is easier to find.
- `wiqd auth login --interactive` now fails immediately with a clear message when it is not attached to a real terminal, instead of hanging with no visible prompt. It exits 2 with the stable JSON error code `AUTH_INTERACTIVE_REQUIRES_TTY`. The default non-interactive `wiqd auth login` is unchanged and still works headlessly in CI.
- Mocked runs of the plugin lifecycle now mirror what the real commands do, so offline previews and demos reflect actual behavior.
- report measured versions during CLI updates

### Performance

- Running `wiqd` with no arguments now lists the same commands as `wiqd --help`, and help renders about four times faster.

## [0.12.2] — 2026-08-14

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

_Maintenance release — no user-facing changes to the CLI, skills, or references._

## [0.12.1] — 2026-08-13

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

_Maintenance release — no user-facing changes to the CLI, skills, or references._

## [0.12.0] — 2026-08-11

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- Share an agent through a guided flow that helps you pick the target — one or more people, a mail-enabled security group, or your whole tenant — and inspects the project first so you confirm what will be shared before it happens

### Fixes

- `wiqd plugin import` and `wiqd plugin export` now refuse a plugin whose declarative agent references a file outside the plugin's own package, and stop on a corrupt source manifest instead of quietly importing without the agent. `wiqd plugin create` now tells a non-empty destination apart from an unreadable one and reports the real inspection error
- With the `devui` preview flag enabled (`wiqd config flags set devui true`), `wiqd devui start` now runs the server in its own visible console window on interactive, non-CI Windows runs unless `--no-window` is used; on macOS and Linux it still runs in the background. The new `wiqd devui stop` command shuts down servers started by this release cleanly. The server no longer holds a lock on its own install directory, so upgrades and uninstalls are not blocked. When upgrading from an earlier release, if a DevUI server is already running and the installer reports a locked file, end the `node` process listening on port 7317 or reboot, then retry. If its preferred trace port is busy, DevUI now listens on a free port and prints the exact `workiq config set otlpEndpoint=...` command needed to point tracing at it
- Validate agents against declarative agent manifest v1.7 and v1.8, and offer both when completing the `$schema` field. Validation selects its rules from the manifest's `version` field — set `version` to pin a schema version; `$schema` drives editor completion and hover only

### Changes

- Agent authoring guidance now covers the `EmailActions` and `MeetingActions` capabilities, which require declarative agent manifest v1.8 or later, and no longer pins a "latest" manifest version anywhere — it explains how to look up the current published version instead, so the guidance stays correct as new versions ship

## [0.11.0] — 2026-08-03

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- Build a plugin end to end with the `wiqd plugin` commands, including OpenPlugin import and export
- Sign in to Microsoft 365 directly through `wiqd auth login`, so authentication no longer needs a separate CLI installed

### Fixes

- Report upstream tool timeouts clearly, with recovery guidance that matches the actual failure
- Accept an agent-relayed EULA consent without naming a version, and accept more natural URL phrasing
- Recognize an agent project even when its marker file name differs in casing
- Honor the EULA you accept during install, so the installer finishes setting up the Copilot plugin
- Refresh the Copilot and Claude plugin during `wiqd update`, so skills no longer go stale after an upgrade
- Fix 26 defects across the `wiqd plugin` lifecycle, so `plugin create` no longer overwrites an existing provisioned project
- Route a standalone plugin request to the plugin commands instead of agent scaffolding, and restore the skill description so Copilot reliably picks up wiqd in a conversation

## [0.10.0] — 2026-07-30

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Fixes

- Fail fast with sign-in guidance before tenant-backed commands

## [0.9.0] — 2026-07-29

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- Check for prerequisite CLIs and offer a consent-gated install
- Notify you when a newer release is available, show what changed after an update, and browse version ranges with `wiqd changelog --from/--to`

### Fixes

- Seed extensions on first run, and repair them from the doctor, when a post-install step is blocked
- Install the evaluation and Work IQ extensions as first-class dependencies
- Scope the doctor's antivirus exclusion advice to the project instead of a whole drive
- Distinguish active from installed extensions in `wiqd ext list`, with clearer version reporting
- Report upstream and precondition failures with actionable diagnostics
- Describe the `wiqd agent add` command group properly in help output
- apply --log-level to the shared logger before command actions

## [0.8.0-rc.1] — 2026-07-22

> **Public preview.** wiqd is in preview; commands, output, and packaging may change before general availability.

### Features

- Scaffold declarative agent projects from built-in templates
- Add OpenAPI actions, skills, and authentication to an agent from the CLI
- Validate agent manifests offline and check publish readiness before you ship
- Provision an agent to a named environment and get its Copilot deep link
- Package, share, inspect, publish, and delete agents across their full lifecycle
- Initialize and run scored agent evaluations with concurrency and threshold controls
- Ask, list, and monitor deployed agents from the terminal with structured output
- Launch a local browser DevUI to build, debug, and evaluate agents on your machine
- Drive the full build, improve, preview, and publish lifecycle from one guided Copilot skill
- Create and edit agents safely with project checks and read-before-write safeguards
- Generate and analyze evaluation suites with approval gates that protect the quality bar
- Guide partners from a validated package through listing, certification, and go-live
- Sign in, sign out, and inspect authentication across active extensions
- Check for and install updates by version or channel, with dry-run support
- Read installed release notes by version in text, JSON, or Markdown
- Activate extensions and install Copilot, Claude, and editor integrations
- Submit and browse product feedback from the CLI, with optional context
- Emit versioned JSON success and error envelopes for scriptable use
- Generate shell tab completion for Bash, Zsh, PowerShell, and Fish
- Ship schemas and guides for extension manifests, OpenAPI, MCP, and OAuth
