---
title: wiqd Core · Agentic workflows
description: Workflows and references contributed by the wiqd Core extension
---

# wiqd Core · Agentic workflows

## Workflow files

| File | Purpose |
| --- | --- |
| `workflows/wiqd-core.md` | Native lifecycle: create, edit with source prechecks, provision, package, share, publish, delete, environments, migration, and localization. |
| `workflows/plugin.md` | Standalone reusable plugin authoring and lifecycle. |
| `workflows/partner-center.md` | 3P direct Partner Center preparation/submission with explicit consent, or portal fallback when unavailable. |

See [Publish to Partner Center](/getting-started/publish-partner-center/) for
publisher setup, exact-package validation, listing inputs and separate submission
authorization. Submission acceptance is not certification or Live publication.

## After creating an agent

When wiqd creates an agent project, it also adds two project files for Copilot
CLI. They do different jobs, and each has its own status check.

| File | What it is | What it does | Check it with |
| --- | --- | --- | --- |
| `.github/extensions/wiqd-agent-enforcer/extension.mjs` | Editing guard: a project-scoped Copilot CLI extension | Blocks Copilot's direct edits to `appPackage/`, `m365agents.yml` and `teamsapp.yml` until the wiqd skill is loaded in the same turn | `/extensions manage` |
| `.github/lsp.json` | Language server configuration | Starts `wiqd agent lsp` for manifest diagnostics, completions and hover | `/lsp show` |

These are Copilot CLI project files, not WIQD CLI extensions, so `wiqd ext list`
and `wiqd doctor` don't report them.

### Activate the editing guard

Writing the file doesn't start the guard by itself. Copilot CLI starts a project
extension after it finds it from the session's working directory: when a session
starts, after `/clear`, or when extensions are reloaded. When extensions are
turned on, you can ask Copilot to load the guard; it can reload extensions and
check the guard's status in the same session.

1. Turn on CLI extensions. They're experimental: start Copilot with
   `copilot --experimental`, or run `/experimental on`. If you turned extensions
   off before, set them back to **Enabled** with `/extensions mode`.
2. Run `/cwd` to check that the session is working in the project directory. If
   it isn't, exit and run `copilot` from the project directory.
3. Ask Copilot to reload your extensions (for example, "Reload my extensions"),
   or run `/clear`.
4. Approve the extension when Copilot asks for permission to run it.
5. Run `/extensions manage`. `wiqd-agent-enforcer` should be listed under
   **Project** with the status **running**. `/env` also lists loaded extensions.

If the guard still isn't running, use the table below instead of restarting
again.

| What you see | What it means | What to do |
| --- | --- | --- |
| `wiqd-agent-enforcer` isn't listed | The session didn't find the extension | Check with `/cwd` that the session is working in the project directory that contains `.github/extensions/`, with extensions turned on, then reload |
| It's listed but didn't start | The extension failed to load | Select it in `/extensions manage` to find its log file under `~/.copilot/logs/extensions/` |
| You declined the permission prompt | Copilot doesn't run the extension | If you declined it once, ask Copilot to reload extensions so it asks again. If you denied it for the rest of the session, start a new session (not a resumed one) and approve it |
| An edit is denied with "This file is part of an M365 declarative agent project" | The guard is running and blocked an edit made without the wiqd skill | Ask Copilot to use the wiqd skill, then retry the edit |
| No manifest diagnostics | The language server isn't running; this is separate from the guard | Run `/lsp show`, and make sure `wiqd` is on your `PATH` |
| You ran `copilot -p` without extensions enabled for it | Prompt mode doesn't load project extensions unless `GITHUB_COPILOT_PROMPT_MODE_EXTENSIONS=true` is set | Use an interactive session |

The guard checks only Copilot's file-edit tools on agent files, and its check
resets with each prompt you send. It doesn't check shell commands, other files,
or edits you make yourself. These limits are by design and don't mean the guard
failed to load.

## Reference files

The extension contributes reference material under `packages/wiqd-ext-core/references/`, including authoring, schema, provisioning, packaging, sharing, validation, localization, API plugin, MCP plugin, authentication, and workspace-gate guidance.

Explicit validation and identified-finding repair belong to the `validation` workflow
from `microsoft.validate`. Core lifecycle prechecks explicitly use `--mode source` with the same
project/environment; they do not build a ZIP merely to check source. Package validation uses
Core's typed TDP API; Marketplace includes TDP and StoreOps on one ZIP. There is no experiment
selector or ATK fallback, and these workflow gates do not force new backend validation.

## Editing the default response mode

Ask wiqd to set the agent's default response mode to `Auto`, `Quick response`, or
`Think deeper`. The workflow preserves unrelated manifest content and never
silently upgrades the manifest version.

Before editing, it fetches the manifest version's canonical Microsoft schema and
reads the complete resolved `default_response_mode` property. The lookup must
show both `type: string` and the allowed `enum`; finding the enum alone is not
enough. Missing or incompatible schema evidence stops the edit.

After the edit, the workflow source-checks the saved project with the provisioning path/environment.
An explicit request not to
deploy or provision suppresses provision, but does not skip validation.
