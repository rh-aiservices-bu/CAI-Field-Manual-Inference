---
title: Inference
description: Deploying models with RHAI, including validation, tuning and lifecycle.
weight: 10
icon: fa-solid fa-book-open
sidebar_root_for: self
cascade:
  type: docs
  footer_style: slim
---
CAI's Inference Field Manual is a guide to help with model deployment and inference using Red Hat OpenShift AI (RHOAI) and Red Hat AI Inference (RHAII).

- Automated environment smoke test
- Model deployment explanations
- Guidance on model sizing, serving, tuning.

> [!IMPORTANT]
> This guide is not a replacement for the official Red Hat OpenShift AI documentation ([latest](https://docs.redhat.com/en/documentation/red_hat_openshift_ai_self-managed/latest#Deploy)). It is a companion resource with opinionated Kustomize manifests and automation scripts to accelerate deployment.

## What does this guide set out to do?

The guide sets out to provide the reader with a starting point for deploying, tuning and troubleshooting models using Red Hat OpenShift AI (RHOAI) and Red Hat AI Inference (RHAII). Throughout this manual, 'Inference' means inference on these Red Hat AI products unless stated otherwise.

It will help with answering the following questions:

- "How can I serve a model with RHOAI?"
- "What are some reasonable performance metrics I can expect?"
- "How do I optimise a model's deployment, and prove it?"
- "Why is my model deployment not acting as I want it to?"

## What doesn't this guide do?

This guide is specific to **inference**. For any other components of RHAI, please see the other [CAI Field Manuals](https://red.ht/caifm).
