---
title: Cowork
description: Run the upstream Cowork CLI through WIQD.
---

The Cowork extension is included and registered by the normal WIQD installer.
Use **`wiqd exec cowork ...`** for Cowork help, authentication and requests.
There is no separate `wiqd cowork auth` or `wiqd cowork send` command.

```powershell
wiqd exec cowork --help
wiqd exec cowork auth login
wiqd exec cowork auth logout
wiqd exec cowork send "Summarize my calendar"
wiqd exec cowork send -- --json "Summarize my calendar"
wiqd exec cowork send --file first.docx --file second.docx "Summarize these files"
```

WIQD forwards the original arguments and inherits the terminal. Cowork owns its
commands, input validation, authentication, output and exit codes. There is no
WIQD response transformation or automatic request retry.
Place arguments that collide with WIQD root globals after `--`: the JSON example
above requests **Cowork JSON**, not a WIQD envelope.
Root `wiqd --json exec cowork ...` suppresses installation prompts but does not
convert upstream output into WIQD JSON.

## Installation

If Cowork is missing in an interactive terminal, WIQD offers three choices:
**Manual installation**, **Approve automatic installation**, and **Cancel**.
Cancel is the default. Manual shows the
[official instructions](https://cowork-cli-landing.azurewebsites.net/#install)
and exits; automatic setup runs the verified official platform script only
after approval. Root JSON mode, CI and redirected terminals never prompt or
run setup.

`wiqd exec cowork --help` needs the Cowork executable and may offer setup.
`wiqd exec --help` is WIQD-owned help and never installs Cowork.
Mock `exec` refuses before resolving, installing or running the CLI.

Manual Windows setup requires an Administrator PowerShell terminal:

```powershell
irm https://aka.ms/cowork/ps1 | iex
```

For macOS/Linux/WSL:

```bash
curl -fsSL https://aka.ms/cowork/sh | bash
```

The scripts require **Python 3.11+ and pip** and choose an existing Python
environment. This is not a WIQD-isolated Python installation.
**They may uninstall old copies, remove stale shims and change PATH.**
WIQD does not request Windows elevation; use an appropriately privileged
terminal. macOS/Linux may request sudo.
Automatic setup downloads the official script, verifies its reviewed SHA-256,
executes the saved file and removes it. A checksum mismatch stops with manual
guidance. Child PowerShell policy selection does not change persisted policy
or override organizational Group Policy.

WIQD resolves Cowork using the shared resolver and `COWORK_PATH` override.
Existing and newly installed versions must satisfy **`>=2.0.0-0`**, accepting
2.x and later, including prereleases. Older/unparseable versions and failed
probes stop before execution without replacement installation.
Evidence from 2.0.121 and 2.0.124 is not proof of every upstream release.
After approved setup, WIQD re-resolves and validates the version before
continuing. Restart the terminal or set `COWORK_PATH` to the executable if
child-only PATH changes are not visible.

## Authentication and upstream effects

Sign in or out explicitly:

```powershell
wiqd exec cowork auth login
wiqd exec cowork auth logout
wiqd exec cowork auth login -- --username user@contoso.com --tenant <tenant-id>
```

Cowork controls its authentication methods and options. For username/password
flows, it obtains the password from `COWORK_PASSWORD` or an interactive prompt;
never put a password on the command line. A tenant option alone is not a
general browser-login tenant selector; consult upstream help.
Credentials and logout/cache effects remain Cowork-owned.
Installation alone does not authenticate. Global `wiqd auth login`, logout
and status do not manage Cowork or publish a Cowork provider row.

During interactive Copilot validation, confirmed Cowork signed-out or
authentication-required results offer **Sign in to Cowork and continue** or
**Skip live Cowork checks**. Only your approval runs
`wiqd exec cowork -- auth login` once, and you complete native sign-in.
If the chat cannot present that flow, run the command in your terminal and reply
**Continue**. Copilot rechecks Cowork `auth status`, `auth whoami` and Core
`wiqd auth status --json`, showing account details before resuming approved work.
Tenant and original-run checks still apply; login alone does not authorize a
connector or target call. Refusal, failure or cancellation does not trigger
automatic retries. This chat recovery does not change direct CLI or CI behavior,
and unknown identity or permission failures alone do not justify login.

**Cowork can perform actions**, including sending email and creating events,
and can automatically approve tools and answer follow-up questions.
WIQD preserves those upstream defaults; this is not a read-only interface.
`--file` uploads files. Cowork owns its credentials, conversation logs,
event spill files, update-feed/cache activity and telemetry.
Use `wiqd exec cowork config set telemetry false` or `COWORK_TELEMETRY=false`
for upstream telemetry, independently of WIQD settings.

There is no WIQD wall-clock timeout on `exec`; Cowork owns its request
deadlines. Local Ctrl+C or a client failure does not prove remote work stopped.
**Do not automatically repeat failed prompts**, because actions may already
have occurred.

To disable the integration, run `wiqd ext remove microsoft.cowork`.
Subsequent launches and installer reruns preserve this choice without
uninstalling Cowork or deleting credentials.
`wiqd ext add microsoft.cowork` reactivates the integration, not the upstream
CLI. Update/uninstall of the Python CLI remains user-managed.
