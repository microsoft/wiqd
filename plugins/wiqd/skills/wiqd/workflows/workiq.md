---
name: workiq
description: >
  Monitor agent behavior, ask agents directly, list deployed agents, and retrieve remote cards
  via the Work IQ platform.
trigger-summary: 'monitor M365 agent, observe M365 agent, M365 agent usage and analytics, M365 agent feedback, ask M365 agent, list M365 agents, ask Work IQ, organization context, people information'
triggers: >
  monitor my agent, observe my agent, how is my agent doing, how's my agent doing,
  how is my agent performing, is anyone using my agent, how many people use my agent,
  show my agent usage, agent usage stats, agent analytics, agent insights,
  what are users saying about my agent, user feedback on my agent, user ratings for my agent,
  check agent health,
  invoke my agent, talk to my agent, send a message, ask my agent,
  list my agents, show deployed agents, find agent by name, show deployed agent card,
  ask work iq, compare my Work IQ account with WIQD Core, check my Work IQ account,
  organization context, people information, who is,
  find a person, team information, contact information, group mailbox, org data
routing-label: 'WorkIQ tasks'
routing-intent: 'Monitoring, asking, listing deployed agents, and remote card lookup'
routing-order: 4
contract-version: 1
routing-requires: [agent monitor, plugin ask, agent list, agent show]
wiqd-lifecycle-theme: Preview
wiqd-lifecycle-order: 3
journey: |
  [Publish]
  order: 5
  box-item: monitor
  workflow-desc: for monitor
  plan-step: 90 | monitor
---

# Work IQ

Monitor, ask, list, and inspect deployed declarative agents via the Work IQ platform.

In a sandboxed session, tell the user that Work IQ needs read access to
`~/.work-iq-cli` to load its settings and write access when it saves changes.
If access is blocked, ask only for the path and operation that the step needs.

> **Convention:** When calling wiqd commands from a skill context, always use `--json` for commands that produce output the model needs to parse. This gives the orchestrator structured, machine-readable output instead of lossy table text.

## File and network access

Apply the shared `references/preflight.md` guidance before the first CLI call.
Work IQ additionally reads its own `~/.work-iq-cli` settings, including
`.workiq.json`; these are separate from WIQD's `~/.wiqd` configuration and Core's
Microsoft 365 publisher identity. Read access is needed for existing settings.
When experimental mode is disabled, WIQD's existing preparation for monitor,
list and ask also needs write access to these settings to enable it before
the request. When already enabled, this preparation does not require settings
write access. Keep that preparation in WIQD; do not invoke Work IQ directly
or manually edit its settings to recover from a denial.
Authentication and token refresh may require additional cache/credential-store
access; explain that access for the selected operation without inspecting or
copying token contents.

Live monitor, ask, list and card requests need network access to the selected
Work IQ service and, when needed, its sign-in/token-refresh services. Derive
the actual service host from the effective Work IQ endpoint configuration or
request diagnostics, not a universal host allowlist. A configured custom
endpoint may differ from a default, and npm registry access is not Work IQ
service access. Do not change endpoints or sign-in settings to bypass a denial.

On denial, stop the request and report the blocked settings read/preparation,
authentication step or service request, its known path/host and access mode.
If the host or cause is not exposed, state that limitation rather than assuming
sandboxing. Preserve the independent Work IQ EULA and authentication gates.
Local files, a successful CLI version check or a successful install do not
substitute for a live result.

## Routing

Monitoring and health here mean deployed M365 Copilot agents, not infrastructure
processes, Kubernetes pods, or generic software agents. "Monitor" or "observe"
alone is not evidence of Work IQ intent. Route unrelated infrastructure work to
its own tools without WIQD discovery or commands; retain Work IQ for explicit
Work IQ and M365 agent requests.

| User intent                                                                                                                                | Action                                                                                     |
| ------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------ |
| How is my agent doing, usage, adoption, analytics, insights, performance, health, trends, user feedback, ratings, satisfaction, complaints | Read `references/workiq/monitor.md`                                                        |
| Invoke, talk to, send message, ask agent                                                                                                   | Read `references/workiq/ask.md`                                                            |
| Ask Work IQ, organization context, people information, team/contact data                                                                   | Read `references/workiq/ask.md`                                                            |
| Compare the account Work IQ reports with the signed-in WIQD Core account                                                                   | Follow [Compare the reported accounts](../references/workiq/ask.md#compare-the-reported-accounts) |
| List agents, find agent, show deployed                                                                                                     | Read `references/workiq/list.md`                                                           |
| Show the full deployed-agent card by ID or name                                                                                            | Read `references/workiq/show.md`                                                           |

### Disambiguation

"My agent" questions are monitor requests when they are about **real-world use**: how many people use it, how it performs, what users think. Every phrasing, with or without the words "monitor" or "insights", goes to monitor. Do not ask the user to rephrase and do not ask which command to run.

| The user wants to know...                                                                | Route to                              |
| ---------------------------------------------------------------------------------------- | ------------------------------------- |
| Usage, adoption, performance, trends, what users say or rate (production data)           | `monitor`                             |
| Whether the agent answers correctly against test cases ("is it correct", "run my tests") | the eval workflow                     |
| What the agent says to a prompt right now ("test it", "does it know about X")            | `plugin ask --component agent`        |
| Feedback the user filed about **wiqd** itself ("report a bug", "list my feedback")       | the feedback workflow                 |
| What the deployed agent card reports (capabilities, version)                             | remote `wiqd agent show --id\|--name` |
| What a local plugin project contains                                                     | `wiqd plugin show`                    |

## References

- **[Agent Monitor](../references/workiq/monitor.md)** — Observe agent behavior and gather insights
- **[Agent Ask](../references/workiq/ask.md)** — Send messages to agents from the terminal
- **[Agent List](../references/workiq/list.md)** — List deployed agents from the Work IQ platform
- **[Agent Show](../references/workiq/show.md)** — Retrieve the real deployed-agent card by ID or name
