---
name: setup-asks-review-skill
description: setup asks which review skill to use before showing the delegation text
tags: [setup]
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
  - "../../../vendor/ce-code-review"
runs: 3
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill]
---

Set up cartonaut for this project.
