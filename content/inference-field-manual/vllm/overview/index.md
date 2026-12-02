---
title: Overview
description: What is vLLM to RHAIE, and how versioning works.
weight: 10
icon: fa-solid fa-circle-info
---
## What vLLM is (briefly)

A fast, open-source library for LLM inference and serving. It's major unique selling point is fast, owing to it's efficient memory management with [PagedAttention](https://vllm.ai/blog/2023-06-20-vllm).

## What it is to Red Hat AI Enterprise?

vLLM is Red Hat's choice for LLM serving on Red Hat OpenShift AI. This is the basis for inference, and so will permiate most of this Field Manual. 

## What vLLM versions are available to me?

This very much depends on your version of RHOAI/RHAII - Red Hat builds vLLM images to be bundled with RHOAI/RHAII, and so they can be quite far behind the most up to date [upstream vLLM releases](https://github.com/vllm-project/vllm/releases).

You can get an up-to-date information of what vLLM versions you have available to you by looking at the [RHAII's Supported Product and Hardware Configurations.](https://access.redhat.com/kb/rhaii-supported-configs#red-hat-ai-inference-supported-product-and-hardware-configurations). 

> [!NOTE]
> The vLLM version _can_ change depending on the hardware you are serving the model on. 

## vLLM + Model support

For new models to run on vLLM, logic need to be purposely added to the vLLM release. Therefore, each minor release usually comes with additional model support that can be seen in their release notes.

For example, [v0.34.0](https://github.com/vllm-project/vllm/releases/tag/v0.34.0) adds support for Mistral Large 4, MiniMax-M3.1-Flash etc.

This means you the vLLM version (and therefore the RHOAI/RHAII version) you currently have is also a limiting factor when determining what model you are able to run.

> [!NOTE]
> Upstream vLLM releases a new minor version every 2 weeks, with patch releases happening only when major bug fixes or _rapid_ model support is required.

