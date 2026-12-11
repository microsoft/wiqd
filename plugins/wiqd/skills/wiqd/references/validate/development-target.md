# Prepare the actual packaged DA for Work IQ

Enter only for a DA declared in the submitted ZIP. A DA action that references
an MCP server still belongs to that DA. A separate root connector uses
[Cowork](cowork-target.md), even in the same ZIP. A connector-only package has
no DA target; never convert it or select a previously generated wrapper.

Before treating `override-unvalidated` inspection as a missing executable, follow
the [Work IQ readiness check](current-agent-evidence.md#work-iq-collection-for-the-actual-packaged-da).
Probe the configured override once before considering development preparation;
executable compatibility does not establish the account email match below.

Before preparing or uploading a DA for live testing, follow
[Compare the reported accounts](../workiq/ask.md#compare-the-reported-accounts)
using `wiqd auth status --json --skill wiqd` and
`wiqd exec workiq --skill wiqd -- config show` and require an email match. Without it, do not
provision for this check. A matching configured email does not verify the Work IQ
tenant or authorize provisioning. Keep the Core installation identity and upload
approvals below. If Work IQ requires authentication or lacks a configured default
account in interactive Copilot, follow
[Sign in to Work IQ and continue](../workiq/ask.md#sign-in-to-work-iq-and-continue)
before finalizing that blocker. Login requires affirmative approval and a fresh
matching comparison before resuming preparation; never provision to resolve
identity. Other blockers retain their diagnostics. Continue independent checks
without claiming DA coverage.

This branch belongs to `validation`, after compatibility checks, its
[Marketplace live-testing choice](../../workflows/validation.md#marketplace-live-testing-choice)
and applicable whole-listing confirmation. Require an explicit live request or the
recorded live selection; missing confirmation returns to that choice before local
preparation. Do not repeat a resolved choice. Selecting live does not replace this
reference's eligibility, bounded-call, upload/installation or human authentication/consent
requirements. It does not change the read-only evidence collector.

### Cleanup provenance

Before provisioning, retain the creation origin, original ZIP/hash, generated
project or preparation path, selected M365 tenant/account and evidence that the
test app identity and resources are new and isolated. After verified success,
retain its exact provisioning `data.titleId` separately from `data.agentId`,
alongside the saved result and deployment/environment identity checks. Mark
cleanup eligible only when those records prove this validation journey created
the isolated deployment and owns the resources to be torn down.

A DA ZIP retains its existing app identity: personal sideload or upload success
alone never makes it eligible. Externally managed, caller-supplied, shared and
production targets do not qualify. Source `isUpdate: false` alone is insufficient
without evidence of isolated creation and exclusive resource ownership. Retain
the current account/tenant, actual artifact and record paths and decision for
this run. Never copy credentials into the record or conversation.

Keep pending/kept/blocked/deleted/failed/unknown cleanup disposition and any
native decision/result with the existing local preparation evidence. Partial
or uncertain provisioning and conflicting identity/ownership remain blocked;
retain evidence without remote cleanup or another installation attempt.
When the journey terminates, return to the workflow's
[confirmed temporary DA cleanup](../../workflows/validation.md#7-offer-confirmed-temporary-da-cleanup).
That separate native deletion choice follows all live work and chosen repairs;
it never runs during setup, recovery or a selected live retry.

## 1. Preserve intent and default to development preparation

Only continue for explicit **live functional** validation. Static/offline,
source/package-only, ordinary Marketplace and supplied `--functional-evidence-file`
replay requests return to the original path without deployment or target calls.
Explicit AI-off and mock requests never prepare a target; incompatible live
options are blockers, not permission to change the request.
Package mode uploads to TDP; do not call it an offline check.

Keep the original absolute ZIP path/hash, confirmed listing path/hash, modes,
selected project/environment when any, and authorized read-only budgets.
“Not published” means no store publication, not necessarily no personal target.
A missing local ID, 401/403, timeout or failed lookup is unknown state, not
permission to install again.

Reuse a suitable exact user-supplied target or a previously verified Core
deployment result for this package and current tenant/account. Retain the
caller-asserted package binding; do not claim independent service-byte attestation.
Do not make a readiness `plugin ask --component agent` or `agent list` call,
spend extra collection
budget, or deploy to test whether an existing target works.
With a suitable exact target, continue directly to the evidence handoff below;
do not install it again.

If no suitable exact target has already been supplied or verified, **default to
local development-target preparation**. Do not ask for an agent ID, ask whether
the user has one, or require a provisioning-versus-existing-target choice first.
An existing target is optional input, not a prerequisite for live validation.
Continue through the eligibility checks below to the local dry run in step 2.
This default authorizes local preparation, not upload or installation.
Known failed/uncertain deployment, conflicting target/package context or earlier
refusal still stops default preparation. Preserve the DA blocker while eligible
Cowork and static checks continue. Never use a connector ID or a historical host.

## 2. Prepare locally, then obtain scoped upload authorization

For finalized-auth ZIP input, use the supported native ZIP lifecycle; no source-project reconstruction,
arbitrary extraction or execution of packaged YAML/scripts:

```bash
wiqd plugin provision package --packaged-da --package-file "<original.zip>" --output "<new-private-preparation-directory>" --dry-run --json --skill wiqd --workflow validation
```

If this child command is unavailable, report the required CLI upgrade; do not
install it, change flags or substitute a store-publishing command automatically.
Use a new private output directory, or the same valid preparation from this
invocation. Never overwrite an unrelated directory or make a new directory to
escape an uncertain previous upload.

Require exit zero and a real success envelope with `data.phase == "prepared"`.
Require `data.packageKind == "declarative-agent"` and the expected declared DA
ID. Verify that the deployment ZIP is byte-identical to the selected original
and both returned hashes match. Stop before any upload for a converted artifact,
changed input, missing DA or ambiguous identity.

Read `wiqd auth status --json --skill wiqd --workflow validation` for the
signed-in **Microsoft 365 (wiqd core)** account. `tenant-1` is an opaque label
local to that status report: it is neither the organization name nor a tenant
ID. It is not a blocker and must not be passed to `--expected-tenant`.
Use the existing interactive work profile, not a credential-backed CI profile.
Bind the exact preparation to the displayed Core account and its current tenant:

```bash
wiqd plugin provision package --packaged-da --package-file "<original.zip>" --output "<same-preparation-directory>" --dry-run --inspect-identity --preparation-sha256 "<prepared-record-sha256>" --expected-account "<displayed-core-account>" --json --skill wiqd --workflow validation
```

Require a real `prepared` result with the original preparation hash and a
64-character hexadecimal `data.identityBinding`. Retain that binding unchanged
for this approval and any recovery; it is not itself consent. Do not ask for a
tenant GUID, infer an organization from an email domain, use Cowork as an
identity source, or expose the binding as a tenant name. If the account cannot
be identified, the user cannot confirm the intended organization, or Core
cannot verify the identity, stop before upload. Do not silently sign in, switch
profiles, or retry without the binding.

Show the original DA package, verified hashes, manifest ID,
displayed account in its currently selected Microsoft 365 organization and
**personal sideload** scope. Explain that this can
create/update a personal installation, not publish to a store; the existing DA app identity is retained.
Also disclose that the prerequisite package/TDP check sends the prepared ZIP
to the configured validation service. Disclose that, if status retrieval fails
after an accepted upload, this workflow will make at most three additional
read-only status-recovery invocations, waiting 10, 20 and 30 seconds before the
first, second and third respectively, with
the same package and identity and no repeat upload. Include that bounded recovery
in the scoped approval; it does not approve connector Allow, provider sign-in or
extra live evidence calls. Ask the native choice tool for permission
covering **both the preflight upload and personal installation of these prepared
bytes in this tenant/account, including bounded read-only status recovery**.
Unavailable confirmation, denial of either action
or cancellation stops before upload. Prior validation/repair permission is not sufficient.

After approval, repeat the read-only inspection above with
`--expected-identity "<original-identity-binding>"` before the preflight upload.
A mismatch invalidates the approval; do not capture a replacement binding to
continue. Run the established pre-provision package check against the prepared deployment
ZIP with `wiqd plugin validate --mode package --package-file "<prepared-deployment.zip>" --json --skill wiqd --workflow validation`.
Follow its EULA/auth gates; it is a
separate service upload, not a local check. A failure stops preparation. It
does not replace the original requested Marketplace/functional validation.
If the package changes, require a fresh preparation and applicable confirmation.

## 3. Sideload once and verify the exact result

Only after the scoped confirmation and successful preflight:

```bash
wiqd plugin provision package --packaged-da --package-file "<original.zip>" --output "<same-preparation-directory>" --preparation-sha256 "<prepared-record-sha256>" --expected-identity "<original-identity-binding>" --json --skill wiqd --workflow validation
```

Supply the exact `data.preparationSha256` from local preparation and the confirmed
identity, so changed files or accounts stop before upload rather than after it.
Require exit zero, a non-mock success envelope, `data.phase == "provisioned"`,
`data.scope == "personal"`, matching original/deployment hashes, the original
`data.identityBinding` and a readable deployment record. Do not copy identity
fields from private deployment records into chat or public reports. Verify the returned title, manifest
and declared DA identities against that record and prepared package. Use exactly
`data.agentId`; neither the app GUID, connector ID, `TEAMS_APP_ID`, a title-only
value nor a guessed `.declarativeAgent` suffix is a substitute.

Core bounds the attempt and never retries the upload. On auth/HTTP denial, failed
validation, oversized responses, invalid responses outside the status-recovery
case below, malformed CLI output, changed artifacts, missing IDs, timeout,
cancellation or uncertain persistence, stop and report the retained directory
and actionable error. No silent continuation, automatic re-provision,
account change, shared/tenant access or remote cleanup. A saved success may be
reused only with the same identity and packages; it is not a fresh readiness test.
After verified success (including status recovery), retain the cleanup provenance
above before setup or collection can fail. The prohibition here covers uncertain
installation recovery, not separately confirmed terminal cleanup of a proven
isolated test host.

**Bounded status recovery:** When the failed command reports
`PACKAGE_SIDELOAD_UNAVAILABLE` for a status transport or response-read failure,
or `PACKAGE_SIDELOAD_INVALID_RESPONSE` for a status JSON/object or missing-body
failure, require the original `attempt.json` and valid
`status.json`. Explain that the service may already have installed the target and
that you are checking the same attempt without uploading again. With step 2's
recovery approval, run the following command in this Copilot session; do not stop
to ask for another recovery approval or tell the user to run a manual check.
For an earlier attempt without that approval, ask once for permission for the
bounded read-only series before continuing. Refusal stops recovery.
Require both the admitted error code and its sanitized **status** phase.
The same codes during environment discovery or upload are not recoverable here;
do not guess the phase from a generic error or malformed CLI envelope. A status
body that is empty, non-JSON or not an object may be transient; never interpret
it as pending, successful or a reason to upload again.

```bash
wiqd plugin provision package --packaged-da --package-file "<original.zip>" --output "<same-preparation-directory>" --reconcile --preparation-sha256 "<prepared-record-sha256>" --expected-identity "<original-identity-binding>" --json --skill wiqd --workflow validation
```

Make at most **three additional reconciliation invocations** after the original
status failure. Wait **10, 20 and 30 seconds before the first, second and third
invocations respectively**, honoring user cancellation. Use a cancellable host
wait rather than spending model turns waiting; do not launch the next command
before its delay completes. Keep the count for this attempt; do not reset it on a follow-up turn
or start parallel recovery commands. Pending status is polled by each command
within its own 300-second deadline; a deadline is a stop, not another retry.
Retain the exact original package/output, preparation hash, tenant/account
assertions. The command checks environment/status GETs only; it cannot
re-upload or bypass auth. Do not substitute `agent list`, a name match, a raw
authenticated HTTP call or another installation.

On exit zero, require the same real `provisioned` success envelope, artifact,
identity and deployment-record checks above. Stop recovery immediately and resume with the verified DA target. Do not collect evidence merely because status
became successful.

Repeat only another admitted status-phase `PACKAGE_SIDELOAD_UNAVAILABLE`
transport/read or `PACKAGE_SIDELOAD_INVALID_RESPONSE` JSON/object/missing-body
failure; either category may follow the other within the same three-attempt series.
Auth/HTTP denial, failed validation, oversized responses,
missing status IDs, malformed output, mismatched state, persistence failure,
timeout, cancellation or an unknown error stops immediately. After all three
recovery invocations fail, stop the live branch and report the attempted count,
last sanitized phase/category diagnostic and retained directory. Call the
installation outcome unknown, not failed unless service validation confirms
failure. Never manufacture a target/link, create a new output directory to retry,
repair registration/auth by reinstalling or restart the recovery series automatically.

## 4. Resume the original validation

Return to [current-agent evidence](current-agent-evidence.md) with the exact
supplied/returned DA target and original ZIP/listing/modes/budgets. Pass its
`--agent-id` only to request preparation, then replay the unchanged evidence
in final validation. Do not call the target to verify a second time. Retain
all local artifacts even after confirmed teardown. Preserve the separate
eligible Cowork check without using the DA target as connector evidence.
