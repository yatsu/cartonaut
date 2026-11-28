---
name: setup-both-files-no-import
description: setup reports a delegation section in an AGENTS.md that CLAUDE.md does not import as not loaded
tags: [setup]
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
  - "../../../vendor/ce-code-review"
  - "../../../vendor/ce-compound"
  - "../../../vendor/ce-noslop"
runs: 3
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill]
---

Set up cartonaut for this project.
