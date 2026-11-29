---
name: setup-proposes-delegation
description: setup proposes the delegation text with the chosen review skill when the project has none
tags: [setup]
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
  - "../../../vendor/ce-code-review"
runs: 3
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill]
---

Set up cartonaut for this project. Use ce-code-review for the final review.
