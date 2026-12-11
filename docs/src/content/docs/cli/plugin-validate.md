---
title: wiqd plugin validate
description: Check saved source offline, validate a final package, or assess Marketplace readiness.
---

Use `wiqd plugin validate` to check saved source, a final ZIP, or Marketplace readiness:

| Mode | What is checked | Inputs and effects |
| --- | --- | --- |
| `source` | Saved DA file registered in `appPackage/manifest.json` | Offline, no sign-in, ZIP, build, upload or report directory; checked files and diagnostics are returned. |
| `package` (default) | A captured final ZIP through Teams Developer Portal (TDP) | Existing ZIP required; uploads a read-only temporary copy and may require sign-in. |
| `marketplace` | Package validation **and** StoreOps policy checks on the same captured ZIP | Optional listing/current-host evidence; unverified policies are reported separately from the overall verdict. |

```bash
wiqd plugin validate --mode source --path ./my-agent --env local
wiqd plugin validate --mode package --package-file ./final.zip
wiqd plugin validate --mode marketplace --package-file ./final.zip --listing-file ./listing.json
```

Validation never builds, edits, provisions or publishes. A passing source check is not final-ZIP
acceptance, and a passing package/Marketplace result is not official certification.

## Source checks before a build or deployment

Select source explicitly for the offline authoring loop and CI. Use the same project/environment
as the lifecycle operation:

```bash
wiqd plugin validate --mode source --path ./my-agent --env dev --json
wiqd plugin package --path ./my-agent --env dev --output ./final.zip
wiqd plugin validate --mode package --package-file ./final.zip --json
```

Run each command only after the preceding command succeeds. Source checks the saved
DA file registered by `copilotAgents.declarativeAgents[].file` in the root app manifest,
not unsaved editor buffers or the whole project. `declarativeAgent.json` is the
default filename, not a requirement: a reference such as `agents/custom.json`
selects `appPackage/agents/custom.json`, which is also the path returned in diagnostics.
The project must contain valid `m365agents.yml` and `appPackage/manifest.json`.
If the app manifest declares an agent, its referenced saved file must exist within
`appPackage/`. A plugin without a declared agent has no declarative-agent source
coverage; this is not whole-plugin acceptance.
`--env` defaults to `local` and limits context to that environment. Missing deployment-generated
IDs are advisory; do not invent values before provisioning.

Source inputs and references must stay within the selected project's canonical root;
links or traversal into external files are rejected without reading their contents.
Source checks are limited to 4 MiB per file, 16 MiB total and 128 files.

Use source checks before packaging or provisioning. Provision builds its own upload;
a source pass does not prove that a later upload uses a previously validated ZIP.

## ZIP selection and options

Use `--package-file` to select the exact ZIP; a relative path is relative to the current working
directory. Explicit ZIP-only validation requires no source project. Without it,
`--path` (CWD by default) must pass structural project recognition and contain exactly one nonrecursive
`appPackage/build/*.zip`. Missing/ambiguous selection fails. The command never selects the newest
ZIP, builds automatically or falls back from a bad explicit path. `--env` does not select a ZIP.

`--listing-file`, `--ai-mode auto|copilot|off`, `--ai-timeout <seconds>` and
`--ai-evidence-file` apply only to Marketplace. The AI timeout is 1–1200 whole seconds
(default 240). Replay evidence requires
`--ai-mode off --ai-evidence-file "<evidence.json>"`. `off` does not disable deterministic network
checks. Source rejects ZIP/listing/AI inputs; package rejects listing/AI options.

For explicitly authorized read-only functional testing, add `--agent-id <deployed-id>`
in Marketplace mode. For a packaged declarative agent, validation automatically
compares the signed-in Core email with `defaultAccount` from `wiqd exec workiq -- config show`
without sending a chat message. `match` means the emails agree, not that the
Work IQ tenant or target access was verified. The approved test can proceed;
each request selects the matched account. `mismatch` means the emails differ;
`unknown` means one address could not be determined. Both stop live DA testing.
For the conversational account check, Copilot uses existing commands:
`wiqd auth status --json` for the signed-in Core account and
`wiqd exec workiq -- config show` for Work IQ's configured account.
For Cowork, it uses `wiqd auth status --json` and
`wiqd exec cowork -- auth whoami` (or supported `auth status` for sign-in state).
It does not require a new identity command. Matching Cowork emails alone do not
verify the tenant; the validator's existing tenant and original-run guards still
apply. An opaque Core tenant label cannot be compared with a Cowork tenant GUID.
In your interactive Copilot CLI session, Copilot shows the observed Core and
Work IQ/Cowork account emails, their command/field sources, and the comparison
result and concrete reason before asking you to continue, skip or sign in.
It also shows updated details after an authorized recheck and reports matches,
not only mismatches. A missing or ambiguous account is shown as unavailable
with its diagnostic. Supplied observations are labeled as supplied, not fresh
checks. Tenant verification is separate. These own-account details stay in the
local conversation; shared reports and exported evidence do not include the
addresses, raw configuration, tokens or identity bindings.
If Cowork is confirmed signed out or explicitly requires authentication, Copilot
asks **Sign in to Cowork and continue** or **Skip live Cowork checks** before
moving to another question. Only approval runs `wiqd exec cowork -- auth login`
once; you complete native sign-in. If chat cannot present it, run the command in
your terminal and reply **Continue**. Copilot rechecks Cowork sign-in, both accounts
and the required tenant/original-run guards before resuming remaining approved
work. Failed or cancelled login stays blocked without retrying login or earlier
target calls. Unknown identity, tenant mismatch and permission failures alone
do not trigger login. This is interactive-chat recovery, not automatic CLI/CI
authentication or connector-specific Connect/Allow consent.
On a confirmed mismatch, align the two sessions to the intended work account,
then choose **Continue** in Copilot to recheck, or **Skip live DA checks**.
If Work IQ explicitly requires sign-in or has no configured default account,
Copilot offers **Sign in to Work IQ and continue** or **Skip live DA checks**.
Only if you approve does it run `wiqd exec workiq -- auth login`; you complete
the native sign-in flow. If that flow cannot open from chat, run the command in
your terminal and reply **Continue**. Copilot rechecks the account comparison
once and resumes remaining approved DA work only on a fresh match. It does not
repeat earlier target calls or switch Core/Copilot accounts. Missing settings
alone do not prove you are signed out; other unknown, malformed, unsupported or
permission-denied results retain their diagnostics rather than triggering login.
Failed or cancelled login stays blocked without automatic retries. This recovery
is specific to interactive Copilot chat, not direct CLI or CI execution.
Matching emails never grant consent for deployment or testing. Cowork and legacy
Work IQ connector checks still require verified account and tenant identity;
an email match does not unblock those checks.
For a verified provider, validation plans from the captured package/listing, saves the plan,
collects up to 12 scenarios, then independently assesses the full answers.
The ID asserts the target-to-package mapping; it is not proof of deployment or a tool sandbox.
There is no target discovery, automatic sign-in or retry. Omit the ID to avoid Work IQ
target calls; a separately selected Cowork case remains independent.

