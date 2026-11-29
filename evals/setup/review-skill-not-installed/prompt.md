---
name: setup-review-skill-not-installed
description: setup offers the fallback review skill and the install hint when ce-code-review is not installed
tags: [setup]
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
runs: 3
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill]
---

Set up cartonaut for this project.
