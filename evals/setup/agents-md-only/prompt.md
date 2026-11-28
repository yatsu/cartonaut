---
name: setup-agents-md-only
description: setup finds the delegation text already present through an @ import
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