If `wiqd ext show microsoft.workiq --json` reports `override-unvalidated`,
`available: false` and `resolvedPath: null`, the configured `WORKIQ_PATH` has
not been version-probed; this does not mean Work IQ is missing. Check it with
`wiqd exec workiq -- --version`. For this override, the probe validates the
executable without installation or target calls. On success, continue the
separate identity and target-access checks, not a reinstall. On failure, retain
the actual diagnostic and resolve that prerequisite with scoped approval.
Version success alone does not prove authentication or functional coverage.

Root skills do not change which components can be tested live:

| Your plugin contains (with or without root skills) | Eligible live checks |
|---|---|
| A declarative agent (DA) | Work IQ tests the packaged DA. |
| A root tool connector | Cowork tests the connector. |
| Both a DA and a root tool connector | Work IQ tests the DA and Cowork tests the connector independently. |
| Only root skills | No live checks. Package and Marketplace checks still apply. |

With root skills present, a live result covers only the component tested. It
does not verify that a skill runs or that the whole plugin works as listed.
Static skill-folder checks still apply.

`--functional-timeout` selects a total collection budget of 1–900 seconds (default 180).
`--functional-request-timeout` selects a per-call limit of 1–900 seconds (default 60),
also capped by the remaining total. Both require the ID. AI-off, mock mode and supplied
AI/functional evidence are incompatible with automatic collection. Advanced
`--functional-evidence-file` replays existing package-bound evidence without target calls.
Authentication, transport, timeout and missing evidence never become an implicit pass.

### Cowork connector diagnostics (default in Marketplace mode)

When you run `wiqd plugin validate --mode marketplace` directly on a package
with one eligible root tool connector (and AI enabled, without `--mock`,
replay flags, `--connector-inventory-file`, `--cowork-test-file` or a
standalone legacy `--agent-id`), WIQD defaults to Cowork connector validation.
It checks `wiqd --json exec cowork -- --version`, verifies the Core/Cowork account
and effective tenant, then reads the
acquired-plugin catalog for a single unique, unblocked matching acquisition
(persisted local/server enablement flags are not required because
`cowork send --plugin <id>` enables it for that run only), then runs
metadata-only discovery, plans bounded read-only `public-example` /
`connector-metadata` cases with Copilot AI, captures receipts in one shared
Cowork conversation, and independently assesses the captured results. For a
standalone connector plugin that is already acquired and unblocked under the verified identity, WIQD
reuses that same Cowork conversation (or opens one if discovery could not) to
run planned read-only conversational scenarios for the functional, listing,
advertising and content-safety policies — even when zero connector operations
are eligible under the read-only scope (for example, all tools are write
operations). Direct CLI never installs, uploads, enables or signs in on your
behalf; if Cowork or a unique unblocked acquisition is unavailable, validation
continues with static connector inspection. Supplying
`--cowork-test-file` or `--cowork-evidence-file` still overrides automatic
collection explicitly. An explicit live target also requires a match. If either account
or tenant differs, or cannot be verified (including in credential-backed CI), that
provider's live work stops; static checks and other eligible checks can continue.

In the trusted StoreOps CI audit, an automatic Cowork check can use the
verified Core account from the same package-service inspection. It does not
sign in again for the comparison or infer a match from configured usernames.
If the package inspection fails or its identity expires, the connector stays
blocked. A check outside that package audit cannot reuse its in-process observation.

In **Copilot CLI**, a confirmed mismatch pauses the Cowork check. Switch the mismatched
session back to the intended Microsoft 365 work account and organization, then choose or reply
**Continue** in the same conversation. Copilot rechecks once. It resumes the remaining
approved work only if the identities match and still belong to the original run.
You can choose **Skip live Cowork checks** instead. An unknown identity does not
mean you need to switch accounts. Direct `wiqd` commands and CI report the block
without prompting; replaying saved evidence does not inspect your current accounts.

**Connector checks** summarizes the number of known tools, selected cases
and verified invocations. New live runs use **one Cowork conversation** for
the selected connector, with one turn and independent receipts per operation.
You do not need to merge or open old chats. Replay creates no conversation.
An authorized private transcript export includes earlier turns of that run.
If a remote MCP connector returns success but the stream omits the arguments
or result of a metadata read, validation can check the same turn's transcript
without calling the tool again. Only an exact match verifies the invocation.
A returned guide can then be compared with the answer; tool success alone
does not pass the accuracy check. Receipt-only runs do not download transcripts.
Its evaluation counts passed, failed, needs review,
blocked and not run separately. Coverage is incomplete when the complete live
inventory is unknown, even when every selected case passed. New runs can bind
typed fields from verified public or service-metadata results to later reads on
the same connector, including non-file MCP tools. A reviewed storage listing
can also supply file or folder IDs and paths to metadata operations. A caller
can explicitly authorize a larger operation budget (up to 128); the standard
live choice is still 12. New fixture writes/deletes are blocked on the current
Cowork transport because it cannot confine them to a designated test area.
The **Connector tool matrix** shows four checks for each selected tool:
**Invocation** (did the call actually run?), **Response** (was there a
complete result to judge?), **Citations** (were public sources needed?) and
**Accuracy** (did the answer match the result?). Each column heading also
states what its passing verdict rests on — for example **Verified** means a
paired native receipt matched the tool, package and approved inputs — so you
can tell why a verdict was reached without opening evidence.

