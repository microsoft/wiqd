# Agent Package

**Telemetry:** `--skill wiqd` on every `wiqd` command.

Build a distributable .zip app package for publishing or sideloading.

Enter this workflow only for an explicit ZIP request or a consumer whose verified
contract requires an artifact. Source-only work and authorized provision/test/share
do not require separate packaging. Respect no-ZIP/no-provisioning boundaries:
explain a conflicting artifact prerequisite and stop for authorization, never
provision automatically, switch to offline packaging, invent identity or remove
agent content. Normal packaging still requires the selected environment's app
identity; offline mode retains the supported connector/skill-only boundary below.

## Validation Gate — MANDATORY

In this workflow, packaging is **blocked** until saved source validates clean. Before running the package command:

1. Run `wiqd plugin validate --mode source --json --skill wiqd --env <environment> --path <path>` as a precondition, using the same environment and explicit project path that will be packaged.
2. **PASS** → proceed to package. **FAIL** → stop, surface diagnostics, do NOT package.
3. For authorized repairs, use `workflows/validation.md` and return only after same-mode source revalidation passes. Do not call default package validation before building or recurse through packaging.

This is a workflow gate, not a new mandatory backend gate on direct package calls. Source checks
do not prove final ZIP acceptance; validate the returned ZIP with `--mode package` or
`--mode marketplace` when requested. No validation mode builds automatically.

## Command

```bash
wiqd plugin package --json --skill wiqd --env <environment> [--output <path>] [--path <path>] [--include-file <path>]
```

## Options

| Flag            | Description                           | Default          |
| --------------- | ------------------------------------- | ---------------- |
| `--env`         | Environment to resolve variables from | `local`          |
| `--output`      | Output path for the zip package       | (auto-generated) |
| `--path`        | Agent project directory               | `./`             |
| `--include-file` | One project file included unchanged at the ZIP root | unset |
| `--prepare-for-certification` | Primary and validation connector-reference ZIPs; alias `--prepareForCertification` | `false` |
| `-v, --verbose` | Show raw output for debugging         | `false`          |

## Workflow

1. Ask which environment to resolve variables from (local, dev, staging)
2. Run `wiqd plugin package --json --skill wiqd --env <env>`
3. Report the output path of the generated .zip file
4. Suggest next steps: publish, sideload, or submit for certification

## Bundled Reference Preflight

Before fx-core runs, WIQD follows every
`appPackage/manifest.json#copilotAgents.declarativeAgents[].file` entry. It does not assume the
agent is named `appPackage/declarativeAgent.json`.

- DA-only `agent_skills[].folder` content requires the evaluated `agent-skills` flag unless a
  top-level `agentSkills[].folder` registration already packages the same folder. Cowork and DA
  Chat skill sets may be deliberately different; do not add a second registration just to satisfy
  packaging.
- For a hand-edited DA-only skill, run
  `wiqd config flags set agent-skills true` before package or provision.
- Local `worker_agents[].file` references are unsupported by this bundled lifecycle. Use the
  canonical published `worker_agents[].id`.
- Missing, malformed, absolute, traversing, or symlink-escaping declared paths fail before the SDK
  call. WIQD reads only declared references and does not rewrite the project.
- WIQD currently fails closed when `appPackage/.generated/manifest.json` exists or the active
  lifecycle file contains `typeSpec/compile`. The pinned SDK can generate or prefer that manifest
  after preflight, so WIQD cannot yet guarantee that the validated manifest is the packaged one.
  Remove stale generated output and use a non-TypeSpec lifecycle before retrying.

## Output

The command produces a `.zip` file containing `manifest.json` (with resolved env vars), its
referenced declarative-agent manifest files, plugin files, icons, and other assets.

**Preflight:** Requires `appPackage/manifest.json`; declarative-agent files are discovered through
its `copilotAgents.declarativeAgents[].file` references.

**Exit codes:** 0 = success, 1 = command error, 2 = infra error, 130 = cancelled.

## Explicit supplemental file

Only files referenced by the manifest are automatically packaged. To include one
additional file without manual ZIP editing:

```bash
wiqd plugin package --include-file ./appPackage/release-metadata.json --output ./dist/agent.zip --skill wiqd --workflow wiqd-core
```

