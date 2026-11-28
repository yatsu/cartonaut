---
name: setup-proposes-delegation
description: setup proposes the delegation text when the project has none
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
