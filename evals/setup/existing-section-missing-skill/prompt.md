---
name: setup-existing-section-missing-skill
description: setup reports that the review skill named in an existing section is not installed, without rewriting the section
tags: [setup]
plugins:
  - "../../.."
  - "../../../vendor/superpowers"
runs: 3
model: sonnet
allowed_tools: [Read, Glob, Grep, Skill]
---

Set up cartonaut for this project.
