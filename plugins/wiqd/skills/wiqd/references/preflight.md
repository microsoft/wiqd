# wiqd CLI Preflight Check

Use this shared check for every skill workflow that installs, updates, or runs
the WIQD CLI. It detects missing, broken or outdated installations and resolves
an allowed published target. Skip it for guidance that doesn't use the CLI.
The version probe itself is allowed before compatibility is established.

## File and network access

Before the first CLI call, including the version probe, use the current session's
permission policy if the host exposes it. If not, sandbox status is unknown.
Do not assume a host-specific command or settings UI, or infer restrictions from
the coding agent's name. If policy says sandboxing is off, do not blame a failure
on it; report the actual error.

- **Normal WIQD use:** allow read/write access to the user's `~/.wiqd` directory
  (`$HOME\.wiqd` on Windows), not just the project folder. WIQD stores user
  configuration, extension registrations and other persistent state there.
  Read access is needed for normal use; write access is needed when a step
  creates or updates state. This is outside the project even when the command's
  output stays in it, and extension registration is not a version-probe prerequisite.
- **Skill preflight:** read the installed skill/checker and compatibility metadata,
  resolve and execute the selected Node/npm/CLI launchers, and reach the npm
  registry configured for the declared package. The checker uses `npm view` even
  when WIQD is already installed. Use the effective package-scoped registry or
  default registry; do not assume the public npm host or switch sources to bypass
  a denial. npm may also read configuration and write its configured cache/logs.
