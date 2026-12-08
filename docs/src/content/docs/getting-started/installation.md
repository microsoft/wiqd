---
title: Installation
---

# Installation

WIQD is the agentic experience for building Microsoft 365 Copilot plugins end
to end. The **WIQD coding-assistant plugin** installed below supplies guided
workflows; the **Microsoft 365 plugin you create** is a separate app package
that composes skills, connectors, and optional declarative agents. See
[Quickstart](/getting-started/quickstart/) to build your first one.

WIQD supports two alternative installation paths:

| Path                     | Start here when                                                              | Installs                                                                                 |
| ------------------------ | ---------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| **Plugin-first agentic** | You want to begin in GitHub Copilot CLI, Claude Code, or Antigravity CLI       | The public WIQD plugin from Awesome Copilot or [`microsoft/wiqd`](https://github.com/microsoft/wiqd) |
| **Installation script**  | You want direct `wiqd` shell commands and VS Code validation | The WIQD CLI, optional VS Code extension, and public plugin for detected native hosts |

**Using a sandbox?** WIQD needs to read settings and extension information
from `~/.wiqd` (`%USERPROFILE%\.wiqd` on Windows) and write there when it saves
changes. If the sandbox blocks a step, allow the file or network access that step needs.

## Path 1: Install from the marketplace

Install a supported agent host first:

- [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/install-copilot-cli)
- Claude Code
- [Antigravity CLI](https://antigravity.google/docs/plugins) (`agy`)

Then install the public WIQD plugin with your chosen host's native commands.

### GitHub Copilot CLI

Install WIQD from the built-in Awesome Copilot marketplace:

```text
copilot plugin install wiqd@awesome-copilot
```

Alternatively, add the WIQD marketplace and install the same public plugin:

```text
copilot plugin marketplace add microsoft/wiqd
copilot plugin install wiqd@wiqd
```

### Claude Code

```text
claude plugin marketplace add microsoft/wiqd
claude plugin install wiqd@wiqd
```

### Antigravity CLI

Antigravity installs GitHub plugins directly from a repository root:

```text
agy plugin install https://github.com/microsoft/wiqd
```

This requires a published Antigravity-compatible WIQD artifact at that root.
The installed native identity is `wiqd`, not `wiqd@wiqd`. Antigravity's documented
global installation directory is `~/.gemini/config/plugins/wiqd`; workspace
`.agents/plugins` is separate. There is no custom marketplace-registration or
GitHub subdirectory argument to add.

If the WIQD CLI is already installed, `wiqd marketplace setup` detects all
supported installed hosts, including `agy`. Use
`wiqd marketplace setup --host antigravity` to select only Antigravity, or add
`--dry-run --json` to inspect the plan. This explicit command installs only the
public plugin, not your complete WIQD environment. The installation script does
not acquire Antigravity or invoke this setup command automatically. See
[`wiqd marketplace setup`](/cli/marketplace-setup/) for verification, refusal,
and repeated-setup behavior.

Antigravity 1.5.12 reports the native source label `antigravity`, not the original
repository URL. Setup can confirm installation and enablement without claiming
repository-origin verification. An otherwise-valid existing installation is left
unchanged with an explicit origin-unavailable result; it is not overwritten or
adopted as verified public content.

Start a new host session after installation. Marketplace installation does not
install the `wiqd` CLI, and you do not need the CLI to begin agentic or
file-based authoring. If you later need direct lifecycle commands, use the
separate [installation-script path](#path-2-use-the-installation-script).

When a skill workflow needs the CLI and cannot find it, WIQD asks for approval to
install the CLI prerequisite (or repair a broken installation). This CLI-only
recovery leaves your marketplace plugin and VS Code extension unchanged. After
installation, the skill verifies the CLI and resumes your original request in the
same session. Authentication and EULA acceptance remain separate consent steps.
If you decline or installation is blocked, local file-based work may continue,
but online operations such as Work IQ feedback queries remain blocked.

Before a skill runs ordinary WIQD CLI commands, it checks the installed CLI
against the latest published stable version in the plugin's declared CLI
single `major.minor` line (`~X.Y.0`), independently of the plugin version. If the local CLI is
older, the skill shows the exact update and asks before installing it. If the
local CLI is newer, it warns and continues without downgrading. Missing or
invalid declarations and failed npm/version checks block CLI commands. This
check does not establish authentication, EULA acceptance, or other prerequisites.
The skill resolves an absolute CLI launcher, checks that launcher, and uses the
same path for subsequent commands. An ambiguous alias or function blocks the
check rather than being treated as a missing installation.

### Migrating from a CLI-composed plugin

The WIQD CLI no longer exposes host-plugin management commands. The installer
can migrate a proven WIQD-owned local marketplace to the public source, but
stops on unverified local ownership or a conflicting requested marketplace
binding. Other remote registrations stay untouched and do not block installation.
It never deletes your plugin source directories. Extension activation does not
change host plugins.

Copilot may report that uninstall disabled a local live plugin without removing
its files. The installer handles that specific WIQD state by unregistering the
owned local marketplace without force, then installing the public plugin. Other
plugins that reference the marketplace still block migration, even if disabled.

Use an up-to-date host so the installer can verify the installed plugin's source.
If it cannot verify an existing `wiqd@wiqd` installation, it stops plugin changes
and asks you to resolve the installation rather than replacing it blindly.

Before switching an existing installation, inspect your chosen host's native
plugin and marketplace inventory to identify the actual source. An old local
deployment may share the WIQD plugin name with a public marketplace plugin; the
name alone does not prove the source is correct. Use the host's native uninstall
flow for that old deployment, remove or rebind its old local marketplace entry,
then follow the marketplace commands above. Start a new host session. Do not
delete configuration directories or run a blanket cleanup.

The `wiqd component plugin` subtree, `wiqd install plugin`,
`wiqd uninstall plugin`, and `wiqd install --status` have been removed.
Bare `wiqd install` no longer installs a plugin. VS Code remains managed with
`wiqd component vscode install|uninstall|info`; `wiqd plugin create` and other
Microsoft 365 business-plugin commands are unchanged.

## Path 2: Use the installation script

Install a supported Node.js/npm environment first, then use the script to install
the `wiqd` CLI and retained integrations:

### macOS / Linux

```bash
curl -fsSL https://aka.ms/wiqd/install.sh | bash
```

:::tip
For a review-before-run approach:
```bash
curl -fsSL https://aka.ms/wiqd/install.sh -o install-wiqd.sh
cat install-wiqd.sh      # review the script
bash install-wiqd.sh     # run it
```
:::

### Windows (PowerShell)

:::note[PowerShell 7+ required]
Work IQ Dev Tools require **PowerShell 7 or later**. Run the installer from `pwsh` — not the built-in Windows PowerShell 5.1 (`powershell.exe`), which the installer refuses up front. If you don't have PowerShell 7 yet:

```powershell
winget install Microsoft.PowerShell
```

Then open a new `pwsh` session and run the one-liner below.
:::

```powershell
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') }"
```

:::tip
For a review-before-run approach:
```powershell
irm "https://aka.ms/wiqd/install.ps1" -OutFile install-wiqd.ps1
Get-Content install-wiqd.ps1   # review the script
.\install-wiqd.ps1             # run it
```
:::

The installer will:

1. **Verify Node.js/npm** — requires launchable Node.js 24.15+ and npm from the
   caller's current `PATH`. The installer never provisions a runtime, selects a
   version manager, elevates, or changes shell profiles.
2. **Install `wiqd`** — installs the exact compatible npm package set from the
   configured npm registry, or an explicitly supplied compatible tarball
3. **Verify** — confirms `wiqd --version` works, then `wiqd doctor` reconciles managed
   extension owners and reports targeted remediation when needed
4. **VS Code extension** — installs the Work IQ extension for real-time validation

5. **Host integrations** — installs or updates the public plugin for detected
   Copilot and Claude hosts, and the public WIQD skill for an existing OpenCode
   host. It never installs these hosts. Use `-SkipPlugin` (PowerShell) or
   `--skip-plugin` (Bash) to skip this step.

Conflicting plugin sources require manual resolution; forcing a CLI reinstall
does not bypass plugin ownership checks. A plugin failure leaves the verified
CLI installed and reports a setup warning with recovery guidance.

Successful bootstrap installs record their hosted installer in
`~/.wiqd/install-method.json`. `wiqd update` reuses that installer to upgrade,
downgrade, or repair the CLI and its extension packages. Plugin updates follow
the installer's defaults; `wiqd update --skip-plugin` skips that work without
disabling installed plugins. If your install
predates this marker, rerun your intended bootstrap once with `-SkipPlugin`
(PowerShell) or `--skip-plugin` (Bash). Missing provenance uses the public
installer; invalid provenance requires rerunning the intended bootstrap rather
than silently switching sources.

### OpenCode: public WIQD skill

Install OpenCode yourself before running the WIQD installation script.
WIQD detects an existing `opencode` application on `PATH`; a missing host is
skipped without downloading or installing OpenCode. The integration uses
[OpenCode Agent Skills](https://opencode.ai/docs/skills/), not Copilot/Claude
marketplace commands or an OpenCode JavaScript plugin.

The host must support this documented, read-only path query:

```text
opencode debug paths config
```

The installer uses the returned global config directory and your existing `tar`
extractor. On a default profile, the skill is
`~/.config/opencode/skills/wiqd/SKILL.md`, including on Windows; the host-reported
path takes precedence over that example. The complete published public skill,
including its references, workflows, and assets, comes from
`microsoft/wiqd`.
No host configuration, other skills/plugins, project files, or dependencies are
rewritten. There is no JavaScript bridge or MCP registration.

Start a new OpenCode session and use `@wiqd`. A successful installer result
verifies deployed files, not that an existing session reloaded the skill or
that CLI authentication and other workflow prerequisites are ready.
OpenCode permissions or a project skill with the same ID can affect discovery.

Rerun the same public WIQD installer to refresh the skill; `wiqd update` follows
that installer policy unless `--skip-plugin` is selected. Local CLI extension
activation does not recompose it.

With WIQD already installed, you can separately run:

```text
wiqd marketplace setup --host opencode
wiqd marketplace setup --host opencode --dry-run --json
```

This explicit command installs a missing public skill or verifies and skips an
unchanged owned one; it does not refresh existing content. Dry-run performs no
download or writes. A missing explicitly selected OpenCode exits 2, and setup
failures exit 1, unlike the installer's optional-integration exit 3. It never
installs OpenCode or a private profile. See
[marketplace setup](/cli/marketplace-setup/#opencode-agent-skills).

Both entry points record the public source,
archive SHA-256, and installed file/directory digests in
`<config>/skills/wiqd/.wiqd-opencode.json`.
Inspect that marker and the host-reported path to identify this installation.

Setup refuses linked config paths and unmarked, linked, or user-edited `wiqd`
directories, even with Force. Preserve or move custom content and resolve the
reported path before retrying. Download,
extraction, unsupported path-query, and ownership failures leave the CLI
installed but report incomplete optional setup (exit 3); follow the reported
cause and rerun. Missing `tar` is a prerequisite to resolve yourself.
If an interrupted attempt leaves `<config>/skills/.wiqd-opencode.lock`, ensure
no installer is running and inspect the interrupted attempt before removing
that exact lock file. Retained recovery paths must not be deleted blindly.
On Windows, setup briefly retries a file-locked atomic skill replacement without
downloading again. Persistent lock or permission errors still report incomplete
setup; resolve access to the reported path before rerunning, without deleting
unfamiliar content or disabling ownership checks.

To uninstall this public integration manually, first inspect the ownership
marker and preserve any changes you want to keep, then remove only
`<config>/skills/wiqd`. Never remove the config directory, its global `skills`
directory, or unrelated plugins. WIQD does not expose a new host-plugin status
or uninstall command. Skip plugin work on later installer/update runs if you
do not want the public skill installed again.

## After installation

After installation, start with a standalone plugin. These documentation examples
explicitly select `dev`; the installer's printed Quick Start still selects `local`,
and actual CLI defaults are unchanged.

```text
wiqd plugin create --name my-plugin
cd my-plugin
wiqd plugin validate --mode source --env dev
wiqd plugin provision --env dev
```

Source checks are offline and cover the saved declarative-agent component when
present, not the entire plugin. Bare `wiqd plugin validate` instead defaults to
package mode and uploads an existing ZIP. After packaging, pass its returned path
with `wiqd plugin validate --mode package --package-file "<zip>"`.

Sign in with `wiqd auth login --interactive` before provisioning. The `dev`
environment is provisioned to your Microsoft 365 tenant; it is not an offline
deployment.

If host-plugin installation succeeded, start a new host session; no reinstall is
needed. If skipped or no host was detected, install the marketplace plugin
manually. For a fresh Copilot installation, the installer uses
`wiqd@awesome-copilot`. Copilot resolves its built-in Awesome Copilot marketplace;
the installer does not inspect, add, or rebind it. If native inventory verifies one enabled,
installed `wiqd@wiqd` deployment from `microsoft/wiqd`, bootstrap and
`wiqd update` update that identity in place without adding the Awesome Copilot
copy. An uncertain, disabled, duplicate, or non-installed canonical deployment
stops public plugin work before changes; inspect the host's plugin and
marketplace settings with `copilot plugin list --json` and
`copilot plugin marketplace list --json`, resolve the state yourself, and retry.
Use `-SkipPlugin` (PowerShell) or `--skip-plugin` (Bash) for CLI-only installation.
The installer does not switch, enable, or remove public deployments for you.

Claude continues to use `wiqd@wiqd` from `microsoft/wiqd`. WIQD does not manually
remove or rewrite remote plugins or marketplaces. Unverified Claude bindings
are handed to Claude's native marketplace-add command with a warning; if it
fails, plugin installation stops. Plugin detection uses the host's native
inventory, not a fixed manifest-file layout. If a host is unavailable but a
WIQD cache directory remains, restore that host and inspect its plugin inventory
before retrying the installer. If installation failed, follow the reported
remediation and retry. Success confirms the native install command completed,
not that individual skills were tested.
See [Build a Plugin](/getting-started/build-a-plugin/) for the complete workflow.

## Pass parameters to the bootstrap installer

The script-block-wrapped form `iex "& { $(irm 'URL') } -Flag"` is what makes it possible to append parameters that actually bind to the installer's `param()` block.

:::caution
**Don't use `iex (irm 'URL') -Flag`.** That bare form silently drops every appended parameter — `-Flag` falls onto the outer scope's `$args` and never reaches the installer. Always wrap with `iex "& { $(irm 'URL') } ... "` when you need to pass any flag.
:::

### Supported flags

| PowerShell flag | Bash equivalent | Description |
|-----------------|-----------------|-------------|
| `-SkipVSCode` | `--skip-vscode` | Skip the VS Code extension install step |
| `-SkipPlugin` | `--skip-plugin` | Skip all host-plugin installation, update, and migration work |
| `-Insiders` | `--insiders` | Install the extension in VS Code Insiders |
| `-Force` | `--force` | Reinstall even if components are already present |
| `-Tarball <path>` | `--tarball <path>` | Install one explicit compatible `@microsoft/wiqd` `.tgz`; all verification and integrations still run |
| `-Version <version>` | `--version <version>` | Specific wiqd version to install. Accepts a concrete version or an npm dist-tag such as `preview` or `latest`. With no override, the installer resolves `latest` once and installs that exact version, regardless of its own release stamp. |
| `-Channel <channel>` | `--channel <channel>` | Select `latest`, `preview`, or `dev`. The `dev` channel uses npm's `alpha` tag; `alpha` is accepted as a compatibility alias. Cannot be combined with the version flag. Defaults to `latest`. |

### Daily development builds

The `dev` channel installs experimental snapshots of validated `main`, published
daily under the npm `alpha` tag. The name `dev` is a WIQD alias, not another
npm dist-tag.
For example, stable `0.19.0` is followed by
`0.20.0-alpha.20261022.123456`; the corresponding stable `0.20.0` sorts after
that alpha. Installing alpha never changes what other users receive from
`latest`.

```powershell
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -Channel dev"
```

```bash
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --channel dev
```

Alternatively, use `npm install -g @microsoft/wiqd@alpha`, or update an existing
installation with `wiqd update --channel dev`. Check availability with
`wiqd update --channel dev --check --json`.

The installer maps `dev` to npm `alpha` and resolves it to one exact version.
The older `--channel alpha` / `-Channel alpha` spelling continues to work.
If the tag cannot be
resolved, it stops with an error rather than silently installing stable.
No-argument updates still select `latest`; select `dev` explicitly each time.
Automatic update notices never recommend an alpha target, even when you already
run an alpha build or the registry's `latest` tag returns one. A newer stable
release can still be recommended. To update to alpha, explicitly select
`--channel dev` (or the `alpha` alias), or pin the exact alpha version with
`wiqd update --version <version>`.
To return to stable, run `wiqd update --channel latest`, or pin a specific
stable version with `wiqd update --version <version>`.

If the CLI installs successfully but a plugin or VS Code extension cannot be set
up, the installer shows a warning and continues the remaining optional setup.
This includes a missing bundled VS Code extension file or a failed extension
installation. You can keep using `wiqd`; follow the displayed
guidance and rerun the installer to retry the optional setup. Use `-SkipPlugin`
or `-SkipVSCode` (Bash: `--skip-plugin` or `--skip-vscode`) if you do not need
those integrations.

For plugin file-lock or access-denied errors, the installer provides this guidance:

> Plugin files may be locked or inaccessible. Close other running Copilot or Claude sessions, then retry from a regular terminal. If the error persists, check write access to the path reported above.

A failed native operation does not establish whether the plugin is still
installed or was removed; inspect the host's plugin settings if needed, then
rerun the installer.

### Examples

**PowerShell (Windows):**

```powershell
# Install without VS Code extension
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -SkipVSCode"

# Install for VS Code Insiders
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -Insiders"

# Force reinstall AND skip VS Code (combine flags)
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -Force -SkipVSCode"

# Pin to a specific version
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -Version '0.1.9'"
```

**Bash (macOS/Linux)** — uses `bash -s --` to pass parameters to the script via stdin:

```bash
# Install without VS Code extension
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --skip-vscode

# Install for VS Code Insiders
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --insiders

# Force reinstall AND skip VS Code (combine flags)
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --force --skip-vscode

# Pin to a specific version
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --version 0.1.9
```

## npm

`wiqd` is published to public npm as [`@microsoft/wiqd`](https://www.npmjs.com/package/@microsoft/wiqd). The one-liner installers above are still the recommended path because they also verify readiness and reconcile optional integrations, but they require Node/npm to be installed first. A manual install works too:

```bash
npm install -g @microsoft/wiqd
```

If the installer reports `E404`, either the requested `wiqd` version or one of its dependencies is unavailable from the registry identified by the installer. Follow the attributed message: for public npm, use the printed recovery command after the package is published; for a configured registry, fix or update that registry and re-run the installer.

## EULA acceptance during updates

CLI releases do not by themselves require you to accept the EULA again.
For registry installations, the installer reuses acceptance of the
same agreement identity and terms version, including acceptance from an older
CLI. The CLI target need not match the installer's release stamp: a `1.3`
installer can install the replicated feed's `latest` `1.2` without prompting
again when the installer's terms are already accepted. Changed terms require fresh consent.

Older CLIs that omit EULA version fields can reuse accepted terms after a
read-only CLI-version check against known stable releases: `0.7.0`, `0.7.1`,
`0.9.0`–`0.11.0`, `0.12.0`–`0.12.2`, `0.13.0`, `0.13.1`, and minor releases
`0.14.0`–`0.25.0`. These releases share terms version `2`. Unlisted patches,
prereleases and unknown versions are not inferred. No new consent is recorded.

Reusing acceptance does not record new consent. The installed CLI checks its own
agreement identity and terms version before product commands; different terms
remain unaccepted. A fresh unattended installation without prior acceptance
still stops before installation. Local test tarballs must be paired with their
matching installer to reuse acceptance unattended.

Fresh interactive consent is recorded only when the installed CLI reports the
same agreement identity and terms version that the installer presented. If its
terms differ or cannot be verified, setup leaves acceptance unchanged and asks
you to run `wiqd eula accept wiqd` to review the installed CLI's terms.

## Install from an assistant conversation

The WIQD marketplace plugin and CLI are separate installations. If the CLI is
missing or older than the plugin's selected published stable version, a
human-attended assistant can complete setup in the conversation even when its
shell has no interactive terminal:

1. The assistant checks that supported Node.js/npm (and PowerShell 7 on Windows)
   already exist, selects the exact newest published version in the plugin's
   single declared minor line (`~X.Y.0`), shows the
   commands, and asks permission to install or repair it. It does not install
   Node/npm or treat your original product request as installation permission.
2. With your approval, it acquires `@microsoft/wiqd@<exact-version>` through npm
   from a temporary directory, resolves the absolute launcher in that npm global
   prefix, and verifies the selected CLI version. This is not EULA acceptance.
3. If current WIQD terms are not already accepted, it displays the terms URL and
   current content version returned by that CLI, then asks you to choose
   **Agree and continue** or **Decline**, in your language, with no default
   agreement. You do not need to type a statement, version or URL.
   Only agreement to this specific question authorizes
   `wiqd eula accept wiqd --yes --json`; permission to install alone does not.
   The assistant rechecks the CLI and terms before executing; changed terms
   require a new confirmation. It does not construct a consent phrase for you.
4. It verifies current host acceptance, completes the same-version platform
   installer with `-SkipPlugin -SkipVSCode` (or `--skip-plugin --skip-vscode`),
   and verifies the recovered CLI before continuing your original request.
   The installer uses the same verified launcher even if it is missing from
   PATH or shadowed by an older installation. Any alias/PATH binding is limited
   to this setup invocation; your profile and persistent PATH stay unchanged.

Work IQ/Eval terms, authentication and tenant permissions remain separate.
Existing working installations need not be reinstalled merely to accept current
host terms. Failed acceptance or setup is reported as a blocker, not success.

You can decline or cancel either permission. The assistant stops the pending
operation and reports any installation already completed; it does not pretend
to roll back those changes. An unattended session without a responding human
cannot newly obtain this consent. Missing or ambiguous replies do not count as
agreement. The following CI path requires its own explicit job-owner
authorization; conversation approval does not grant unattended or downstream consent.

### Work IQ conversation

Work IQ's independent agreement has a separate conversational acceptance flow.
Scoped product/legal approval, including CI use, is separate from WIQD's
host-only approval. Decision acceptance does not establish release readiness
or authorize an individual acceptance operation.

Before every real command that uses Work IQ, including direct requests and
commands inside other workflows, the assistant checks Work IQ EULA status.
If already accepted, it continues without asking or accepting again. Otherwise
it pauses the command and follows the confirmation flow below rather than
running the command first and waiting for an EULA error. This covers Work IQ-backed
commands under both `wiqd agent` and `wiqd plugin`, not unrelated commands,
help or mock runs. Missing or invalid status evidence stops dependent work.

For an explicitly requested mock run, use the global `--mock` flag (or the
verified test launcher that injects it), not `WIQD_MOCK=true` alone. These
commands skip proactive EULA status and consent checks; an already-observed
unaccepted host or unresolved downstream tool does not prevent explicit mock
execution. Mock success records no agreement, and EULA acceptance remains
forbidden in mock mode. Never switch a real request to mock to bypass a gate;
an actual EULA gate still stops execution.

The assistant verifies the selected CLI's Work IQ gate and manifest support.
Both the initial tokenless gate probe and its post-reply recheck run without a
pseudo-terminal, with stdin closed and stdout captured; `--json` alone does not
disable terminal confirmation. If the assistant cannot guarantee this execution
mode, it stops instead of opening or automating a terminal prompt.
It shows the independent terms link (disclosing if full text is unavailable), and
offers **Agree and continue** / **Decline** without default agreement. Installation
or host acceptance is not Work IQ consent. After a clear affirmative reply it
rechecks the same launcher, tool, terms URL and opt-in before invoking
`wiqd eula accept workiq --yes --json`. A changed installation or agreement
requires a fresh choice; missing/ambiguous replies, refusal or cancellation stop.

Successful native command completion alone is not proof of accepted state.
The assistant separately verifies Work IQ through `wiqd eula status --json`
before resuming only your already-authorized original task. Failure, uncertainty
or a repeated gate stops without automatically repeating acceptance.
Eval retains the existing complete-human-phrase relay outside CI/mock.
For separately authorized CI acceptance and exact result checks, see
[Work IQ explicit acceptance](/getting-started/ci-cd-pipelines/#work-iq-explicit-acceptance).

## Fresh CI runners: explicit WIQD terms acceptance

Provision Node.js 24.15.0+ and npm first. Select an exact approved WIQD version
that supports `--yes`; npm-only acquisition makes the CLI available before
acceptance. The job owner must review [WIQD's current terms](https://aka.ms/wiqd/eula)
and authorize this operation, including any terms changes when selecting a new
candidate. Installation, CI detection, or a blocked command never supplies consent.

**PowerShell 7:**

```powershell
$version = '<approved-exact-version>'
npm.cmd install -g "@microsoft/wiqd@$version" '--loglevel=error'
if ($LASTEXITCODE -ne 0) { throw 'WIQD installation failed' }
$prefix = npm.cmd prefix -g
if ($LASTEXITCODE -ne 0) { throw 'npm prefix resolution failed' }
$launcher = (Resolve-Path -LiteralPath (Join-Path "$prefix".Trim() 'wiqd.cmd') -ErrorAction Stop).Path
$installed = & $launcher --version --no-banner
if ($LASTEXITCODE -ne 0 -or "$installed".Trim() -ne $version) {
    throw 'Wrong or unavailable WIQD launcher; inspect PATH and npm prefix'
}
& $launcher eula accept wiqd --yes --json
if ($LASTEXITCODE -ne 0) { throw 'WIQD terms acceptance failed' }
$status = & $launcher eula status --json | ConvertFrom-Json
$code = $LASTEXITCODE
$report = if ($code -eq 0 -and $status.status -eq 'success') {
    $status.data
} elseif ($code -eq 2 -and $status.status -eq 'error' -and $status.exitCode -eq 2 -and
    $status.error.code -eq 'EULA_STATUS_BINARY_UNRESOLVED' -and
    @($status.error.data.tools | Where-Object state -eq 'binary-unresolved').Count -gt 0) {
    $status.error.data
} else { throw 'EULA status inspection failed' }
if ($report.wiqd.tool -ne 'wiqd' -or $report.wiqd.state -ne 'accepted' -or
    $report.wiqd.cliVersion -ne $version) {
    throw 'Current WIQD terms are not accepted'
}
```

**Bash:**

```bash
set -e
version='<approved-exact-version>'
npm install -g "@microsoft/wiqd@$version" --loglevel=error
prefix=$(npm prefix -g)
launcher="$prefix/bin/wiqd"
test -x "$launcher"
test "$("$launcher" --version --no-banner)" = "$version"
"$launcher" eula accept wiqd --yes --json
code=0
status=$("$launcher" eula status --json) || code=$?
printf '%s' "$status" | node -e '
let text=""; process.stdin.on("data", c => text += c);
process.stdin.on("end", () => {
  const j=JSON.parse(text), code=Number(process.argv[1]);
  const report=code===0 && j.status==="success" ? j.data :
    code===2 && j.status==="error" && j.exitCode===2 &&
    j.error.code==="EULA_STATUS_BINARY_UNRESOLVED" &&
    j.error.data.tools.some(t=>t.state==="binary-unresolved") ? j.error.data : null;
  process.exit(report?.wiqd.tool==="wiqd" && report.wiqd.state==="accepted" &&
    report.wiqd.cliVersion===process.argv[2] ? 0 : 1);
});' "$code" "$version"
```

Keep using that absolute launcher for your intended local product command:
`& $launcher plugin show --path <existing-plugin-project> --json` in PowerShell,
or `"$launcher" plugin show --path <existing-plugin-project> --json` in Bash, before any authorized
tenant operations. Acceptance releases only the host gate, not authentication,
project validation, or Work IQ/Eval agreements. A fresh npm install can return
status exit 2 because a downstream managed binary is not yet installed; only the
specific error report above permits independent host observation.

`--yes` accepts current WIQD terms without a prompt or consent phrase, in CI,
non-TTY or TTY. It stores the terms identity/version, URL, timestamp and
`explicit-yes` method as mutable local evidence, not authenticated identity or
proof of organizational authority. Repeats preserve prior evidence. Store failure
returns 1 / `EULA_STORE_WRITE_FAILED`; mock, downstream/unknown selectors and
combinations with consent/stamp refuse with 2. Without `--yes`, existing typed
confirmation/human relay and CI refusal remain.

If full installer setup is needed afterward, select that same exact candidate
with `-Version` / `--version` (or its verified tarball). The installer verifies
prior acceptance against the selected candidate. An older accepted CLI cannot
prove changed target terms. Fresh unattended web installation without prior
acceptance still refuses; do not run it as the first bootstrap step.
Installer `-Force` / `--force` means reinstall, not EULA consent. There is no
acceptance `--force` alias or supported installer acceptance switch.

## Verify Installation

```bash
wiqd --version
wiqd doctor
```

The `doctor` command checks the CLI and installed extensions, repairs managed
extension installations when needed, and reports remaining health or EULA warnings.
Optional extension warnings do not mean the CLI installation failed.

## Update

Re-run the installer with the `--force` flag to update to the latest version:

```bash
# macOS/Linux
curl -fsSL https://aka.ms/wiqd/install.sh | bash -s -- --force

# Windows (PowerShell)
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') } -Force"
```

## System Requirements

| Requirement | Minimum | Notes |
|-------------|---------|-------|
| Node.js | 24.15+ | Must already be launchable from the caller's `PATH` |
| npm | (bundled with Node.js) | Included with Node.js 24+ |
| OS | Windows 10+, macOS, Linux | All platforms supported via installer scripts |
| Internet | Required | For package downloads |

## Troubleshooting

### wiqd can't find Node.js

If `wiqd` fails with:

```
✗ wiqd: Node.js 24.15+ is required but no node executable was found.
  Already installed? Add it to PATH, or set WIQD_NODE to its full path.
  Not installed? Get it from https://nodejs.org, then re-run wiqd.
```

then a developer worktree launcher could not locate Node. Published global,
local, and npm-exec launchers are npm-owned and use the caller's working
Node/PATH environment; `WIQD_NODE` and an install-time recorded interpreter do
not apply to published-package launchers.

On Windows, the bootstrap removes only the selected npm prefix's `wiqd.ps1` so
restrictive execution policy selects npm's `wiqd.cmd`. If `wiqd` is blocked
after a direct npm install, try the `.cmd` launcher and repair PATH rather than
editing launcher bytes:

  ```
  '"node"' is not recognized as an internal or external command,
  operable program or batch file.
  ```

`node --version` in PowerShell may differ from the Node used by `wiqd.cmd`.
The npm launcher prefers `node.exe` beside itself; otherwise CMD searches the
current directory before PATH. Step 1 checks bootstrap Node/npm; Step 3 uses
the installed launcher's `wiqd doctor` to check WIQD's actual runtime.
If it reports unsupported Node, update the executable it names or correct its
lookup, then retry. `wiqd.cmd doctor --json` reports the actual Node version and
`executablePath`; incompatible extension packages are not necessarily missing.
If npm installation succeeded, fixing the selected Node normally lets you rerun
doctor without reinstalling WIQD. Switching a Node manager's global prefix may
instead require installing WIQD in that new prefix.
The installer does not change your Node manager, PATH, or npm launcher contents.

For published installs, fix the caller environment:

```powershell
# 1. Put Node back on PATH — usually just opening a new terminal after your
#    version manager's shell hook is installed.
node --version

wiqd.cmd --version
```

```bash
# 1. Put Node back on PATH
node --version

wiqd --version
```

Developer `scripts/install.ps1 -Local/-Worktree` launchers retain their separate
WIQD-owned fallback behavior. If no Node is installed at all, install Node 24.15
or later from [nodejs.org](https://nodejs.org) and re-run the installer.

The installer warns if this shell's normal `wiqd` command is missing or resolves
elsewhere, even when the selected npm launcher passed verification.
If a different prefix still wins after reinstall, compare `npm prefix -g` with
every resolved launcher (`Get-Command wiqd -All` on PowerShell or
`type -a wiqd` on Bash). Remove or reorder the stale prefix manually. Bootstrap
does not scan or delete launchers outside the selected npm prefix.

### Update installed the package but could not verify the command

After installation, `wiqd update` automatically checks the npm package version
and launches the `wiqd` executable resolved from its inherited PATH with
`--version --no-banner`. This adds no confirmation prompt. Success requires
both versions to match the exact requested target.

If installation completes but verification fails, the command returns exit 1
and reports the available npm executable, global prefix, package version, and
PATH launcher/version. `--json` returns `UPDATE_VERIFICATION_FAILED`, with
`error.installationCompleted: true` and observations in `error.verification`.
The package may already have changed; the command does not roll it back.
This also applies when channel installation succeeded but an exact target could
not be determined independently.

Compare the reported paths with `Get-Command wiqd -All` and `npm.cmd prefix -g`
in PowerShell, or `type -a wiqd` and `npm prefix -g` in Bash. Correct the intended
npm/PATH environment manually, then run `wiqd --version --no-banner` again.
The updater cannot verify your parent shell's aliases, functions, or cached
command locations, and does not automatically remove old launchers or change
your shell profile.

Pressing Ctrl+C during these automatic checks returns 130 and says verification
was cancelled **after installation completed**. It does not undo installation.
Optional integration warnings remain visible separately from CLI verification.

### Update requires EULA acceptance

On Windows, Linux, and macOS, when an interactive `wiqd update` needs acceptance of new terms, it shows the
terms link without streaming installer logs. Type `a` and press Enter to
continue the same update, or press Enter without a choice (or type `c`) to
cancel before the CLI is replaced. Already accepted terms do not prompt again.

CI, redirected runs, and `--json` cannot prompt. If you see
`EULA_ACCEPTANCE_REQUIRED`, rerun `wiqd update` in an interactive terminal
without `--json`. If your updater or target installer does not support this
prompt, use the matching standalone installer to review and accept its terms.

### Windows update cannot discover PowerShell 7

The PowerShell version in your terminal banner describes the parent shell, not
the installer process launched by `wiqd update`. PowerShell normally adds its own
directory to PATH at startup, but a profile or launcher can replace PATH before
Node starts. `$PSHOME` is not automatically inherited by Node.

Update prefers `pwsh` on its inherited PATH. If absent, it probes the stable
`PowerShell\7\pwsh.exe` installation under `ProgramW6432` and `ProgramFiles`
before considering legacy `powershell`. Only a verified PowerShell 7+ fallback
can run the installer. Custom ZIP, portable and preview executables must be
file-backed and directly launchable from the inherited PATH.
**MSIX alias-only discovery is not guaranteed:** PowerShell MSIX app-execution
aliases have not been verified through this updater's filesystem-based resolver,
even when their WindowsApps directory is on PATH. The updater does not search
MSIX package directories or claim that a PowerShell 7 terminal banner proves
alias compatibility.
An observed 5.1 error describes the discovered child, not your active shell;
a failed version probe does not establish that 5.1 is installed.

If PowerShell 7 is already installed, check `$PSVersionTable.PSVersion`, `$PSHOME`
and `Get-Command pwsh,powershell -ErrorAction SilentlyContinue` first. Verify that
your intended file-backed `pwsh.exe` can launch and report its version. For a
custom file-backed installation, retry from that PowerShell session with its
directory visible to Node using a temporary process-only PATH change:

```powershell
$previousPath = $env:PATH
try {
    $env:PATH = "$PSHOME;$previousPath"
    wiqd update
}
finally {
    $env:PATH = $previousPath
}
```

This does not edit your profile or persistent PATH. If no supported runtime is
installed, install PowerShell 7 through your normal approved process; the usual
Windows command is `winget install Microsoft.PowerShell`. Update does not install
PowerShell automatically or run the installer under 5.1.

### Retired bootstrap options

`Source`/`source` (including `npm`), `Repo`/`repo`, bootstrap
`Local`/`local`, `NodeManager`/`node-manager`, and
`NodeVersion`/`node-version` are no longer accepted behaviors. Remove those
arguments from automation. Use the configured npm registry, or pass
`-Tarball`/`--tarball` for an explicit compatible candidate. Contributor
`scripts/install.ps1 -Local/-Worktree` remains supported and is not the web
bootstrap.

## Managed extension CLI state

Work IQ and Eval use extension-owned, exact npm pins rather than standalone global
packages. `wiqd doctor` eagerly reconciles each active owner into
`~/.wiqd/extensions/`. Its `--json` output keeps the standard `checks[]` shape.
Managed state intentionally survives `npm uninstall -g @microsoft/wiqd`; reinstalling
wiqd revalidates and reuses it.

Run `wiqd doctor` to repair an active managed generation. Doctor warns about a
separately rooted global copy but never removes it automatically. When the isolated
managed copy is healthy, the warning prints `npm uninstall -g <package>` as an
explicit optional cleanup command. Run it only after confirming no external workflow
or explicit override depends on that global package. `wiqd ext list` and `wiqd ext
show` inspect managed state; `wiqd ext remove` only deactivates an extension.

### Windows: an older `npm install -g @microsoft/wiqd` crashes on `copyBinaries.js`

**Affects:** `@microsoft/wiqd@0.3.0` and earlier (fixed in `0.3.1+`).

**Symptom:** the install exits non-zero with an error like:

```text
npm error path C:\<npm-prefix>\node_modules\@microsoft\wiqd\node_modules\@azure\msal-node-runtime
npm error command failed
npm error command C:\WINDOWS\system32\cmd.exe /d /s /c node ./copyBinaries.js
npm error Error: Cannot find module '...\@azure\msal-node-runtime\copyBinaries.js'
```

**Root cause:** older tarballs declared `bundledDependencies`. On Windows + npm 11, the reify pass for a tarball that carries that field silently abandons most of the transitive dependency tree mid-install and exits 0 — including the entire `@azure/msal-*` chain. npm then ran `@azure/msal-node-runtime`'s `install` lifecycle script (`node ./copyBinaries.js`) against an empty placeholder directory, which crashed with `MODULE_NOT_FOUND`.

**Fix:** upgrade to a current release, where `bundledDependencies` has been removed so the tarball reifies its full transitive tree on the first pass and a single `npm install -g` runs every postinstall script normally.

```powershell
npm uninstall -g @microsoft/wiqd
npm cache clean --force
# Either the official installer:
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') }"
# …or a plain global install now works on its own:
npm install -g @microsoft/wiqd
```

**Verifying you have the fix:**

```powershell
$rt = Join-Path (npm config get prefix).Trim() "node_modules\@microsoft\wiqd\node_modules\@azure\msal-node-runtime"
Get-ChildItem $rt -Recurse -File | Measure-Object | Select-Object -ExpandProperty Count
# Healthy install: >= 24. Broken install: 0.
```

### Windows: a downloaded installer is blocked by execution policy

The recommended one-liner runs the installer **in memory** (`iex "& { $(irm ...) }"`), so PowerShell's execution policy and the "unknown publisher" Mark-of-the-Web never apply — it works under every policy, including `Restricted`. wiqd's install scripts are intentionally **not** Authenticode-signed because every path we publish is in-memory or produces an untagged local file.

You only hit a policy block if you deviate from the one-liner — e.g., you download `install-wiqd.ps1` through a browser (which tags it with the Mark-of-the-Web) and then run it from disk under `RemoteSigned`, or your machine enforces `AllSigned`. Two ways to proceed:

```powershell
# Preferred: just use the in-memory one-liner — no file on disk, no policy gate.
iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') }"

# Or, if you deliberately saved the installer and want to review-then-run it:
irm 'https://aka.ms/wiqd/install.ps1' -OutFile install-wiqd.ps1   # no Mark-of-the-Web
Get-Content install-wiqd.ps1                                       # review
Unblock-File install-wiqd.ps1                                      # clear MOTW if a browser added it
powershell -NoProfile -ExecutionPolicy Bypass -File .\install-wiqd.ps1
```

`irm -OutFile` does not add the Mark-of-the-Web, so a file saved that way runs unsigned under `RemoteSigned` without `Unblock-File`. The `Unblock-File` step is only needed for a copy a browser (or another MOTW-tagging app) downloaded.

## Next Steps

- [Quickstart](/getting-started/quickstart/) — Create, validate, and share your first plugin
- [Authentication](/getting-started/authentication/) — Sign in to your Microsoft 365 account
