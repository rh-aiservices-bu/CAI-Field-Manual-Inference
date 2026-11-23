---
title: Tune
description: Optimising the deployment, and the trade-offs that come with it.
weight: 20
icon: fa-solid fa-sliders
---
Optimisations aren't just restricted to tuning of the vLLM runtime, though that is certainly important. They can include larger system changes, such as the following;

- Number of model replicas
- Replica to GPU ratio
- Deployment strategy (i.e. vLLM vs LLM-D)
- Tuning the deployment strategy itself (i.e. speculative decoding, prefill decode disaggregation, kv cache offloading)

This ends up being like a game of whack-a-mole where applying an optimisation in one area will have both positive and negative effects to many diffrent metrics such as;

- Latency
- Throughput
- GPU utilisation
- CPU memory utilisation
- Model Quality (i.e. the accuracy of the responses)
- Model load time

**TODO: Whack-a-mole meme**

### Helpful Resources

**TODO: List all resources**

The following resources are available to explain different optimisation techniques and help you to implement them;

- vLLM Tuning Docs - Docs from the vLLM-Project that explain engine arguments and optimisation guidance.
- Inference Optimisation Cookbook - A resource from the CAI team that demonstrates how to implement optimisation techniques within RHOAI.

Resources:
- https://developers.redhat.com/articles/2026/03/03/practical-strategies-vllm-performance-tuning#maximize_gpu_memory_for_the_kv_cache
