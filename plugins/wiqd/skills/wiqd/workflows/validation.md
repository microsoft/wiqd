---
name: validation
description: Validate saved source, packages and Marketplace listings; check root connectors with Cowork and packaged DAs independently, and repair findings when authorized.
trigger-summary: 'check my agent, validate source, validate package, Marketplace validation, fix validation findings'
triggers: 'validate my agent, check my agent, check this agent, 帮我检查一下这个 agent, validate source, check my manifest, fix my agent manifest, validate package, validate this package, validate this ZIP, check this ZIP, validate package for marketplace, run live functional validation, live functional validation, functional validation, interpret my validation report, partner center validation, partner center validate, marketplace validation, marketplace validate, validate for partner center, validate for marketplace, fix validation findings, fix this validation report, validate and fix this package, validate and fix my agent'
routing-label: 'Agent source / package / Marketplace validation and repair'
routing-intent: 'Check the current agent for source errors by default; validate a selected ZIP or Marketplace listing, run requested live checks, or offer repair for validation findings'
routing-order: 10
contract-version: 1
routing-requires: [plugin validate]
wiqd-lifecycle-theme: Improve
wiqd-lifecycle-order: 1
journey: |
  [Improve]
  order: 2
  box-item: validate
  workflow-desc: for source, package and Marketplace validation and authorized repair
---

# Agent validation and repair