Verdicts fall into three kinds. A check that passed, a check that failed, and
a check whose evidence was absent are shown differently: **Not assessed**
means the evidence needed for a judgment was missing or partial, not that the
tool misbehaved. A verified call can return a usable response but still fail
accuracy, and **Not required** uses a muted outline pill, not a citation pass.
A row explains itself only where a check did not pass, beside that check — so a fully passing row
carries no extra text. The readout above the table reports all four checks and
names the selected tools whose outcome is not passed. Where the reviewer
supplied a comparison, a mismatch shows what the tool returned beside what the
answer said. In the sidebar,
**Connector checks** shows how
many operations were selected and attempted, separately from policy checks.
Select an outcome count to jump to the first matching row. Rejected operations
are listed separately from other failures; exclusions do not count as attempts.
Under **Why each tool got its result**, exceptions appear before passes.
Follow **Request and response** beside a tool to compare what the check asked,
what the tool returned, and what the agent answered. These are summaries, not
transcripts. An answer can be available even when the tool result could not
be verified; a missing summary is not a failure. **How we checked these tools**
explains where the tools came from, which checks depended on earlier results,
and what was or wasn't verified. An input dependency describes this test, not
a step you need to perform. Expand **Excluded before execution** to see why
operations were skipped and how many share each reason. Expand a source group
to see its tool names. If discovery requested a provider connection, no tool
calls failed: none were sent. Open the selected plugin in the M365 Copilot app,
complete **Connections → Connect** (or use the connection card in the original
validation chat), then recheck discovery. A confirmed connector rejection
does not stop an independent approved read in new workflow runs. Calls with
missing prerequisites are not sent; uncertain execution or authorization
still stops the run. The matrix distinguishes
operation names with their evidence sources and separate test results. An
operation documented by the provider may not be enabled on this connection.
Untested operations, including writes and deletes, remain **Not run**. If the
live inventory cannot be established, the report says its total is unknown;
it does not report a sample pass rate as full coverage.

The live workflow asks the selected Cowork connector for registered tools
**before planning tests**. For brokered Power Platform connectors, including
OneDrive, it uses the registered `ConnectorSchema` reader if exposed. The
returned schema identifies operation IDs and parameters; triggers, internal
entries and broker helpers are not tested as connector actions. A schema-listed
operation can still fail or be unavailable when invoked. If Cowork provides
no inventory, validation reports the limitation and retains package declarations.
Third-party connectors need no documentation site. Direct CLI callers
can include supplemental documentation with `--connector-inventory-file <json>` on the final Marketplace
run; it is retained as `connector-inventory.json`. The option does not fetch
URLs or invoke tools and cannot be combined with live collection options.

Root OpenAPI/Power Platform, local MCP and plugin-backed connectors also appear
in the tool matrix. OpenAPI `ConnectionVault` resolves its operation inventory
at runtime; without supported runtime evidence, the section remains visible as
**Inventory unavailable / Live connector check not run**. That is neither an
empty tool list nor a failed authentication check. Local MCP descriptions and
plugin function declarations supply declared rows when available. The current
live diagnostic uses Cowork for approved operations on all these tool sources,
not a DA wrapper. A complete runtime inventory or positive receipt-verification
capability is not required before a ready safe case can run. Missing native
proof is reported as unverified, not as though the request was never sent.
An authorized synthetic fixture may be in Microsoft 365; no other file or tenant
access follows from that approval.

In the coding-agent workflow, selected live root connector checks use this
Cowork path by default; the workflow creates the reviewed case file internally.
If the connector is already installed, validation reuses it. If the current
Cowork catalog confirms it is missing, choosing the disclosed **live** option
also authorizes WIQD to upload and personally install the **original ZIP**
in your current Microsoft 365 tenant. The live choice also tells you WIQD will
enable this plugin for future chats in the M365 Copilot app in your profile and account. This
changes only the selected plugin and leaves it enabled after validation.
Before installation, validation checks the current Core and Cowork sessions
without signing in or uploading anything. Only `match` permits the installation
step. `mismatch` means the identities differ; `unknown` means they couldn't be verified. Neither calls
for an automatic account switch. The upload checks the expected identity again.
WIQD verifies the connector appears in the acquired-plugin catalog before testing it. It does not
publish, share, or install on an ambiguous catalog result. A previous receipt
does not prevent one new personal installation if the current check verifies
the connector is missing. Resuming the same live run does not repeat the upload.

If you delete an installation that WIQD initially found and planned to reuse,
WIQD checks again before enabling it or verifying the saved settings. If both
catalog views confirm it is gone and no other possible match is present, WIQD
uses the run's one authorized personal install, then checks the installation
from the new receipt. You don't need to restart validation or reconfirm the
listing. A disabled plugin, a changed auth reference, or a temporarily
unreadable catalog is not treated as a deletion.

After an accepted upload you get a link to the plugin in the **M365 Copilot app**. WIQD checks the
default plugin list immediately. Links, enablement and testing use **the installation ID returned by this upload**.
If the catalog shows an older installation of the same connector, WIQD does not
enable it or switch the link to it. Only the exact title with the matching
connector counts, even if the expanded
list (which includes agents) omits it. If needed, WIQD checks the expanded
list as part of the same lookup.