The path resolves from the selected project (`--path`), not the shell directory.
The file must be a regular, non-symlink file contained in that project; its
basename becomes the ZIP-root entry. Its contents are copied exactly, not
interpreted or rewritten. Existing member names, including case-insensitive
matches, cannot be overwritten. Files and completed ZIPs are limited to 64 MiB.
Inclusion builds and verifies a staged archive before replacing the final ZIP;
errors, changed inputs, and cancellation leave any previous final ZIP intact.
Omitting the option preserves ordinary packaging. `wiqd plugin package` supports
the same option. Packaging is not a store-policy or publication approval.

## Local-only preview plugin packaging

For manual upload testing without Teams registration or provisioning:

```bash
wiqd plugin package --offline --path ./my-plugin --output ./plugin.zip --json
```

This is **plugin-only** and does not change `plugin validate`. It supports
`devPreview` remote MCP and OpenAPI connector arrays (including ConnectionVault),
numbered `1.31`+ remote MCP connector arrays (including ConnectionVault),
and top-level registered skill folders. Normal packaging is unchanged.
Declarative agents, bots, tabs, localization and TypeSpec/generated manifests
are not supported in offline mode; they fail rather than lose files.

A literal manifest GUID is reused; otherwise an absent/empty ID or `${{TEAMS_APP_ID}}`
automatically uses a locally generated GUID saved in project-root `wiqd.plugin.id`.
Keep that file with the project: future packages reuse it, including after a failed
packaging attempt. An invalid saved or authored ID is rejected, not replaced.
No app ID input, Teams setup, env file, or cloud registration is required. The local
identity file is not included in the ZIP. Only the archived manifest resolves
`${{TEAMS_APP_ID}}` and removes `${{APP_NAME_SUFFIX}}`; other unresolved manifest
variables/macros fail. `--env` labels the output and never loads credentials.

Only the manifest, referenced icons/tool-description files, registered skill
trees and explicit `--include-file` are included. Links, unsafe paths,
secret-like filenames, unsupported surfaces and duplicate archive names fail.
Limits are 64 MiB, 1 MiB per JSON, 2,000 visited entries and 32 directory levels.
An existing ZIP is replaced atomically only after validation and byte checks.

Each registered skill is also checked against the documented Cowork
companion-file limits (20 companion files with root `SKILL.md` excluded, 5 MB per
file, 10 MB per skill, reading MB as 1,000,000 bytes). Exceeding one adds a
warning naming the skill but does not fail packaging. Report every
`data.warnings` entry to the user, not only `outputPath`; a package without
these warnings is still not verified for Cowork acceptance.

Validation uses the unmodified schema for the declared version (DevPreview or
the numbered version) packaged with the SDK, not the live schema URL. The ZIP is
**not server-validated**; producing
it does not certify Cowork, AVL or Store acceptance. No upload is performed.

## Connector certification preparation

Only when requested, follow `workflows/plugin.md` to create the connector with
`connector add --prepare-for-certification` and separately compose its exact
returned full `connectorId`. Do not infer the ID from the display name or
strip a service-selected tenant suffix. Packaging uses the same opt-in flag:

```bash
wiqd plugin package --path ./my-plugin --env prod --prepare-for-certification --output ./dist/connector.zip --json --skill wiqd --workflow plugin
```

For explicitly local-only preview packaging, add `--offline`. Read both
`outputPath` and `validationOutputPath`: the second ZIP is
`connector.validation.zip`, retaining the exact full `shared_<apiId>-<tenantId>`
`ConnectionVault` connector references. The primary ZIP removes only the trailing
`-<tenantId>` GUID suffix from those `authorization.referenceId` values.
The suffix is the final hyphen plus a 36-character nonzero GUID; preserve
hyphens and underscores within the API ID and retain GUID casing in the validation ZIP.
Offline packaging checks the shape without tokens, authentication, or network;
only live connector creation matches the suffix to the validated token tenant.
No `_validation` suffix is added to either reference. All other
manifest values and member bytes remain the same, including any supplemental
file. Neither the source manifest nor cloud connector configuration is changed.
Both destinations must be absent; existing artifacts are not overwritten.
No eligible connector references, missing tenant suffixes, invalid IDs,
verification failures and cancellation fail without claiming a completed pair.
Mock mode refuses paired packaging; non-mock offline mode builds real local ZIPs.
Keep primary and validation ZIPs distinct, validate the selected exact artifact
when requested, and obtain the applicable authorization before upload/submission.
Preparation is not certification, policy approval or publication.
