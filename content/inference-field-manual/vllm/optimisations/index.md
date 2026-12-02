---
title: Further Optimisation
description: Further vLLM optimisations.
weight: 80
icon: fa-solid fa-bolt
---

This section is dedicated to listing helpful resources that demonstrate and explain further vLLM optimisation techniques, beyond runtime parameter tuning.

## Inference Optimisation Cookbook

The [Inference Optimisation Cookbook](https://github.com/rh-aiservices-bu/inference-optimization-cookbook) is a resource written by Red Hat's Customer Adoption & Innovation ([CAI](https://red.ht/cai-team)) team, containing information on larger optimisations and how to deploy them on Red Hat OpenShift AI.

Such techniques include:
- [MTP Speculative Decoding](https://github.com/rh-aiservices-bu/inference-optimization-cookbook/tree/main/optimizations/vllm-speculative-decoding-mtp)
- [KV Cache Offloading](https://github.com/rh-aiservices-bu/inference-optimization-cookbook/tree/main/optimizations/vllm-kv-cache-offload-cpu)
- [InstantTensor weight loading](https://github.com/rh-aiservices-bu/inference-optimization-cookbook/tree/main/optimizations/vllm-instanttensor-loader)
- [PyTorch Compilation Caching](https://github.com/rh-aiservices-bu/inference-optimization-cookbook/tree/main/optimizations/vllm-pytorch-compile-cache)