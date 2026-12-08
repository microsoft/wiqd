# Authentication

**Telemetry:** `--skill wiqd` on every ordinary `wiqd` command.

Manage wiqd CLI authentication — sign in, check status, and sign out.

If the current session is sandboxed, M365 sign-in needs HTTPS access to the selected sign-in host
(`login.microsoftonline.com` in the public cloud).

## Commands

### Login

```bash
wiqd auth login [--interactive] [--tenant <GUID>] --skill wiqd
```

Signs in to wiqd and to every extension that contributes an auth provider. Each provider caches its own tokens, so subsequent agent commands work without re-authentication.

| Flag              | Description                                                                                                                                 | Default |
| ----------------- | ------------------------------------------------------------------------------------------------------------------------------------------- | ------- |
| `--interactive`   | Allow each provider's interactive path. Both forms still require real terminal stdin and stdout.                                            | `false` |
| `--tenant <GUID>` | Pass one validated tenant only to runtime providers whose manifest explicitly declares the input; this is not coordinated tenant switching. | —       |

**What happens on login:**

1. Before extension discovery, the host refuses the command unless stdin and stdout are real terminal streams
2. The host resolves the active auth providers, failing closed on exit `2` if a backend-selector flag names an extension that is not activated
3. The host asks every extension that declares an auth provider to sign in
4. Each provider owns its own token cache and identity stack — the host stores no tokens itself
5. A provider that fails is reported per-provider; the others still run

**Exit codes:**

| Code  | Meaning                                                                                                                                                                                                                                                                                          |
| ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `0`   | Every provider signed in and a verified identity was acquired                                                                                                                                                                                                                                    |
| `1`   | At least one provider failed to authenticate                                                                                                                                                                                                                                                     |
| `2`   | Invalid tenant input (`AUTH_LOGIN_INVALID_TENANT`), no capable tenant provider (`AUTH_LOGIN_TENANT_UNSUPPORTED`), not a real terminal (`AUTH_LOGIN_REQUIRES_TTY`), no auth provider available (`AUTH_LOGIN_NO_PROVIDERS`), or the selected backend is not activated (`selected_backend_missing`) |
| `130` | Cancelled (Ctrl+C)                                                                                                                                                                                                                                                                               |

Exit `2` always means the sign-in was never attempted. `wiqd auth login` never
reports success for an empty provider list — if nothing was signed in, it fails.

There is no headless or assume-TTY mode. Automation establishes each provider
session directly and verifies it afterward with `wiqd auth status --json`.
Standalone Git Bash/mintty users whose streams are not reported as TTYs should
use a TTY bridge such as `winpty` or run login from PowerShell/Windows Terminal.
Raw `wiqd exec <tool> ...` passthrough is caller-owned and does not inherit the
aggregator's TTY or timeout policy.

### Logout

```bash
wiqd auth logout --skill wiqd
```

Clears cached credentials for every extension auth provider. Idempotent: "already logged out" is still exit 0.

**⚠️ Safety:** Logout clears shared token caches. In shared or concurrent eval environments, this affects all in-flight sessions. Confirm with the user before running in shared environments.

### Status

When the user asks to check authentication status, complete the CLI preflight
and then execute `wiqd auth status --json --skill wiqd` in the same turn.
A successful `wiqd --version` only proves CLI availability; it does not check
authentication. Do not end after the version probe or merely suggest the status
command. Base the answer on the actual status result, reporting each provider
independently; exit 0 alone does not mean every provider is signed in.

If the CLI or shell is unavailable, or the status command fails, report the
observed blocker and leave authentication unconfirmed. Do not invent a result
from a version check or file inspection. A status-only request does not authorize
login, logout, account switching, or consent changes; hand any required sign-in
back to the user without performing it.

```bash
wiqd auth status [--json] --skill wiqd
```

Displays current authentication state **without ever prompting**. It may perform a silent token acquisition — and so refresh and re-persist a token — because a read-only cache inspection cannot see a session the OS broker holds, which is what let status disagree with the commands run beside it.

Reports:

- Per-provider auth state
- Account name
- Whether an account is cached but no token could be acquired for it silently

| Flag     | Description                                                       | Default |
| -------- | ----------------------------------------------------------------- | ------- |
| `--json` | Emit machine-readable JSON output (default: human-readable table) | `false` |

**Exit codes:**

| Code  | Meaning                                                                           |
| ----- | --------------------------------------------------------------------------------- |
| `0`   | Status rendered; per-provider rows carry the signal                               |
| `2`   | The selected backend is configured but not activated (`selected_backend_missing`) |
| `130` | Cancelled (Ctrl+C)                                                                |


## Error Recovery

| Error                                   | Action                                                                                              |
| --------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Sign-in times out                       | Retry; check network/proxy                                                                          |
| One provider fails after login          | Non-fatal — the others still signed in; the failing one can retry                                   |
| Status reports not signed in            | Run `wiqd auth login --interactive --skill wiqd` from a real terminal                               |
| Login reports `AUTH_LOGIN_REQUIRES_TTY` | Restore terminal stdin/stdout; use `winpty` under mintty or switch to PowerShell/Windows Terminal   |
| 404/403 on `gh` operations              | Verify the repository host, active identity, and permissions; do not infer an account from its name |

Core Microsoft 365 authentication prefers the native WAM broker on Windows.
macOS and Linux currently use browser authentication. The macOS native broker
is temporarily disabled until the shared app registration includes its broker
redirect URI; browser authentication may be rejected by Token Protection
policies.

## Relationship to Other Commands

- **Prerequisite for:** `wiqd plugin provision`, `wiqd plugin share`, `wiqd plugin publish`, `wiqd plugin ask --component agent`, `wiqd agent monitor`
- **Configured by:** `wiqd config set disableBrokeredAuth=true` switches Core and supporting providers from native broker to browser flow
- **Diagnosed by:** `wiqd auth status`

See each command's exit-code table above; cancellation returns `130`.