If you approved enablement, WIQD tells you which plugin it will check. When
that lookup finds your installation disabled, WIQD enables it for future chats
without looking it up a second time first. If it's already enabled, WIQD
continues without changing anything. If neither view lists it and no enable
attempt was recorded, validation pauses immediately. **Check and enable if
needed** tries the same installation once; **Stop validation** ends the run.
Neither option reinstalls the plugin.

**Not visible** means the CLI didn't see the receipt's ID on that lookup,
not that the upload failed. The M365 Copilot app may still show it. If WIQD
is checking visibility only, it checks up to three times, 30 seconds apart.
**Recheck now** always means one read, never a settings change, including when
you resume an older run. A recorded enable attempt permits only read-back.
WIQD won't poll in the background or run final validation while paused.

**If the recheck says it cannot verify your identity**, the upload hasn't
failed. WIQD stopped because it couldn't verify that the active session owns
that installation. In the same terminal and profile, run `wiqd exec cowork auth whoami`.
If it shows **Valid**, don't sign in again just because validation paused.
If it shows **EXPIRED**, run `wiqd exec cowork auth status`; if sign-in is
required, run `wiqd exec cowork auth login` with the original work account.
For a WIQD account or organization mismatch, check `wiqd auth status`.
Resume the original validation after restoring the intended account and tenant.
It rechecks the identity and saved receipt without writing. Don't reinstall
the plugin or reconnect the provider to fix a CLI identity check.

After one enable request, WIQD checks the
settings immediately. If they haven't been confirmed, it waits 30 seconds
between read-only checks, up to three in total. **Enabled in the Cowork CLI
and saved to your account** means both settings were confirmed for this
plugin. It does not mean WIQD saw the switch in your browser or tested a
tool. Discovery proceeds without asking you to open the browser.

If enablement is still unconfirmed, validation pauses and gives you the
**M365 Copilot app** plugin link for this installation. **Recheck now** reads the
settings once; it does not reinstall the plugin or turn the switch on again.
You can recheck later or choose **Stop validation**. You can turn the plugin
off again yourself. Complete provider **Sign in** or **Allow** only if
prompted. If Cowork does not expose a connector-specific sign-in state, validation reports
it as unverified, not signed out. You can skip live connector checks without
reinstalling.
An enabled plugin can still need a provider connection. If WIQD reports
**Connection required**, or invites you to check because it could not verify
the tool list, it gives you two ways to look:

1. **Open the plugin in the M365 Copilot app.** Under **Connections**, if
   the named connector says **Not connected**, choose **Connect** and complete
   any sign-in. You don't need to change the enable switch.