- **Acquisition/setup:** installation needs additional access to npm's global
  prefix, package payloads and owned temporary files. Follow
  [installation access](install-update.md#installation-access); normal CLI use
  does not require write access to the global install directory.
- **Selected workflow:** read its access guidance before executing its commands.
  Additional project paths, access modes, service hosts and authentication belong
  to that workflow, not a blanket allowlist here. Allowing `~/.wiqd` does not
  enable every command, and a successful version check is not a completed workflow.

**On denial:** stop the blocked step. Identify the operation (for example
compatibility lookup, installation, publisher lookup or project creation), the
specific path or host, and required access mode from the policy or error.
If diagnostics omit the resource or do not establish a permission denial, say
what is known and what remains unknown rather than guessing. Explain only the
access needed for that step; leave policy changes to the user/host's supported
approval mechanism. Do not recommend disabling sandboxing, change permissions,
or bypass WIQD. Access approval does not grant installation approval,
authentication or EULA consent. Use the blocked-workflow fallback below only
where local evidence is sufficient; do not claim a live request succeeded.

## Sandbox reminder

**Apply this section only when the current coding agent session reports that
sandboxing is on for the shell that will run WIQD.** If sandboxing is off or
its status is unknown, skip these sandbox-specific reminders and policy advice. Continue
with normal CLI preflight; do not infer sandbox status from a timeout or a missing command.

At the start of a sandboxed WIQD task, before running the first preflight or
workflow command, tell the user that normal WIQD CLI use requires read access
to `~/.wiqd`. Then explain any additional access the task needs:

1. **File access.** Tell the user that **normal WIQD CLI use requires read
   access to the user's `~/.wiqd` (`%USERPROFILE%\.wiqd` on Windows)** for settings
   and extension registration. This path is relative to the user's home
   directory, not the current working directory. State this as
   a requirement, not a possibility. Write access is required when a step
   creates or updates WIQD state. This does not make access to extension
   registration a prerequisite for the CLI version probe. Before a step that
   requires reading a specific local file, attempt a read of that file in the
   same sandbox without displaying its contents. Listing a directory or seeing
   a filename does not prove that the file's contents are readable. Check only
   files that the step actually needs; don't scan directories or create probe files.
   If access is blocked, report the path and the failed operation. A missing
   file is not by itself evidence of a sandbox denial.
   The compatibility checker may also use npm's cache. Use the selected
   workflow to identify any additional paths it needs.
2. **Network access.** Before a step contacts a known host, name the host and
   explain what the connection is for.
   The checker uses HTTPS to the configured npm registry even when WIQD is
   already installed. To identify the host, read `npm config get '@microsoft:registry'`
   in the checker's working directory; if unset, use `npm config get registry`.
   Report only the hostname, not credentials or the full URL. For later online
   steps, use the destination for the selected workflow and environment; don't
   guess or list hosts for unrelated workflows.

Explain required access up front, but ask for a policy change only when the
sandbox blocks a required operation.

### If a step is blocked in the sandboxed session

In the first failure response, name the failed step, explain what could not
complete, and give the next check.

- **Sandbox policy blocked access:** Ask the user to allow the denied operation
  in the coding agent's sandbox policy: read or write access to the exact path,
  or HTTPS to the exact host.
- **Expected local state is missing or empty:** If a command unexpectedly
  reports a missing command, extension, or provider, or returns an empty list
  where entries are expected, identify the local state that the workflow or
  command uses and apply the file-read check above before broader troubleshooting.
  Do this even if the command exits successfully or CLI compatibility passed.
  If the sandbox denied the read, report the exact path and ask only
  for that read access. If the file is readable or simply absent, continue
  normal diagnosis. An empty result alone does not establish a sandbox denial
  or confirm that the user is signed out.
- **A sandboxed step cannot reach a service:** Identify the destination hostname
  from the error or the step's configuration. If the connection timed out or
  failed without an explicit denial, tell the user to check whether the sandbox
  policy allows HTTPS to that host. If the policy blocks it, ask the user to
  allow that host only. If it already allows the host, check DNS, proxy, or
  service connectivity rather than requesting broader access. Once connectivity
  is restored, resume at the failed step. For an operation that may already
  have changed remote state, verify its outcome before retrying.

## CLI compatibility

Resolve the containing skill directory from the loaded `skills/wiqd/SKILL.md`
location, not the user's working directory. The installed checker and a copy of
`cli-compatibility.json` are in that directory's `assets`. By default, when the enclosing
plugin root has `plugin.json`, the checker reads that root's declaration and
requires the skill-local copy to match; in skill-only packages it validates the
local copy. It validates the closed schema and single minor release line, resolves
the newest published stable version from the declared npm package and supported
minor line, and probes the selected CLI launcher. Discovery uses the package source already configured
for that package; do not switch registries or package families.
Pass the checker path as one argument without interpolating it into shell code.
If Node, the checker or required declaration is unavailable, stop and report
the blocker; do not guess a range or search unrelated installations.

In the shell environment used for the workflow, resolve `wiqd` to an absolute
filesystem launcher before running the checker. On PowerShell, inspect
`Get-Command wiqd -ErrorAction SilentlyContinue`: an alias or function is
ambiguous and blocks rather than proving absence. For an npm `.ps1` shim, select
its adjacent `wiqd.cmd` only if it exists; otherwise report the blocker. On
macOS/Linux, inspect `type -t wiqd` and `command -v wiqd`; aliases, functions,
builtins and failed or ambiguous resolution block. Resolve a filesystem result
to an absolute path, including when a PATH entry is relative.

Pass the absolute launcher as a separate argument, preserving its exact path:

Run `node "<skill-directory>/assets/cli-compatibility.cjs" --package @microsoft/wiqd --latest --launcher "<launcher>"`.
If the shell confirms there is no `wiqd` command at all, replace
`--launcher "<launcher>"` with `--missing-launcher`, preserving all other flags.
Do not use that option for
an alias, function, inaccessible launcher or other resolution error.
Replace both placeholders with their absolute paths as individual arguments;
do not interpolate paths into executable shell code. The checker emits one JSON result: `compatible` exits 0 when local
CLI equals the newest allowed version, `newer` exits 0 when local CLI is higher,
`compatibility-warning` exits 0 when local CLI works but the configured npm registry
has no published stable version matching the declared range or cannot be reached,
`update-required` or `install-required` exits 3, `cancelled` exits 130 when the
check or registry lookup is cancelled, and invalid metadata, failed
registry discovery for a missing CLI, invalid input or a failed CLI probe exits 2.
Invalid metadata blocks execution; do not repair it by installing a CLI. The stable
channel rejects prereleases and ignores build metadata for version precedence.
Never compare to the plugin's own version or a source `VERSION`.
For every subsequent ordinary CLI call, invoke the exact absolute `launcher`
returned by the checker, with shell-appropriate argument quoting. Do not rely
on a bare `wiqd`, an alias, or an environment variable surviving another tool
call. If that path becomes unavailable, stop and repeat the resolution and check.

**Windows web-installer prerequisite:** Before running the web installer
(including its use after an authorized repair), follow the
[PowerShell 7+ prerequisite](install-update.md#windows-prerequisite-powershell-7).
The installer requires PowerShell 7+ (`pwsh.exe`), not Windows PowerShell 5.1.
Find and reuse an existing 7+ host, including installations not on PATH, rather
than unnecessarily installing or upgrading PowerShell. If none is available,
report the prerequisite blocker and determine the setup path with the user;
use step 6 while CLI installation is blocked.
An otherwise working CLI does not require a PowerShell upgrade.

## Recovery approval

The `--latest` result supplies the exact update target from the declared minor
line, irrespective of the package's `latest` tag. The declaration must contain
one `~X.Y.0` range, not multiple alternatives. Never
select a prerelease, unconstrained `latest`, or a version outside that line.
Use that exact target for the target-specific installer; do not resolve it again
with a floating tag. Do not compare ranges or versions yourself.

For an `update-required`, `install-required` or approved broken-CLI repair,
read `install-update.md`, show the exact target-specific command and resolved
version from its conversational bootstrap, and ask for explicit approval using
`ask_user` before executing it. For `update-required` (a working older CLI where
a matching version exists in the configured npm registry), offer a single choice
between updating to the resolved version and continuing with the currently
installed CLI. Explain that this installs, updates or repairs
only the CLI prerequisite while preserving the marketplace plugin and VS Code
extension; repair also uninstalls the listed CLI packages.
Do not uninstall, install, or repair before approval, unless an existing explicit request
authorizes that exact operation and scope. A request to query or build an agent is not
installation consent. A human-attended conversation with a non-TTY command subprocess
can obtain approval; lack of a terminal alone is not lack of a human.
In an unattended context, do not install; for `install-required` or broken-CLI
repair, show the command and report the prerequisite blocker, and for
`update-required`, warn and continue with the installed CLI. If approval is
declined or cancelled, do not mutate the environment or repeat the prompt: use
step 6 for `install-required` or broken-CLI repair, or warn and continue with
the installed CLI for `update-required`.

## Procedure

1. Resolve the launcher and run the checker above in the command environment
   used for subsequent calls. It queries the declared package's published minor
   line and runs the selected launcher with `--version --no-banner`. It reports
   registry failures and the probe's nonzero exit/stderr explicitly. Only a
   confirmed absent command takes the missing-CLI path. If the shell cannot
   execute commands at all, use step 6.

2. **Success** requires `compatible` and exit 0. A `newer` result also permits
   the workflow to continue, including for a prerelease with greater SemVer
   precedence: warn that the local CLI exceeds the selected target, without
   claiming it is supported, and do not downgrade it.
   A `compatibility-warning` result (exit 0) means the local CLI works, but the
   configured npm registry either has no published stable version matching the
   plugin's expected version range (`no-matching-version`) or could not be
   reached (`registry-unavailable`). Tell the user in plain language—format
   `~X.Y.0` as `X.Y.x` and avoid internal jargon like "declared release line" or
   "installed launcher". For `no-matching-version`, say: "Warning: This plugin
   expects `wiqd` `<X.Y.x>`, but you're running `<version>` and no `<X.Y.x>`
   update is available yet. Continuing with your current CLI (some commands or
   options may differ)." For `registry-unavailable`, say: "Warning: Couldn't
   check npm for `wiqd` CLI updates. Continuing with your installed `wiqd`
   (`<version>`)." Do not prompt to update, and continue the workflow using the
   verified absolute `launcher`.
   For `update-required` (a working local CLI older than the resolved published
   target in the configured npm registry), report the observed version and exact
   selected target, then prompt once via `ask_user` to either update to that
   version or continue with the installed CLI. If the user chooses to continue,
   declines, or the session is unattended, warn that the local CLI is older than
   the recommended version and continue the workflow using the verified absolute
   `launcher` without mutating the environment. For an approved `update-required`,
   execute the [conversational bootstrap](install-update.md#conversational-bootstrap)
   at the exact selected version, then continue with step 5.
   For `install-required` (CLI not installed), report the exact selected target
   and ask for explicit approval before installation; declining or unattended
   execution blocks ordinary CLI commands without mutation (step 6).
   Cancellation (`cancelled`, exit 130), invalid metadata (`invalid-metadata`),
   malformed/ambiguous version output, other probe failures (`probe-failed`),
   and registry failures when the CLI is missing (`registry-failed`) are
   blockers, not compatibility. After an
   authorized change, repeat the check against the actual command resolution. A
   successful version result or compatibility warning does not waive auth, EULA
   or other command preflights.

   For an existing local project, do not recreate or copy a replacement project
   as a preflight step. Continue with the requested project-scoped `wiqd plugin`
   command. WIQD recognizes contained `m365agents.yml` and
   `appPackage/manifest.json` read-only, derives name/capabilities from the root
   manifest, and validates only the command-required component closure.
   Missing/unsafe structure fails with exit 2; malformed manifest/name/reference
   data fails with exit 1 without changing user data.


3. **Broken install** (the checker reports `probe-failed` and stderr contains `Cannot find module`, `ERR_MODULE_NOT_FOUND`, or `MODULE_NOT_FOUND`) → wiqd is on PATH but its npm package tree is corrupt or incomplete.
   - Tell the user: "✗ wiqd is installed but appears broken. Repair only the CLI prerequisite without replacing the marketplace plugin."
   - Repair includes `npm uninstall -g @microsoft/wiqd` only after approval.
     Stop if uninstall fails; do not assume reinstall repairs a corrupt tree.
   - Do not run workflow commands with the broken CLI. After approval, execute the
     [conversational bootstrap](install-update.md#conversational-bootstrap) for the current OS,
     then continue with step 5.

4. **Not installed** (`install-required`, including command not found / not on PATH) → wiqd is not installed.
   - Tell the user: "ℹ wiqd CLI is not installed. Install only the CLI prerequisite without replacing the marketplace plugin."
   - After approval, execute the [conversational bootstrap](install-update.md#conversational-bootstrap)
     for the current OS, then continue with step 5. Do not jump directly to file-based fallback.



5. **Verify recovery** — inspect the installer exit code and diagnostics. On a nonzero result,
   report the exact blocker and use step 6; do not loop or silently switch installer targets.
   - Resolve the launcher again and run the checker with that absolute path.
     If PATH is stale, inspect the installer-reported location or `npm prefix -g`,
     locate the verified installed shim (Windows: the prefix directory;
     macOS/Linux: its `bin` directory), and pass that path to the checker.
     Invoke the returned path directly for subsequent calls; do not assume a
     child installer's PATH changes persist in the caller.
   - A version string alone is not completed recovery. Require the bootstrap's
     verified current host EULA state and successful edition-specific setup.
   - Only after the checker reports `compatible` or `newer` plus those checks,
     resume the original workflow and execute the
     requested operation. Do not stop after installation or ask the user to repeat the request.
     Existing authentication and downstream EULA consent gates still apply.
   - If verification still fails, report its actual error and use step 6. Do not claim installation success.

6. **Unavailable or blocked** — use this path only when approval was declined or cancelled,
   interaction is unavailable, an installation prerequisite is blocked, installation/verification failed,
   or the shell tool itself is unavailable or cannot execute commands.
   - Report the observed blocker. Use `view`, `glob`, and `grep` only for workflow steps that
     can actually be completed from available local evidence, and label partial results.
   - For requests requiring live tenant data (for example Work IQ feedback queries), file
     inspection is not a substitute. Report that the live request remains blocked; do not
     claim that the data was retrieved or that the original task succeeded.
   - Do not bypass WIQD by invoking upstream CLIs directly or via `npx` as an installation fallback.
