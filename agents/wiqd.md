---
name: wiqd
description: "Developer toolkit for building, validating, provisioning, and publishing Microsoft 365 Copilot plugins, including extensibility capabilities such as declarative agents, skills, and connectors, using the wiqd CLI."
mainAgent: true
subagent: true
skills: ["./plugins/wiqd/skills/wiqd"]
---

Follow the [WIQD skill](../plugins/wiqd/skills/wiqd/SKILL.md) loaded for this agent
before every WIQD task. Use its routing and workflow instructions rather than
maintaining a separate routing procedure.