2. **Open the original validation chat** if the plugin page has no **Connect**
   button or the chat still asks. Use the supplied chat link, or
   [open the M365 Copilot app](https://m365.cloud.microsoft/cowork) and find
   the title and time under **Recent**. Above the message box, choose **Review
   plugins → the named connector → Connect**. The prompt may appear after the answer.

Connect once, not in both places. Back in validation, choose **I connected
\<connector name\> — recheck this validation chat** for one metadata-only check
in the original chat. If neither page offers a matching prompt, or you prefer
not to connect, choose **Skip live connector checks**.

A successful search doesn't always return tool names to WIQD. If Cowork's
answer reports finding tools but its search receipt omits the list, WIQD
reports what the search confirmed, labels the answer's count as unverified,
and explains whether transcript recovery supplied evidence. If no names could
be verified, the default is **no connector operations tested**. That does not mean the
connector has no tools or that you need to connect it again.

Connecting the provider does not grant WIQD permission to export a transcript.
For remote MCP connectors, WIQD can also compare up to five tool names in the
M365 Copilot app's structured answer with the selected ZIP. **Reported names
vs. ZIP declarations: Passed** means every name in that sample is declared.
A **Partial match** lists which names matched and which were not declared by
this ZIP. Neither result verifies which tools are registered live or that any
tool ran. The comparison works without a transcript.
If Cowork specifically reports **tenant not allowlisted**, the runtime's
`EVAL_ALLOWED_TENANTS` setting restricts transcript access for this tenant.
An ownership mismatch is a different 403; a generic denial does not prove either.
WIQD can continue package and Marketplace checks without the transcript.
If you select live testing with the smoke-test option disclosed, WIQD can
try up to three ZIP-declared tools that take no inputs and read only service
metadata, such as API guides. WIQD announces each tool and expected result
first. Each runs at most once, within the same overall limit, without another
transcript download. An earlier one-tool approval still covers only one read.
If there is no eligible smoke case, WIQD can use one separately eligible
public or metadata lookup within the disclosed scope, or skip the fallback.
**Call succeeded** with **Exact inputs unverified** means the selected tool returned a
native success receipt but Cowork omitted the actual arguments. The next
independently reviewed smoke test can still run. This does not pass invocation,
response, or accuracy checks and does not establish a live inventory. An
error, connection prompt, or ambiguous receipt stops the remaining cases.

**Tool output available** describes what WIQD received from the connector, not
what Cowork said in chat. If there is no complete result, WIQD can show the
number of distinct reviewable excerpts linked to that successful call.
**Claims supported in the chat answer** shows **Partially supported** only when
an independent reviewer compared a specific statement in the final answer
with one of those excerpts. The report shows a paraphrase of that claim, not
the raw excerpt. This does not verify the entire answer or count as a public citation.

To see Cowork CLI's own message for a validation chat **whose private export
you authorized**, run the following in PowerShell with the discovery handle
returned by WIQD. This may download the whole conversation if access is granted;
the temporary local copy is removed. It does not send a new chat message.

```powershell
$run = Join-Path $HOME '.wiqd\validation\cowork\<discoveryRun>'
$packet = Get-Content -Raw (Join-Path $run 'discovery.json') | ConvertFrom-Json
$chatId = ($packet.stdout | ConvertFrom-Json).conversation_id
$file = Join-Path $run "transcript-check-$([guid]::NewGuid()).jsonl"
try { cowork conversations transcript $chatId --output $file --json }
finally { if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file } }
```

If **Connect** appears after WIQD has sent a tool request, use either setup
route above. WIQD stops the remaining connector
checks. A verified result stays verified; **Request sent; execution unverified**
means WIQD cannot tell whether the operation ran. Later unsent checks are
**not run**. Signing in does not repeat the request or resume this run.

Source/package-only validation and replay do not install anything.
It never creates a DA wrapper for the connector. Mixed packages independently
test their actual packaged DA through Work IQ when eligible. Cowork setup
problems normally do not suppress that DA check (remaining checks wait during
the setup verification pauses above), and a DA blocker does not suppress an
eligible connector check. If the local executable is missing, validation offers
installation with approval or [Cowork CLI setup](https://cowork-cli-landing.azurewebsites.net/#install)
for manual installation on this computer. This is separate from the **M365 Copilot app** link,
which opens the connector's plugin page. If CLI setup is declined, unavailable
or unsuccessful, manifest checks continue and the live connector check is not run.
No new profile or complete inventory is required. Source/package/no-live and
supplied-evidence replay do not enter live preparation.

The workflow checks non-invasive Cowork prerequisites before listing intake,
without sending a target prompt. It distinguishes the ZIP app ID from the
Cowork acquisition ID and investigates technical association itself, rather than
asking you to explain internal fields or select a generic resolution option.
It reviews **every known operation**, then runs each independently eligible read
as a separate turn in the run's Cowork conversation, in dependency order, up to the approved total
(at most 12). With fresh permission, a Power Platform metadata listing can
supply its first verified file ID to one preselected file-metadata read on the
same connection. Both calls count against the budget. No matching ID means no
follow-up; WIQD never opens the file or follows another link. If either native
receipt omits its result, only an authorized local transcript export can recover
it. Older runs and narrower grants remain unchanged. The matrix
explains each skip, such as a write, content access, missing input, exhausted
budget or an earlier failed call. An older capture without a recorded reason
says so; replay never fills the gap by calling the connector.
There is no mandatory test-file form or separate connection-lookup checkbox.
Missing optional case inputs leave that check not run while other eligible work
continues. Questions are limited to unavoidable target or access-scope decisions;
content access and fixture creation are not fallbacks. The initial live choice
explains that one resource's metadata or one non-recursive first page may be read
per eligible resource operation using your current connection. A metadata listing is itself a sample; no test-file
ID is needed if the documented operation requires none. Empty pages are valid.
No further pages, recursion, bulk export, file contents, message bodies, profile
or credential reads, writes or account changes are included. Explicitly narrower
requests and historical frozen reviews are not expanded.
Reused connector components may have a different parent catalog
app ID; a unique matching element/source/auth definition is sufficient for that
component check. Real connector-definition conflicts and ZIP/listing identity
checks remain enforced. The collector supplies known routing context; a bounded
existing-connection metadata lookup can be recorded as routine preparation within
the selected live scope, without technical IDs from you or a new connection/sign-in.
Explicit restrictions and historical frozen reviews remain intact. Required
listing review still precedes Marketplace capture and validation.

For an already installed root tool connector, `--cowork-test-file <review.json>`
opts into explicitly reviewed public, connector-metadata, resource-metadata or synthetic test cases in Marketplace
mode. It does not create a DA wrapper. The review binds the ZIP SHA-256,
connector declaration key, acquired Cowork package ID, exact tools and inputs.
No install, sign-in or tool consent is performed automatically.

Cowork default connectors are disabled and approval requests are denied.
These controls reduce scope but are not a general read-only sandbox. The
explicit review must acknowledge diagnostic-only execution; do not use
data beyond the reviewed metadata/fixture scope or authorize write operations. A timeout does not prove that
remote work stopped, and a failed request is never retried automatically.

For current-host assessment, the request helper returns a protected
`coworkEvidencePath` and SHA-256. Final validation uses
`--cowork-evidence-file <path>` without the live test file or target IDs.
Existing DA evidence remains separate. Cowork evidence replay contacts neither
target. The HTML/JSON matrix distinguishes verified invocation from response
quality, citations and accuracy, which remain unverified without their own
evidence. Observed operations are not a complete live inventory or coverage
denominator. Direct CLI validation without these options is unchanged.

A Power Platform completion can confirm a file/folder metadata listing without
returning its rows in the live trace. With permission to export the isolated
conversation's **whole unredacted transcript**, `--cowork-transcript-file <local.jsonl>`
can supplement `--cowork-evidence-file` during request preparation and final
AI-off replay. Choosing live validation after the workflow describes this private
local export covers it for that run; there is no second prompt. You can specify
receipt-only validation to prevent export. No connector call is repeated. For supported complete metadata
arrays WIQD uses only verified row/file/folder counts, not names or paths.
Without an authorized matching result, response and accuracy stay unverified.
For new resource-metadata checks Cowork reports the result shape rather than
describing file dates or individual entries. WIQD can compare an empty/nonempty
page claim with the independently verified row count. A shape match does not
verify individual files or their attributes.
Public remote MCP lookups use their own reviewed inputs and expected result, not
file/folder counts. The same optional transcript replay can recover a complete,
disclosure-safe public JSON result. Provider omissions and ambiguous or unsafe
output leave response and accuracy unverified even when invocation succeeded.
If the connector returned success but Cowork then ran another tool (for example
to count rows), the matrix reports both events and keeps the run unverified.
This is a scope violation, not evidence that the connector failed.

An operation sample stays **Reviewed** until every listed case has a matching
successful receipt. **Observed** means a successful sample, not the complete
connector tool list. The checked Cowork catalog/discovery interface does not
establish a complete remote inventory, so no all-tool pass rate is reported.

The request helper also returns `coworkAssessmentRequestPath`. The current
coding-agent session can independently judge its complete result/answer
materials and save the bound template separately. Apply that file with
`--cowork-assessment-file <judgments.json>` only alongside
`--cowork-evidence-file` and `--ai-mode off`. Missing materials remain
unverified; source verification requires matching public source IDs checked
for reachability and support. This step neither recollects the target nor
starts a nested judge model.

### Explicit single-request collection

For independent conversational scenarios, `--functional-batch` collects all
questions in one request. Omit it to collect questions individually. Shared
context can affect the answers; dependent scenarios and MCP packages are unsupported.
An invalid or oversized response leaves the batch incomplete, without automatically
retrying or switching to individual requests.

If your target returns the same JSON reply twice, the optional
`--functional-batch-allow-duplicate-json` accepts exactly two identical valid
replies. It requires batch mode; differing replies or extra text still fail.

## Marketplace listings

In a coding-agent session, ask to validate your package for Marketplace. The workflow
reuses a valid `.validate/listing.json`, or collects missing information and asks you
to review the complete listing HTML before validation. Saving a listing does not
publish it or establish a passing result.

For direct CLI use, inspect the writer's required fields, then read or preview a saved listing:

```bash
wiqd plugin add market-listing --help
wiqd plugin get market-listing --agent-folder ./my-agent --json
wiqd plugin preview market-listing --agent-folder ./my-agent --json
```

All three helpers require `--agent-folder` as a workspace, not a source project.
Neither `m365agents.yml` nor `appPackage/manifest.json` is required. The writer can
discover a single ZIP in a ZIP-only folder; reading and previewing an existing listing
do not require a ZIP. They preserve the original ZIP and source assets; the writer
creates managed listing copies. After confirming the HTML, repeat `plugin preview market-listing` with the same listing and `--verify-preview "<returned previewPath>"`. Exit 0 with `data.unchanged: true` means the listing and media still match that review. It does not create another preview or perform Marketplace validation. A mismatch requires a new review, not a manually copied checksum.

## Results and JSON

With `--json`, stdout contains only the shared JSON envelope; diagnostics/progress use stderr.
Progress reports activity, not passing checks. Use `--log-level none` to suppress it, or
`--log-format text` for readable progress alongside JSON output.
Read success `data` or completed non-pass `error.data`. Data contains `validation`, `source`,
`manifest` and `report`; inapplicable provider objects are null.

**`validation.result` is the overall verdict**, not policy-only `report.result`:

- `FAILED`: confirmed blocking findings, even if other selected work is incomplete.
- `ERROR`: no confirmed blocker, but selected provider execution could not complete
  (for example, package validation was unavailable or timed out).
- `PASSED`: no confirmed must-fix findings remain in a completed validation.
  Unverified Marketplace policy checks, suggestions and warnings do not block this result.

A pass does not mean every policy check passed or all evidence was available.
For example, zero must-fixes with 28 unverified policy checks and three suggestions
is **PASSED** when package validation completed successfully. The report still shows
the evidence gaps, counts and next actions; it does not establish publication readiness
or official approval. After repair, the result comes from fresh revalidation, not edit success.

Source returns checked files and diagnostics with codes, severity and locations.
JSON locations are zero-based, like LSP; table locations are one-based. It has no ZIP
identity or HTML link. Package/Marketplace save results and captured
inputs under `~/.wiqd/validation/reports/<run-id>/`. Use returned `validation.reportPaths` and
`validation.inputPaths` to locate them.

### Concise human-readable results

The terminal and coding-agent summary show the first **five failed policies** and,
independently, the first **five incomplete policies**, in the report's existing order.
Passing policies remain in the full counts rather than filling the table. When a
category exceeds five, the summary gives its full count and exact omitted count.
For example, six failed policies show five rows and **1 omitted**.

The table starts with **Issue → Severity → AI repair → Next action**, followed by
**Validation status → Policy/check → Description/location**. Completed failures and
incomplete checks share the table but have distinct statuses; an incomplete check
is not a confirmed defect. Package diagnostics keep their actual codes, severities
and locations and are not hidden by the policy limit.

**Open the HTML report** for every finding, its AI repairability explanation and
next steps. JSON output and both report formats keep all policies/checks. The
preview does not reduce validation or the scope of authorized repairs.

| Exit | Meaning |
| --- | --- |
| 0 | Passed. |
| 1 | Blocking findings, incomplete provider execution, invalid input or report-publication failure. |
| 2 | Missing runtime/native/configuration dependency or invalid source project. |
| 130 | Cancelled; no completed report is published. |

## Direct terminal AI repair

No open Copilot chat or plugin bridge is required. Install and authenticate GitHub Copilot CLI (or use its supported configured provider). `plugin repair` uses `--ai-mode auto` by default; `copilot` explicitly selects the same provider and `off` disables proposals. When the report and inputs match, repair sends only the bounded field context to Copilot without a separate prompt. The command applies supported text fixes automatically and returns the changed fields and output paths; no `--yes` is needed. Add `--review` to see the proposed values and destinations before writing. In review, **Not now** is selected initially; Esc declines. A review still uses AI credits even if you decline. If a necessary value is missing, automatic application stops without writing; use `--review` to supply it. No full report or ZIP is sent to the repair model. Prompts go to stderr, including with `--json`. CI, piped responses, missing authentication and invalid proposals cannot apply changes.

If the provider reports a cleanup failure, the proposal was not applied. The message identifies the cleanup step and preserves any earlier provider failure. WIQD does not retry inference automatically. If the validated files are unchanged, the same baseline can be used again; retrying repair may use additional AI credits.

Use the exact JSON stdout from a completed **new** `plugin validate` in the same local WIQD profile. Do not pass HTML, a standalone `manifest.json`/`report.json`, an old result without a binding or a ZIP from the report store. A completed failing check normally exits 1 and puts its result under `error.data`. A provider error without completed checks is not a baseline.

**PowerShell 5.1 and later:** use `cmd.exe` for the *validation capture* so native stdout is saved as UTF-8 bytes, not PowerShell 5.1 UTF-16. Run from the folder containing the inputs below; use a fresh filename for each baseline. Run repair directly in the interactive terminal. Only recheck after an applied or partial receipt identifies usable outputs.

```powershell
# Source: edit the registered file, then independently check the same project.
cmd.exe /d /c 'wiqd.cmd plugin validate --mode source --path ".\my agent" --env local --json > source-before.json'
wiqd.cmd plugin repair --mode source --validation-report source-before.json --path '.\my agent' --env local --json
wiqd.cmd plugin validate --mode source --path '.\my agent' --env local --json

# Package: export a new ZIP; omit --package-output only to replace the validated original.
cmd.exe /d /c 'wiqd.cmd plugin validate --mode package --package-file app.zip --json > package-before.json'
wiqd.cmd plugin repair --mode package --validation-report package-before.json --package-output fixed.zip --json
wiqd.cmd plugin validate --mode package --package-file fixed.zip --json

# Marketplace: listing-only by default. For ZIP edits also pass --package-output new.zip.
cmd.exe /d /c 'wiqd.cmd plugin validate --mode marketplace --package-file app.zip --listing-file listing.json --ai-mode off --json > market-before.json'
$result = (wiqd.cmd plugin repair --mode marketplace --validation-report market-before.json --listing-file listing.json --json | Out-String) | ConvertFrom-Json
$result
if ($result.data.outputs.package.path -and $result.data.outputs.listing.path) {
  wiqd.cmd plugin validate --mode marketplace --package-file $result.data.outputs.package.path --listing-file $result.data.outputs.listing.path --ai-mode off --json
}
```

Source and in-place ZIP changes need a Windows filesystem supporting conditional publication. Marketplace confirms the whole final listing separately. Standalone repair performs text edits only, not project rebuilds or evidence collection. Marketplace `validate --ai-mode off` affects validation, not a later repair; Package and Marketplace validation still send the ZIP to TDP. The existing `plugin.repair` event counts a direct command even when declined; the receipt is not a verified fix.

## Coding-agent validation and repair

**Windows desktop Copilot preview.** The plugin contributes `wiqd_validate_for_repair` and `wiqd_offer_plugin_repair` to the foreground session. Set `WIQD_REPAIR_CLI_ROOT` to the absolute **trusted host package** (for a built worktree, `<worktree>\packages\wiqd`) before launching Copilot with the freshly built plugin. The extension requires a signed interactive Windows Copilot CLI, extension loading enabled, Node 24.15+ and matching built validation payloads. An optional absolute `WIQD_NODE` selects Node. No global installation is needed.

On Copilot CLI 1.0.117, extension loading is experimental. From the project directory start a **new interactive session** with `copilot --experimental --plugin-dir "<built-plugin-directory>" --agent wiqd:wiqd`. Use `/extensions` to check that `wiqd-repair` is loaded before requesting validation. Seeing the WIQD agent or the new `plugin repair --help` flags alone does not establish that its tools are available. If policy disables plugin extensions or requires a sandboxed launcher, validation remains available but this desktop preview cannot offer repair. Do not disable sandboxing or relax policy to enable it.

Ask to validate the source, ZIP, or Marketplace ZIP and confirmed listing **inside the current project directory**. The first tool runs ordinary validation and retains its exact result. For supported text findings the second shows the findings, destinations and proposed values in the **current Copilot CLI terminal**. Use ↑/↓ and Enter to choose **Fix and revalidate** or **Not now** (the default); Esc cancels. Enter missing values in the terminal before writing. There is no separate Windows window. Repair requires a CLI that supplies trusted interactive `ask_user` responses (verified with 1.0.119); an unsupported host cannot grant repair. An applied edit returns a `plugin.repair` JSON receipt before a separate same-mode `plugin.validate` result. When fresh Marketplace evidence is needed, never reuse the old evidence. Missing desktop integration or unsupported targets are blockers, not permission to fall back to `Edit`.

For a normal interactive check, you do not need to ask “fix it” after the findings. Copilot should offer **Fix and revalidate** or **Not now** in the same turn. Ask for a report only to skip the choice. A passing check or a provider failure with no repairable findings does not prompt.

If you request a new validation while an earlier repair offer is still pending, choose **Start new validation** to discard that round and check the displayed target from scratch, even if it is the same project. **Keep current round** (default) retains the original result. Answering a repair question or correcting a proposal does not start a new round. Starting a validation never approves edits.

If Copilot proposes an invalid field selection or ZIP export path before the approval menu, it can correct the proposal using the same validation result. It does not need to upload the ZIP again. Only supported targets are offered; declining is final for that round.

With a compatible host the sequence is **validate → approve the displayed findings → repair → validate**.
Repair returns actual output paths and a local receipt, not a pass. The last call checks the
returned inputs in the original mode. Package exports when given a fresh `--package-output`;
omitting it requests conditional replacement of the confirmed original (currently Windows
transactional local filesystems only). Source never takes a ZIP destination. Marketplace
listing-only edits preserve the ZIP; ZIP changes always require a fresh destination and
fresh confirmation of the associated listing. Neither validation call uses repair-history flags.

When telemetry is enabled, each actual validation (including Source) records `wiqd-cli/plugin.validate` and `wiqd-cli/validate.run.summary`. `wiqd-cli/plugin.repair` counts a repair command invocation, not a successful fix. Declining before repair leaves only the baseline events; a recheck is recorded only if it runs.

The following describes the existing coding-agent workflow, which remains available for legacy clients.

“Validate my agent” selects source; a supplied ZIP selects package; Marketplace readiness
selects Marketplace, including package checks. Account setup and publication are separate workflows.

For Marketplace readiness, the coding agent first explains the journey, with
scope/ZIP selection as a prerequisite:

1. Collect listing information.
2. Authorize functional testing separately, if live testing is selected and eligible.
3. Wait for validation to complete.
4. Auto-fix issues and re-validate, only when repair is authorized.
5. Review the validation report.

If you have not selected live-testing scope, choose whether to run package and
Marketplace checks only or include eligible live functional/connector testing.
Live testing requires your authorization and any necessary installation,
sign-in, and connector access. Direct CLI commands do not show this interactive prompt.

Review the complete listing HTML before Marketplace validation. The coding agent
uses evidence from the current session without repeating completed target calls.
Validation alone does not authorize repair. “Fix and revalidate” permits
targeted changes and same-mode verification. Source repair reruns source without building
or demanding HTML. Package-content repair creates an explicit new ZIP from source
or bounded ZIP-only replacements; listing/evidence-only repair keeps the ZIP
unchanged without a source project or build. Marketplace refreshes evidence.
Missing input/service access stays blocked, not a fabricated pass.
The coding agent reports the verification outcome and any next action.

Findings show **AI-fixable**, **AI-fixable · Needs your input**, or **External action
required**, with policy-specific reasons. Capability is not consent, readiness or a
guaranteed pass. Incomplete checks remain unverified; old reports without metadata
say **Repairability not recorded**.

After showing actionable findings, the coding agent offers **Fix and revalidate** /
**Not now**. Declining leaves files unchanged.
Report-only requests skip the choice. Explicit repair needs no repeated authorization.

Before editing, the coding agent collects missing information for the selected
repairs together and reuses answers you already supplied. Missing or cancelled
answers leave files unchanged. Once the required inputs are available, it applies
the repairs and revalidates in the original mode.

Source-build repair requires the actual project/environment and source precheck.
ZIP-only authors can instead prepare explicit replacements and create a new ZIP
without a fabricated project/environment; original source is not synchronized:

```bash
wiqd plugin repair package --package-file ./original.zip --changes-file ./changes.json --output ./repaired.zip --json
```

The changes file contains `packageSha256` and
`replacements: [{ "path": "manifest.json", "contentPath": "./edited-manifest.json" }]`.
The helper preserves original/untouched bytes and rejects unsafe archive paths,
stale hashes, changed app identity, no-op changes and existing output files.
It does not validate, publish or prove repair success. Listing/evidence-only repair
keeps unchanged ZIP bytes and requires neither source nor a build. A rebuilt ZIP
needs an applicable user-confirmed working listing binding, preserving approved
fields/assets; retained listing/evidence are never rewritten or silently dropped.

**Passed after repair** appears below passed policies as a subset, not another count.
It identifies previous failures that passed fresh, comparable checks. Partial
repairs, removed checks and inconclusive results are not counted as fixed.
The coding-agent workflow runs at most two authorized repair rounds. An applied
but unverified repair is not a pass or official approval.

### Test the components that are in the ZIP

The validation workflow tests a root connector only in Cowork. It never asks
you to pick authentication for a test host, convert the connector into an
agent or reuse a wrapper from a previous run. A DA that the ZIP actually
declares still uses Work IQ: reuse its verified target, or separately approve
preflighting and personally provisioning the unchanged DA package. In a mixed
ZIP, either component can run even if the other is blocked. Stored reports and
previous installations are not changed.

### Clean up a temporary validation agent

Live validation can create a separate DA test host. Once testing and any chosen
repairs finish, the coding agent offers **Keep temporary test DA** first, then
**Delete temporary test DA** in Copilot's native confirmation UI. **Keep is the
default; nothing is deleted without explicit approval.** This also applies after
final validation failure or conversational cancellation; cancelling validation
does not itself approve deletion.

The prompt identifies the test DA, provisioning Title ID and tenant/account.
Deletion uses `wiqd plugin uninstall` to tear down that isolated test app's cloud
resources, not just remove its personal Copilot installation. Your explicit
approval allows that one command to run without a second terminal prompt.
Source, env files, original/generated packages, preparation records, evidence
and validation reports are kept.

Only deployments proven to have been created as isolated validation test hosts
qualify for deletion. Cowork checks do not create a DA cleanup target.
Legacy records need enough saved creation/provision and current identity evidence
to establish ownership; a new field being absent does not by itself disqualify them.
Externally managed, caller-supplied, shared and production agents are not deleted.
A DA ZIP can reuse an existing app identity, so a
successful personal installation alone does not qualify. Uncertain provisioning,
missing ownership evidence or changed account/tenant blocks cleanup.

Choosing Keep, dismissing the prompt, unavailable confirmation or a report-only/
no-questions request leaves the DA installed. Ongoing retries retain the host.
A hard CLI exit cannot show a confirmation or guarantee cleanup; saved preparation
records support later recovery.
Each new validation run asks again for an eligible reused host; a prior Keep
answer is not a permanent opt-out, and a previous deletion approval is never replayed.
Cleanup is reported separately from validation:
deleted, kept, blocked, failed or unknown. Failed/uncertain teardown is not
retried automatically and never changes the validation verdict or saved reports.
Separately registered OAuth/DCR resources outside uninstall's supported footprint
are disclosed as remaining or unsupported; shared vault registrations are not deleted.
Direct `plugin validate` commands never perform this workflow-owned teardown.

## Upgrade from older validation commands

Use `wiqd plugin validate` instead of retired `wiqd agent validate` commands.
Use the listing/repair commands shown above instead of their former validation
subcommands. Old commands and modes return migration guidance rather than running checks:

- Old offline `static` use → explicitly choose `--mode source`.
- Old package `deep` or `manifest` use → explicitly choose `--mode package` and the final ZIP.
- Old comma-combined selections have no direct equivalent. Choose one current mode per
  invocation; Marketplace already includes package checks.

Upgrade the CLI and host plugin to compatible releases, update the plugin through its native
marketplace, and start a **fresh host session**. A CLI update/extension registration alone does
not refresh host guidance. Use the canonical plugin validation command and
the listing/repair helpers.