This workflow is contributed by `microsoft.validate` to the existing **wiqd** skill in stable
1P and 3P plugins. It uniquely owns explicit agent validation and report-bound repair. Core owns
general authoring, packaging and provisioning; the audience's account and publishing workflows
retain onboarding, enrollment, release approval and publication ownership. Their source prechecks
do not transfer those journeys here unless repair is requested.
Only the explicitly requested live-functional branch below may prepare a development target.
If that branch creates an isolated test DA, retain its cleanup provenance and
finish through [temporary DA cleanup](#7-offer-confirmed-temporary-da-cleanup).
Every terminal path after target creation, including failure or conversational
cancellation, returns there after active work and any chosen repairs finish.
This is a separate deletion decision, never implicit live-test permission.
Use plain language with the customer; keep internal schema/evidence mechanics out of normal replies.

## 1. Check compatibility

**Windows Copilot tool discovery (all three modes):** if a required WIQD tool is not visible and `tool_search_tool` is available, call it with the exact tool name (for example `{"query":"wiqd_validate_for_repair"}`). Resolve `wiqd_offer_plugin_repair` the same way before the initial check; resolve apply or verify when needed. “Check this agent” is an interactive check: it does not authorize edits and does not opt out of the choice. Only for explicit report-only/no-questions or advisory publishing checks, run ordinary `wiqd plugin validate` once instead of the repair-capable tool; return its report without a repair prompt. The initial tool list alone is not proof of absence. If lookup fails, explain that only validation is available before taking the shell-only path.

If sandboxing is on and a check needs HTTPS, tell the user which host it needs
before running the check.
If the sandbox blocks that host, report the check as incomplete, not the package as invalid.

Use compatible CLI and host-plugin releases and a fresh host session after plugin updates.
CLI installation/registration does not refresh host skills. In Copilot, inspect the resolved launcher's `plugin repair --help` once before the initial check. Parent options `--mode` and `--validation-report` select the unified interface for this run, **not** legacy host editing; a successful legacy-only help with just the `package` subcommand selects the compatibility path. An unavailable or ambiguous probe is not a legacy signal. Never probe by running a repair.

**Unified Copilot route (Source, Package, Marketplace):** capture the initial validation's complete native JSON stdout in a new private session file; keep stderr and the native exit code separate. Never reconstruct stdout from the terminal preview. Show the actionable findings. If the current host lacks authenticated choice, scoped tools or public-command dispatch, report that automatic repair is unavailable in this session and stop the repair branch. Do not offer a repair you cannot execute. Never substitute `Edit`, shell writes or the ZIP helper. This gate also applies to “fix it” continuations. With the bridge, follow [autofix](../references/validate/autofix.md) for the actual `validate → repair → validate` round; only a fresh native choice for these findings and destination admits repair.
For a request to check the **current Source project**, call `wiqd_validate_for_repair` with `{"mode":"source"}`. The tool uses the current project and `local` environment; only pass a different path or environment if selected. Never add `ai-mode` to Source or Package. On `invalid_validation_input`, correct the reported input and retry **this tool**, not PowerShell. If the bridge fails without this preflight result, report the blocker; do not silently rerun through a shell or present a shell result as repairable.

On Windows, look up the contributed tools `wiqd_validate_for_repair` and `wiqd_offer_plugin_repair` before the first check. When available, use the former **instead of a shell validation** with the same explicit inputs and preflight launcher. Treat its result as step 4. For actionable supported findings, show them and immediately call the latter with the returned baseline, selected finding indexes, exact targets and proposed text (empty for missing business input). It opens the built-in `ask_user` picker in the current terminal. The user selects Fix and revalidate or Not now with the arrow keys and Enter; Esc cancels. Do not issue your own confirmation or open a separate window. When it returns `awaiting_scoped_edits`, the public repair command is already running; use `wiqd_apply_repair_fields` with the same baseline and exactly the returned targets. This applies the user's reviewed values (including anything typed in the form). A pending tool call is not a repair receipt. No raw `Edit` or homemade grant. Use this route for Source, Package and Marketplace. The tool returns the public repair envelope and independent recheck; do not validate or upload twice. If it returns `requiresFreshEvidence`, prepare the originally requested evidence for its returned artifacts, then call `wiqd_verify_plugin_repair` once with those new current-input files. Do not start a second repair or gather unapproved live evidence. If a scope is not supported by these tools, keep the findings and report the limitation.

Missing commands or rejected current modes are upgrade blockers: report them, do not
install, publish, change config or fall back to old modes automatically.

## 2. Select scope and inputs

**Repair continuation:** If the user asks to fix identified validation findings, including
“fix it”, “fix the issues” or equivalent requests in the user's language after this workflow's report, read
[autofix](../references/validate/autofix.md) now. Retain this workflow as owner until revalidation or a
concrete blocker; do not restart generic validation or hand the entire task to general editing.
If several reports could be meant, ask which. For “validate and fix”, first complete steps 2–4,
then use step 1's selected route. A validation request is not a unified repair grant.

| Request                                            | Mode                                    |
| -------------------------------------------------- | --------------------------------------- |
| Validate my agent, saved source or source manifest | `source`                                |
| Validate a package/ZIP                             | `package` (CLI default)                 |
| Partner Center / Marketplace validation            | `marketplace`                           |
| Both package and Marketplace validation            | `marketplace` (includes package checks) |
| Explicit live functional validation                | `marketplace`                           |

Say which scope will run. Source runs offline one-shot diagnostics on the saved
declarative-agent file registered in `appPackage/manifest.json`. It does not start an LSP server,
build, upload, require a ZIP, or write reports. Use the confirmed project and environment
(`local` by default).
Do not add Marketplace merely because a ZIP exists. Package uploads captured ZIP bytes to TDP and
may request sign-in; Marketplace includes TDP and StoreOps on the same captured ZIP.
Missing auth/EULA or headless interactive failures are blockers,
not warnings that imply validation passed. Follow the orchestrator's human-consent EULA guidance.
Use the supplied final ZIP or CLI discovery under `appPackage/build`; ask if selection is unclear.
For package/Marketplace without a ZIP, read `references/wiqd-core/package.md` and build only when
authorized. That workflow first checks `--mode source` with the same project/environment; never
call default validation as a pre-build gate. Package with an explicit output path and use the
returned `data.outputPath`, not the newest ZIP.
Old `static`, `deep`, `manifest` and comma-combined modes are rejected with migration guidance;
do not retry them or invent aliases.

For source or package mode, explicitly show the orchestrator's caller/default marker
before any plan or input question, including plan-only requests. Do not reuse a
Marketplace marker from an earlier request or mode.

### Marketplace journey navigation

When the resolved mode is `marketplace`, replace the orchestrator's default journey
marker with this high-level Marketplace publication journey:

`📍 Build → Provision → **Validate** → Publish`

Render it as normal Markdown with Validate highlighted, not as a code block. Show
this single marker before the startup overview and any intake questions; do not
also show the default marker or replace this roadmap with the detailed validation steps.
Keep it during this Marketplace invocation, including no-live checks, supplied-evidence
replay and same-mode repair. Source/package-only validation and org publishing do
not select this override; retain their caller/default navigation. Restore that
navigation when this invocation returns or the mode/request changes.

The marker describes the customer's high-level Marketplace publication goal, not
executed steps or new authorization. Do not infer that Build or Provision completed,
provision a target or publish because those stages appear here. All existing source
prechecks, scope/target approvals, live-testing and publishing boundaries still apply.

### Marketplace startup overview

For a new Marketplace request, show a short overview once, in the user's language,
before any scope, ZIP or listing questions or any listing, evidence or validation commands.
Use the steps below, adapting the optional live-testing step to any already explicit
live/no-live or supplied-evidence scope. Source/package-only requests and repair
continuations skip this overview.

Show this overview immediately after the Marketplace journey marker, not instead of it.
Render the overview as a numbered list with one item per step, not a single paragraph.
For an English response, keep these five labels verbatim and in this order; do not
rename or merge them. Translate the labels when responding in another language.

1. **Collect listing information**: Reuse a valid saved listing or collect the needed details,
   then show an HTML preview for your confirmation.
2. **Authorize functional testing**: Confirm eligibility, the target and required approvals
   for selected live checks. Skip this step when live testing is not selected.
3. **Wait for validation to complete**: Run the agreed checks in the background and wait on
   the same job, including only eligible live checks you selected and approved.
4. **Auto-fix issues and re-validate**: Explain fixable findings, apply supported fixes and
   re-validate only with your authorization; otherwise skip this step.
5. **Review the validation report**: Review the final HTML report with passed, failed and
   incomplete checks, remaining findings and next steps.

Initial scope/ZIP selection and the live/no-live choice below remain prerequisites
before listing commands. Stage 2 covers separate approvals for selected functional
checks, not a second scope choice. Initial findings may be shown before repair
permission; stage 5 reviews the final report after authorized repair/revalidation
or its skip. Do not repair by default or delay explaining findings until after repair.

Say that this workflow does not publish the app. The overview explains the plan; it is not
consent for uploads, installation, target calls, repairs or publishing. Do not add a separate
confirmation; continue to the existing scope choice or the already selected path.

### Marketplace live-testing choice

Before any Marketplace listing command, evidence preparation or validation, resolve
live/no-live scope. For a Marketplace or Partner Center readiness request that does
not explicitly select live or no-live checks, use the native choice tool
(`ask_user` in Copilot) with these two choices and **wait for the answer**:

```json
{
  "message": "Which Marketplace validation scope should run? If the selected package has a connector missing from your M365 Copilot app, choosing live authorizes WIQD to upload and personally install the original ZIP once in your current Microsoft 365 tenant, without a second install prompt. Existing matches are reused. With live testing, WIQD will enable the selected plugin for future chats in the M365 Copilot app if needed and leave it enabled after validation. Only that plugin's setting changes. You handle any required sign-in or Allow. Live connector testing starts with one metadata-only discovery turn to list registered tools and, if available, the connector’s runtime operation schema. It then runs up to 12 distinct eligible read-only operations in total, in one fresh validation chat with one turn per operation. If the tenant blocks transcript access and live tool names cannot be verified, WIQD will announce and try up to three ZIP-declared no-input, read-only metadata tools, or one reviewed public or metadata lookup instead. Each runs at most once without downloading a transcript, within that same limit. Reviewed reads may reuse typed public or service-metadata results. Each resource operation may read one existing resource's metadata or one non-recursive first page. A verified listing may supply the first file or folder ID or path to reviewed metadata reads on the same connection. It does not read file contents/message bodies, follow further pages, write data, change accounts or sign in. If a supported receipt omits its result or the arguments to a connector metadata read, the diagnostic may save its full unredacted transcript privately on this device, including earlier turns, connection lookup data and file/folder metadata. The reviewer may compare a disclosure-safe connector guide with the answer. Neither option publishes.",
  "requestedSchema": {
    "properties": {
      "scope": {
        "type": "string",
        "title": "Validation scope",
        "enum": [
          "Package and Marketplace checks without live target calls.",
          "Include live functional/connector testing, subject to eligibility."
        ]
      }
    }
  }
}
```

Do not silently default to no-live checks. Readiness-only wording, "do not publish",
an unpublished app, a missing agent ID or a missing listing do not resolve this choice.
If the native tool or confirmation is unavailable, or the user dismisses or cancels
the choice, stop before listing commands, evidence preparation or validation and
report that scope remains unconfirmed.

Reuse explicit live/no-live instructions or a choice already recorded for this
request; do not ask again. Source/package-only, offline, explicit AI-off, mock and
supplied functional-evidence replay requests retain their explicit scope without
this prompt. Repair continuation keeps the original selection unless the user
explicitly changes it.

The first choice keeps Marketplace mode, including package uploads, without new
target calls or development-target preparation. The second choice authorizes
one personal original-connector installation on verified absence; it does not
authorize publishing, sharing, DA deployment or connector sign-in/Allow.
Name the selected plugin in the live choice when known. For an explicitly live
request without the disclosure, cover both installation and lasting enablement
in the existing whole-listing confirmation before either action. An old or
explicitly run-only approval does not grant permission to change defaults.
Honor an existing-only restriction or an earlier, narrower selection.
Preserve the other bounded-call and target approvals
below. If live checks are ineligible or blocked, report the blocker; do not silently
substitute no-live validation.

**Live functional intent:** Only explicitly requested live functional checks, including
the confirmed live choice above, need a runtime
target. Marketplace validation alone, an unpublished app, static/offline checks and supplied
functional-evidence replay do not authorize deployment. Explicit AI-off or mock requests do not
prepare a target; report incompatible live options instead of overriding them. Preserve the selected
modes, original ZIP/hash, listing and requested call/time budgets. A missing store listing is
not proof that a personal development target is absent.
For a fresh explicitly live request, state the aggregate operation budget and
per-operation one-resource/one-page limit and the bounded receipt-only fallback
in the startup summary. Include those bounds in the existing whole-listing confirmation if the expanded scope was
not already selected. Never enlarge an earlier or narrower grant. If the user did not
select the disclosed live choice or explicitly authorize transcript export,
include its disclosure in the already required whole-listing confirmation: make
clear that proceeding also covers the conditional local export for this run.
Do not add a transcript question or checkbox, or reopen a completed confirmation.
Honor receipt-only/no-export instructions and continue without exporting if
this run has no approval covering export. Do not silently expand
an earlier public-only/service-metadata-only approval or an explicit restriction.
For explicit live checks of the actual packaged DA, an existing agent ID is optional: reuse one already supplied or
verified; otherwise default to local development-target preparation. Do not ask for an
agent ID or whether the user has one as an initial required field.
For a root tool connector, use [Cowork connector preparation](../references/validate/cowork-target.md),
not DA preparation. For mixed packages, Work IQ tests the actual packaged DA and
Cowork independently tests the root connector. Never create or provision a DA
wrapper for a connector, even if an old host exists. Ignore root `agentSkills`
when choosing live targets: their presence neither adds a skill run nor removes
the DA or connector run. With skills alone, continue package and Marketplace
checks without a live target. Do not ask the user to
author JSON, create another profile, supply complete inventory or strip package
features. Test only the independently eligible components; do not claim omitted
surfaces were covered. Except during the visibility and enablement pauses below,
known component setup/eligibility blockers do not cancel
the other component. Shared input-integrity failure or cancellation stops collection.
For a packaged DA, compare account emails; for a root connector, verify both account and tenant.
Before blocking live DA work on Work IQ extension inspection, follow the
[executable readiness check](../references/validate/current-agent-evidence.md#work-iq-collection-for-the-actual-packaged-da).
`override-unvalidated` means an explicit path still needs a version probe, not
that Work IQ is missing. A successful probe resumes the separate eligibility
checks; it does not establish identity or authorize target calls.
For selected live DA testing, follow
[Compare the reported accounts](../references/workiq/ask.md#compare-the-reported-accounts)
using `wiqd auth status --json --skill wiqd` and
`wiqd exec workiq --skill wiqd -- config show` before
preparing a deployment or using an existing target. Only a verified email match
continues under the existing approvals. Compare the signed-in Core
email with `defaultAccount` from Work IQ `config show`. Never ask a chat
for identity; this does not verify the Work IQ tenant. Show the observed Core and
Work IQ emails, command/field sources and comparison reason in this local Copilot
conversation before an account question, including on a match or authorized recheck.
Keep these details out of shared reports, telemetry and exported evidence.
On `mismatch` before dispatch, pause DA
work and explain which observed emails differ. Offer **Continue** after the user
aligns the sessions, or **Skip live DA checks**. On Continue, re-run **the
Work IQ comparison** once; never switch accounts on the user's behalf or
repeat a target call. On `unknown`, report the reason without recommending an
account switch or running a second email lookup automatically. For an explicit
Work IQ authentication requirement or a missing configured default account,
follow [Sign in to Work IQ and continue](../references/workiq/ask.md#sign-in-to-work-iq-and-continue):
ask in Copilot chat, run Work IQ login through WIQD only after affirmative
consent, then recheck once before resuming. Do not treat every unknown result
as signed out. Neither result blocks
independent checks or permits provisioning solely to clear an account blocker.
For Cowork, follow [Check the Cowork account](../references/validate/cowork-target.md#check-the-cowork-account)
using existing auth-status and Cowork whoami commands before using a connector,
including an existing installation. Require matching accounts and verified tenant
eligibility; matching emails alone cannot establish the tenant. A
`coworkIdentityBlock` stops Cowork calls, not independent checks. Handle a confirmed
account or tenant mismatch as an interactive pause, not a final result.
For confirmed Cowork signed-out status or an authentication-required diagnostic,
follow [Sign in to Cowork and continue](../references/validate/cowork-target.md#sign-in-to-cowork-and-continue):
show the local account details, ask sign-in-or-skip in Copilot chat and wait before
another user question. Only affirmative approval runs `wiqd exec cowork --skill wiqd -- auth login`
once. Recheck sign-in and both accounts afterward; preserve the tenant/original-run
guards and consumed calls. Other unknown or permission failures do not trigger login.
A target blocker does not prevent collecting and confirming the Marketplace
listing. Retain the selected live scope. Do not finalize a paused check as
skipped without the user's choice. If the user skips it, continue eligible checks
without implying its live check passed or changing the whole request to no-live.

### Resume after an account or tenant mismatch

For Cowork in Copilot CLI, use this handoff when its read-only account check finds
a mismatch, or when request preparation (`data.coworkIdentityBlock`)
or validation (`data.validation.coworkIdentityBlock`) returns `result: "mismatch"`.
Show the local comparison details from **Check the Cowork account** before
asking: the observed Core and Cowork emails, their sources, the specific reason,
and separate tenant/original-binding verification or limitation. If the blocker
alone does not expose both emails, use the existing read-only account commands
once; do not infer addresses from the blocker or retry a target call. Do not
publish these own-account details in shared reports or exported evidence.
Tell the user: **Switch the mismatched CLI session to
the work account and organization intended for this validation, then choose or
reply Continue here. I’ll recheck before resuming.** If a run or installation
already exists, this means its **original** account and tenant. If WIQD Core
already has the intended identity, ask the user to switch Cowork, not their
GitHub Copilot login. They can inspect `wiqd auth status` and `wiqd exec cowork auth whoami`
locally; do not ask them to paste the output or switch accounts on their behalf.

Use the native question tool (`ask_user`) to offer **Continue** or **Skip live
Cowork checks**, then wait. No reply means no retry. Skip makes no further
Cowork calls; keep completed evidence and continue independent checks.

On **Continue**, repeat [Check the Cowork account](../references/validate/cowork-target.md#check-the-cowork-account)
**once** in the same profile using `wiqd auth status --json --skill wiqd` and
`wiqd exec cowork --skill wiqd -- auth whoami`. Only a verified account match
with the required tenant and original run binding permits resuming the pending step.
Keep the original ZIP, listing, approvals,
remaining budget and any discovery or receipt binding. For a saved installation,
do one read-only receipt check; matching each other does not prove the sessions
own that receipt. Never repeat an upload, enable request or already attempted
test. If a saved step was already consumed, retain its evidence rather than
restarting it. If the comparison or the original binding still reports `mismatch`, explain
why and offer the same choices again; do not poll or start a fresh run.
For `unknown`, report the diagnostic instead of asking the user to switch.
This handoff is not a connector **Connect** prompt and does not apply to
Work IQ's email-only comparison, direct CLI commands or CI.

### Cowork prerequisites before listing intake

Inventory first: follow the [connector inventory procedure](../references/validate/cowork-target.md#inventory-the-connector-before-selecting-a-case)
for all known operation names, separately from selection of bounded read-only
checks. Preserve the resulting `--connector-inventory-file` for final Marketplace
validation. Report documented, declared and discovery-based names without
calling unselected tools or claiming complete live availability.

Inspect the package's actual connector source first. All schema-supported root
remote/local MCP, OpenAPI/Power Platform and plugin-backed sources retain matrix
visibility independently of live readiness. Runtime-only OpenAPI inventory and
missing source-specific receipts are evidence limitations, not missing tools or
failed ConnectionVault auth. Use Cowork for the exact approved safe operation
on each supported root tool source; source type or missing complete inventory
must not veto a ready case. Capture once, assess native source-appropriate
receipts and leave missing proof unverified rather than claiming no test ran.
Do not use the legacy Work IQ MCP path, create a wrapper or force new sign-in.
Preserve the matrix and independently eligible checks.

For selected live root connectors, first follow the non-invasive readiness and
missing-prerequisite handoff in
[Cowork connector preparation](../references/validate/cowork-target.md). Check the installed
Cowork CLI version and supported account/acquisition metadata, inspect the ZIP and assess
whether a safe case is possible without a Cowork turn. A missing Marketplace
listing is not a readiness blocker. The high-level startup overview does not
require listing questions before these checks.
When waiting for the local executable, call the prerequisite and installer
link **Cowork CLI setup**, including after listing confirmation. For the
connector's plugin page, use **Open \<plugin name\> in the M365 Copilot app** instead.

Keep the ZIP manifest app ID, root connector ID and acquired Cowork `T_` ID
distinct. Compare only documented like-kind app IDs; investigate an ambiguous
`appId` using supported metadata/help and accessible producer mappings yourself,
not by asking the user for technical association evidence. A unique acquired,
unblocked connector with the matching element ID and operational source/auth
definition is eligible despite a different or unresolved parent catalog app ID.
For OpenAPI, compare the catalog's `apihub` provider and auth type/reference with
the ZIP declaration. Keep real component conflicts and ambiguity blocked;
do not weaken ZIP/listing integrity or the actual DA's deployment binding.
Ask only for a concrete
human-resolvable target/ZIP choice, not a generic resolve/continue/cancel menu or
another live-intent confirmation. If no such choice can resolve unavailable
association evidence, report the limitation and continue eligible independent work.
Review every known tool. Prepare a documented minimal-input public, non-content connector-metadata or
resource-metadata case for each eligible operation, or reuse authorized fixture
inputs within their remaining budget. Record a planning reason for every
exclusion; do not stop after finding the first runnable read. The agent
uses the same whole-inventory connector evaluation flow for all supported tool
sources. Derive a bounded producer/consumer plan from documented schemas; no
connector-specific questionnaire. Report incomplete coverage, blocked effects
and known failures separately from Marketplace findings. The agent
supplies tool names and arguments, not the user. Do not add a provider-specific
form, mandatory test-file request or separate connection-lookup checkbox.
Routine existing-connection resolution is part of the selected live check;
record it internally as `allowConnectionDiscovery: true` when needed, preserving
explicit restrictions and historical frozen reviews. No new connection, login
or consent is performed.
If a candidate lacks input or access, consider another independently safe case
before dispatch. Otherwise mark that affected check not run and continue other
eligible validation work without another question. Ask only for an unavoidable
target or access-scope decision, not to improve optional sample coverage.
For the newly disclosed resource-metadata scope, one documented metadata read or
one non-recursive first page may be the primary sample itself. Prefer documented
root/default context and the smallest supported page size/field selection; do not
require a test-file ID when that operation requires none. Empty pages are valid.
Do not follow further pages, recurse, bulk export, read contents/profiles/credentials,
change accounts or create/upload data. Do not skip a documented eligible metadata
listing merely because no caller-supplied fixture exists.
Reuse already resolved target/data permission and listing answers. Except for
the setup verification pauses below, a blocked connector does not cancel eligible
independent work or restart listing questions.
Explicit validation cancellation stops the whole request.

Source/package-only, no-live, AI-off, mock and replay skip these readiness calls.
Actual Marketplace evidence collection and validation still wait for the applicable
whole-listing confirmation and separate approvals. Do not use the request helper
or a target send as a readiness probe.

### Marketplace listing

Source and package skip collection. For Marketplace, ask the CLI to read the listing
from `<collection-workspace>/.validate/listing.json` using the command below. The collection workspace is
the known agent project, or the supplied ZIP's directory/ZIP-only folder.

```bash
wiqd plugin get market-listing --agent-folder "<collection-workspace>" --json --skill wiqd
```

Include `--listing-file "<supplied-listing.json>"` when explicitly provided.

- **Command succeeded:** skip collection and go directly to
  [whole-listing HTML review](../references/validate/listing-collection.md#review-the-complete-listing)
  using the returned `data.listingPath`. Keep the listing unchanged; do not reconfirm individual
  fields or force a legacy-format upgrade.
- **Error code `"404"` or `MARKET_LISTING_INVALID`:** follow
  [listing collection](../references/validate/listing-collection.md) to collect and save a replacement
  with `add-market-listing`, then generate its HTML review and wait for whole-listing confirmation.
  Only then use its returned listing path; do not prepare evidence or validate before confirmation.

Both paths require just one overall HTML confirmation before Step 3. After the user confirms, run `plugin preview market-listing --verify-preview` with that exact returned preview path and listing. On `data.unchanged: true`, proceed with the selected scope. Never infer a media change from pasted SHA-256 strings or a prior conversation's mismatch claim; do not generate a second preview just to compare hashes.
Confirmation approves the listing; it does not select a different live target.
Resume the [Cowork connector branch](#cowork-connector-branch) for every live root
connector, including remote MCP with omitted authorization. If the ZIP also
declares a DA, preserve its independent Work IQ route.
The command checks the schema; do not judge validity yourself or inspect the schema.
Other CLI errors are blockers, not permission to replace a file.
The writer saves to the default workspace path; an invalid external listing remains untouched.
The CLI owns schema checks and JSON construction. Do not copy schemas into the skill.
Pass the selected absolute path as `--listing-file`. Partner Center account/offer setup
is not required for validation.

### Cowork connector branch

For selected live root connector checks, follow
[Cowork connector preparation](../references/validate/cowork-target.md), reusing the earlier
readiness results and resolved permissions. Do not repeat the prerequisite
questions or listing intake for unchanged inputs. If the connector is missing,
follow the original-package installation branch, requiring a read-only
Cowork validation preflight match before provisioning; after the disclosed live
selection do not ask again to install. Persist and reuse the same
`--install-if-missing` run UUID. A historical receipt does not prevent one
upload after a fresh verified catalog miss. Immediately give the user the clickable
M365 Copilot app plugin link from the receipt. Distinguish a new upload from a saved
receipt. After this run uploads, pin the receipt's exact `titleId`, run UUID
and `deploymentRecordPath` before the first catalog read. Use the
`cowork-installation/1.0` guarded check/enable review for visibility and
enablement, and `cowork-discovery/1.2` with the same receipt for testing.
Never use a stale same-connector title as a substitute or send a manual
enable command after an upload. Component-based acquisition selection is
for pre-existing reuse only. For readiness, post-upload checks, **Recheck now** and enablement
verification, read the default `plugins list --json` first. Use `--include-agents`
as a supplemental view when the default does not identify the connector, never
as the only list. Reuse a verified match in either; require reliable absence in
both before treating a lookup as a miss. For this run's accepted upload, if
persistent enablement is approved and no attempt is reserved, tell the user
“I'll check **\<plugin name\>** and enable it for future chats only if needed.”
Use `action: "enable"` as the first lookup; **do not run a separate `check` first**.
The helper verifies the receipt and uses that same catalog match to enable only
if disabled. On `enabled`, proceed to discovery without a write. On
`enable-requested`, verify the saved settings using read-only checks below.
On `not-visible` with `enableAttempt: not-recorded`
(`nextAction: ask-check-and-enable-or-stop`), no enable command was sent.
Show the receipt link and use `ask_user` with **Check and enable if needed**
or **Stop validation** and wait. The first choice runs `action: "enable"` once
with the same receipt. On another miss, offer the choice again; do not poll.

For **read-only visibility** after a fresh upload, check immediately; after a
reliable miss wait 30 seconds, up to three automatic checks. On exhaustion
offer **Recheck now** or **Stop validation**. A **Recheck now** choice, including
one already on screen, runs `action: "check"` once; it never enables. If it finds
the installation disabled, offer the distinctly labeled combined action only
under the original enablement approval with no reserved attempt. If still absent,
present the read-only choice again and wait. Stop ends the request without final validation.
Show `coworkInstallation.message` on `not-visible`: distinguish an accepted
upload from the exact title missing in WIQD's own lookup and say whether this
run recorded an enable attempt. If the direct Cowork CLI lists that title,
report the two observations separately, not that the plugin is missing.
A browser-visible plugin alone does not resume testing. Never upload again,
restart the timer or retry failed, ambiguous or identity-changing reads.
If the recheck stops on identity, surface the reason and the exact recovery
command from the receipt check, not just “restore sign-in.” Distinguish an
expired or signed-out CLI from a timeout, unreadable response or identity
mismatch. After the Cowork validation preflight returns `match`, resume
the same saved listing and receipt with a read-only check, not another upload.

**Deleted reuse target:** Recheck the previously reused title immediately
before enablement and on read-back. If both catalog views reliably show the
old title and every possible connector match absent, use this run's unspent
`--install-if-missing` with `--previous-acquisition` and the original identity
and listing. This applies even after an enable acknowledgement, but only
before any upload attempt or business operation. Verify the replacement by
its own receipt. A surviving title with changed auth, an ambiguous read, or
a miss after this run uploaded is not permission to reinstall.

After listing confirmation, for a verified reused acquisition that
needs enablement under the disclosed live scope, **tell the user before the
write:** “I'll enable **\<plugin name\>** in your Cowork CLI profile and save
the preference to your account for future chats. I won't turn it off after
validation.” Follow the [connector setup steps](../references/validate/cowork-target.md#give-the-user-the-setup-link-before-discovery).
Skip the write if already enabled. For both new and reused acquisitions, a
reserved or issued attempt permits read-back only; do not repeat the write.
Unless the deleted reuse target transition above applies, retry **only the
read**: check immediately, then up to twice more at 30-second intervals if
inconclusive. On both flags true for the exact acquisition, report **enabled in
the Cowork CLI and saved to your account** and continue to discovery. This is
not proof of the web switch, provider auth or usable tools. Otherwise follow
the [post-enable verification handoff](../references/validate/cowork-target.md#verify-the-enable-request-without-repeating-it):
pause on exhaustion with the current plugin link and **Recheck now** or **Stop
validation**; never restart the upload or enable write. Stop on identity or
source conflicts and policy blocks. Unknown auth is not a request to sign in.

After confirmation and setup, ask Cowork for registered tools with the metadata-only discovery request; for a
broker use its registered connector schema reader if available. Build the
review from `coworkDiscovery`, not a documentation-site tool list. If its status
is `connection-required`, stop case planning. If it is `unavailable` with
`chatReviewHandoff`, say **no tools could be verified**, not that auth is required.
Before the question, show both links:

1. **Open \<plugin name\> in the M365 Copilot app** (`pluginUrl`). Under
   **Connections**, select **Connect** beside the named connector if shown as
   **Not connected**; the user completes any provider sign-in.
2. **Open validation chat** (verified chat link or [Open M365 Copilot app](https://m365.cloud.microsoft/cowork)
   with the exact title and local time under **Recent**). If the page has no
   Connect control or the chat still asks, choose **Review plugins → the named
   connector → Connect**. Do not send another message or ask the user to connect twice.

After connecting by either route, offer **I connected \<connector name\> —
recheck this validation chat** or **Skip live connector checks**. Only explicit
confirmation permits one metadata recheck in the original conversation.
Follow the [in-chat connection handoff](../references/validate/cowork-target.md#if-discovery-returns-connection-required)
or the
[web-only prompt instructions](../references/validate/cowork-target.md#if-discovery-is-unavailable-without-a-native-connection-card).
When discovery returns `searchEvidence`, distinguish a successful search from a
verified tool list. Attribute any reported count to Cowork's answer, explain
the recorded transcript recovery outcome, and use only verified names for cases.
When `reportedNameCheck` is present, show how many sampled answer names matched
the ZIP and which did not. Label a pass **Reported names vs. ZIP declarations**
only; do not promote answer text to registered tools or tested operations.
For an explicit tenant allowlist denial, do not redirect to sign-in. If the
helper returns `declaredToolCheckAvailable: true`, follow the
[receipt-only sample within the approved live scope](../references/validate/cowork-target.md#if-discovery-is-unavailable-without-a-native-connection-card).
Announce the selected tools, inputs and expected results, then run each once without
another question. Prefer the no-input metadata smoke plan when `declaredSmokeBudget`
is returned. Never combine it with the single-tool fallback. Skip if no eligible
read or remaining budget exists. Only this narrow exception may use reviewed ZIP-declared names
without verifying live registration first; the live inventory remains unknown.
Never retry a business operation because of a later connection prompt. The workflow creates
the inventory-wide reviewed case file internally, checks installation/version, intended identity,
exact acquired package and independently documented effects and inputs for each operation. Existing caller-reviewed
files may be reused unchanged within their approved scope. Use
`--cowork-test-file "<review.json>"` on request preparation for the connector. Read the
[evidence guide](../references/validate/current-agent-evidence.md)
and use only an exactly identified acquired Cowork plugin. The file authorizes
only the reviewed cases within the authorized data scopes and shared budget. The observed eMem public lookup is
one invocation example, not complete inventory or proof of a sandbox.
Do not demand another consent for the same approved diagnostic; missing scope
or identity still needs clarification. Do not sign in, click Allow,
provision a DA wrapper or silently retry. Cowork approval denial and disabling
default connectors reduce scope but do not enforce a general read-only sandbox.

The CLI returns `coworkEvidencePath` and `coworkEvidenceSha256`; verify and retain
them with any separate DA evidence. If it also returns `coworkOperationConnectionHandoff`,
show the same plugin-first and chat-fallback links in the M365 Copilot app, **without**
offering a recheck. Follow the
[operation handoff](../references/validate/cowork-target.md#if-a-connection-prompt-appears-during-an-operation).
The sent request keeps its receipt; unverified execution is not “not run.”
Unsent cases remain not run. Do not retry or offer the discovery recheck.
Continue current-host policy assessment as
normal. Final validation uses `--cowork-evidence-file "<coworkEvidencePath>"`
and the unchanged functional/AI evidence files. Omit `--cowork-test-file` and
live target IDs from final replay. A prior Cowork evidence file is no-call
replay, not authorization for another request. Explain missing or incomplete
Cowork evidence alongside manifest results and any eligible DA results.
The four-column matrix verifies invocation only when supported by native
receipts; response, citations and accuracy must retain their own limitations.
Missing or unusable Cowork CLI: offer consent-gated installation or manual guidance,
then applicable manifest checks and eligible DA work continue with the limitation.
No enforced sandbox or complete tool inventory is a prerequisite for this bounded
consent-scoped check; never claim either was established.

## 3. Run validation

Use the desktop validation/repair tools from step 1 for supported scopes. For Source, Package, or Marketplace with the confirmed listing and supported AI/functional evidence options, invoke `wiqd_validate_for_repair` once and continue to step 4 with its returned baseline. The shell examples below are **not** an alternative for those interactive checks. If the selected scope needs a Cowork, connector inventory, or browser option that the bridge does not accept, run ordinary validation with that full scope; do not silently drop evidence or offer an unsupported desktop repair.

For source:

```bash
wiqd plugin validate --mode source --path "<project>" --env "<environment>" --json --skill wiqd --workflow validation
```

**Capture the first check, not a second invocation.** For unified Copilot runs with a trusted adapter, let it capture and retain the one invocation. For a shell-only session, capture the same stdout for diagnosis; this file does not create an adapter or authorize repair. In a shell-only PowerShell 7.4+ session, use the following wrapper _instead of_ running the example above separately. `$launcher` is the absolute preflight launcher and `$validateArgs` is the exact argument array for this check, including `plugin`, `validate`, `--json` and the selected mode and inputs. For Marketplace wrap only the final `plugin validate`, not evidence preparation. Keep the path and exit code with this session round. The captured file is local input to repair, not an uploaded artifact.

```powershell
$roundDir = [IO.Directory]::CreateTempSubdirectory('wiqd-validation-round-').FullName
$baseline = Join-Path $roundDir 'baseline.json'
& $launcher @validateArgs > $baseline
$validationExit = $LASTEXITCODE
```

On POSIX, use a fresh `mktemp -d` directory with `umask 077` and redirect only the native command's stdout there. Do not merge stderr. Read the saved JSON even on exit 1; proceed only for a completed same-mode result (`data` or `error.data`), never for a provider failure, mock output or partial JSON. Do not rerun or guess a baseline if the original was not captured. Release the session's temporary file after the round and its comparison are finished.

For package:

```bash
wiqd plugin validate --mode package --package-file "<final.zip>" --json --skill wiqd --workflow validation
```

For Marketplace, follow [current-agent evidence](../references/validate/current-agent-evidence.md)
to prepare evidence in this session and run validation as a host-managed background job.
Use the same ZIP and listing for preparation and validation.
For selected live root connectors, use [Cowork connector preparation](../references/validate/cowork-target.md).
For an independently eligible packaged DA, use
[development target preparation](../references/validate/development-target.md) only for that
DA. Reuse an exact verified target or prepare the actual packaged DA with its
required approvals. Add its `--agent-id` independently of Cowork availability.
If the DA is blocked, omit its ID and continue eligible Cowork checks; if Cowork
is blocked before a reviewed case can be formed, omit its live flag and continue
eligible DA checks. When both are ready, one request-helper invocation carries
both component inputs and returns separately bound captures.
No-live/replay skips all live preparation. Final assessment/replay omits live IDs
and test files and never recollects. Cowork creates no DA cleanup target.

Keep the host job handle, report running honestly, and retrieve that same job's output on completion;
do not start a duplicate run to check status. Let the CLI report execution errors.

## 4. Show the result

Read `data` or completed non-pass `error.data`. Use `validation.result` for the overall result,
not the exit code or policy-only `report.result`. For source, show checked files and actual
diagnostic codes, severities and locations; there is no ZIP, output directory or HTML link to invent.
For a completed Marketplace run, no confirmed must-fix findings means PASSED when
package validation completed without blockers, even with unverified policy checks
or suggestions remaining. Keep those checks and counts visible; do not override the
native verdict or claim every check passed. Actual provider execution, input,
protocol and report-publication failures remain non-success. After repair, use
fresh revalidation, never edit success, to establish that must-fix findings cleared.
For package/Marketplace show required fixes, incomplete checks,
`validation.outputDir` and a clickable Markdown link to the returned `validation.reportPaths.html`.
Show full passed, failed and incomplete policy counts, then one concise table:
**Issue | Severity | AI repair | Next action | Validation status | Policy | Policy description**.
Preview at most the first **five distinct failed policies** and, independently,
the first **five incomplete policies**, retaining their canonical order; passing
policies need no detail rows. Count policies, not individual checks or wrapped lines.
For each category above five, state its full count and exact omitted count.
Use **Completed (failed)** or **Incomplete** in the status column, localized to the
user's language. Package diagnostics retain their actual code, severity and location;
do not invent policy identities or apply the policy limit to them.
Use each policy's `autofix.supported`, `autofix.mode` and `autofix.reason`, not a new
model classification. Say **AI-fixable**, **AI-fixable - needs your input**, or
**External action required**, localized to the user's language. Missing legacy metadata
means **Repairability not recorded**, not unsupported. Show missing inputs/current blockers
separately from capability. Incomplete/error rows in this same table are
unverified, not confirmed defects, even when the policy supports repair. Never edit an
app to hide an evaluator error. When repair is authorized, collect all known missing
repair inputs together before any fixes; combine policies sharing one field.
Use `[Open HTML report](file:///...)` with a standard URL-encoded file URI as the target.
Do not show only a bare path/URI or wrap the link in code formatting.
Completed FAILED/ERROR runs can still have saved reports; do not guess paths after execution failure.
The output directory also retains the evaluated ZIP and supplied listing.

Keep the explanation short; the HTML report contains the details. Do not rewrite results or
present partial validation as official Marketplace approval.
Make **Open HTML report** prominent as the place to see **all findings, AI repairability
and next steps**, including omitted policies. Use this same bounded summary after repair.
The preview never limits validation or repair selection: read the complete canonical report
when planning repairs, including policies not displayed.
Describe outcomes, not internal evidence-preparation or revalidation command transcripts.
Do not ask the user to repeat a command already executed. Keep exact invocations internally;
show them only when requested or necessary for a genuinely user-owned next action.
This workflow does not publish; optional confirmed test-host cleanup does not
change publishing workflows or the validation verdict.

Recommend the next step: fix validation findings or incomplete checks after FAILED/ERROR.
After source PASSED, return to the previously authorized caller or continue authoring; do not
present source as final-ZIP readiness. After package/Marketplace PASSED, recommend the relevant
next lifecycle/publishing workflow with prerequisites unchanged, not an automatic submission.
A recommendation alone does not authorize edits or publishing.

## 5. Collect the repair decision

For the unified Copilot route, first apply step 1's host capability gate. A missing bridge is a blocker, even when `ask_user` and the general editor are available. On `awaiting_repair_choice`, show the findings and call `wiqd_offer_plugin_repair` before ending the turn. Its native **Fix and revalidate / Not now** form is the user's choice. An affirmative choice continues the same `plugin repair`; on `awaiting_scoped_edits`, invoke `wiqd_apply_repair_fields` and report the receipt and independent recheck. Decline ends the round. Do not ask a second, unbound choice in chat. The `ask_user` repair instructions below apply only to the legacy interface.

When called by a publishing workflow for advisory Marketplace policy checks,
return the actual result, report links and warnings to that caller after step 4.
Before returning, complete step 7 for any eligible temporary packaged DA awaiting its default-No cleanup choice.
Do not make policy repair or this repair-choice prompt a publishing prerequisite.
The caller still owns its independent source/package gates, authorization and
submission requirements; combined Marketplace results never hide package errors.
If the user explicitly requests repair, continue with the normal decision below.
Standalone validation keeps the same result and repair-decision behavior.

For actionable findings, this decision is part of completing the validation workflow. Show the
result and report link when produced in a progress message, then invoke the native choice tool before ending the
turn. A final findings-only answer skips this step. Use the user's language.
If the user explicitly requested a report-only response or no questions, respect that scope and
finish with the findings instead of opening a choice prompt.
Keep any temporary DA without a cleanup question when questions are excluded;
report its retained identity and cleanup status under step 7.

- **Actionable repair:** For a grounded source/package error or an AI-fixable failed Marketplace MF finding (or an
  explicitly selected warning/SF), call the host's native choice tool — **`ask_user` in Copilot** —
  with two choices: **“Fix and revalidate”** and **“Not now”**, localized to the user's language.
  Name the repairable finding and explain the applicable source, ZIP-copy or listing-only
  path followed by same-mode revalidation, or source edit → same-mode source recheck.
  For example: “Fix `<finding>` in a new package copy and revalidate with the same mode?”
  Adapt the finding and mode to the actual report; do not promise that all checks
  will pass.

  Invoke `ask_user` with this shape, adapting the question and localizing its text:

  ```json
  {
    "question": "Fix the reported issue in a working copy and revalidate with the same mode?",
    "choices": ["Fix and revalidate", "Not now"]
  }
  ```

  - An affirmative selection is repair authorization: continue to step 6 immediately, retaining
    this report/project/environment. Do not ask the user to type the choice or confirm again.
  - “Not now”, dismissal or cancellation: keep the report available and files unchanged,
    then continue to step 7 before the final reply.
    Do not start repairs, choose on the user's behalf or repeatedly ask.
  - Include required source project/build environment in step 6's grouped input collection
    only when using the source-build path. For ZIP-only or listing-only repair, include
    only required business information/assets; do not collect inputs policy by policy here.
  - Only if the tool is unavailable or interaction is disabled, and the user's requested response scope permits it,
    end with a localized text fallback: “Reply ‘Fix and revalidate’ to continue.”
    This fallback does not authorize repair. Do not imitate an interactive selector
    with Markdown checkboxes, invoke `Read-Host` or start another CLI to collect the choice.

- **No selected repair work or only blockers:** Give the applicable next action or missing input
  (such as service access, listing or screenshots), without promising automatic source repair;
  continue to step 7 before finishing.
- **Repair already authorized:** Continue to step 6 rather than asking for the same permission again.

Source/package/listing edits and revalidation require an explicit repair request or affirmative choice.
ZIP-only authors may use the bounded repair-package helper; do not ask them to invent a
source project or build environment. Listing-only repairs do not require a new ZIP.
Explain which path applies before collecting the decision.

## 6. Fix only when authorized

On the unified route, an accepted choice leads only to `wiqd plugin repair --mode <mode> --validation-report <baseline>` via the trusted host. A shell-only session cannot dispatch this command with the handoff; report that blocker instead of interpreting the legacy steps below. Supply collected business values through the scoped tools, not a direct `Edit`. On refusal or missing authority, stop without edits or revalidation. Only a usable repair receipt permits the separate, ordinary same-mode check. The host-edit sequence below is for a legacy-only pair.

Retain the result, selected mode, project/environment and, when applicable, returned report paths,
absolute ZIP path/hash, supplied listing
and any confirmed source-project/build-environment context for a follow-up. Validation alone does
not authorize source edits; use step 5's native choice when repair is actionable.

When repair is authorized, read [autofix](../references/validate/autofix.md) and execute its entire loop:
inspect all selected findings → collect all required repair inputs together → wait for
completed input collection → apply the planned fixes one by one → source recheck, or
explicit new ZIP → fresh Marketplace evidence → same-mode `plugin validate` → verified
progress and remaining findings. Do not edit or revalidate between user answers,
including for direct fixes that need no input. `validation` owns that loop.

After the loop finishes or stops, continue to step 7; do not uninstall between
repair rounds or while a live retry/setup continuation remains selected.

## 7. Offer confirmed temporary DA cleanup

Run this terminal handoff after success, final failure, non-live fallback
completion, repair decline/completion or explicit conversational cancellation,
and before returning to a publishing caller. First finish or stop active
target calls and background work. Paused setup and selected retries are not
terminal: retain the host for them. Do not restart validation to reach cleanup.
Cancellation never authorizes deletion or resuming cancelled validation.

Root connector validation never creates a DA or cleanup target. Do not inspect
or offer to delete a historical connector host or the personal Cowork installation.

**Eligibility to execute deletion:** Read the cleanup provenance retained by
[development target preparation](../references/validate/development-target.md#cleanup-provenance).
Only an isolated deployment proven to have been created by this validation
workflow for testing the actual packaged DA qualifies. Externally managed/caller-supplied/shared/production targets never do.
A personally sideloaded DA ZIP may retain an existing app identity; neither
upload success nor personal scope proves that its cloud resources are disposable.
Missing or contradictory creation/ownership evidence, partial or uncertain
provisioning, or a missing verified provisioning Title ID blocks teardown.
Never derive a deletion Title ID from the opaque runtime agent ID, a name,
an app GUID or a guessed suffix. Do not enumerate agents or reprovision to
manufacture cleanup evidence. Source/package/no-live and evidence replay
without a retained owned deployment have no cleanup prompt or uninstall call.
Retain local source, env files, original/generated ZIPs, preparation/deployment
records, all attempts, evidence and reports in every branch. Reuse an unchanged
same-run target's saved cleanup decision/result; do not repeatedly prompt
or execute a saved approval again. Each new validation run offers cleanup for
its eligible new or reused host: a prior run's Keep is not a permanent opt-out
and prior Delete approval is never reused. Bind the decision to this run and
exact target. A new explicit cleanup request requires
fresh exact-target confirmation and the same identity/ownership checks.

**Confirm once in Copilot:** For an eligible DA target with no prior decision,
show its actual name, saved provisioning Title ID and tenant/account. **Keep is
the default:** put Keep first and never preselect Delete. Explain
that this irreversibly tears down the test app's cloud resources through WIQD,
not merely its personal Copilot installation, while keeping local files/reports.
Use **`ask_user` in Copilot** and wait, localizing the question and choices:

```json
{
  "question": "Validation has finished. Delete temporary test DA '<name>' (Title ID: <saved-title>, tenant/account: <verified-identity>) and its test-app cloud resources? Local files and validation reports will be kept.",
  "choices": ["Keep temporary test DA", "Delete temporary test DA"]
}
```

Only **Delete temporary test DA** authorizes that exact operation. **Keep temporary
test DA**, dismissal, unavailable interaction or no answer means no deletion.
Report-only/no-questions requests keep the host without asking. Do not simulate
confirmation with prose, `Read-Host`, another CLI or an automatic default.
A hard CLI exit/lost session cannot show a confirmation or guarantee cleanup;
retained preparation evidence supports later explicit recovery.

**Execute only the approved teardown:** Reverify unchanged saved deployment
and exclusive resource ownership, then read
`wiqd auth status --json --skill wiqd --workflow validation` and require the
same signed-in M365 account/tenant as provisioning and confirmation. Missing,
inconclusive or changed identity blocks teardown; do not switch accounts or
invoke login automatically. For a packaged DA with a retained identity binding,
recheck the original preparation with `--dry-run --inspect-identity`, its original
`--expected-identity` and the displayed Core account. Never compare `tenant-1`
across invocations or use a newly captured binding to authorize deletion.
This workflow does not use the standalone command's
fail-open auth probe as proof of identity.
Follow [Core teardown](../references/wiqd-core/lifecycle.md)
using only the retained provisioning Title ID:

```bash
wiqd plugin uninstall --title-id "<saved-title>" --yes --json --skill wiqd --workflow validation
```

The affirmative native choice explicitly authorizes this exact noninteractive
invocation and its `--yes`; do not ask a second shell confirmation. Prior
validation, provision, sign-in/Allow, live-test or repair approval does not.
Save the exact approval and mark cleanup outcome unknown before dispatch, so
an interrupted or resumed session cannot execute the saved approval twice.
Never substitute env/project teardown or a direct backend/portal call.
Do not delete shared vault/auth registrations. If separate OAuth/DCR resources
are outside uninstall's supported footprint, disclose them as remaining or
unsupported cleanup rather than promising their removal.

Require exit zero, a non-mock success envelope with `command: "plugin.delete"`,
`data.mode: "title-id"` and `data.titleId` equal to the saved title before
reporting **deleted**. A confirmed failure is **failed**; timeout, lost response,
malformed output or uncertain deletion is **unknown**. A safety/identity blocker
is **blocked**; a refusal or unanswered choice is **kept** (no deletion).
Save the decision and result with the preparation evidence. Do not retry
destructive work automatically, repeat a saved approval, or treat "not found"
as verified deletion. Report cleanup separately from the actual validation
verdict/cancellation and immutable HTML/JSON reports. On kept/blocked/failed/
unknown cleanup, retain the exact target and actionable recovery information.
For a DA deployment, give its verified name, Title ID, exact runtime ID,
cleanup status, actual preparation/deployment record paths and available Copilot
links. Label missing information unavailable and never expose credentials.
