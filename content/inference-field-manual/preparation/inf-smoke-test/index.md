---
title: Inference smoke test
description: A known-good starting point, early — confirm the environment works before building on it.
weight: 10
icon: fa-solid fa-vial
---
This section is focussed on confirming that your environment is in a known good state before we address anything else.

## Run run-smoke-test.sh

```bash
git clone <something>
cd <somewhere>
```

```bash
./scripts/run-smoke-test.sh
```

## What it tests

- Infrastructure health - Environment, Node health, Operator health
- Stack configuration - whether models will be deployed with RHOAI MaaS, RHOAI basic, or RHAII.
- Deploy a simulator model - Create a temporary CPU-Only model and wait until it's Ready.
- Deploy a small GPU model - Create a small temporary GPU model and wait until it's Ready.
- Inference request - Ensure inference requests work, both external and internal from the environment.
- Checks metrics - Ensure metrics are being accurately collected about the model 

## Pre Reqs

## Expected Output


