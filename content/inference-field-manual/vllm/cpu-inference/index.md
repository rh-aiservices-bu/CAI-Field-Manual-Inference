---
title: CPU Inference
description: Running vLLM inference on CPU.
weight: 70
icon: fa-solid fa-microchip
---

CPU Inference is as it sounds, it's running a model with a CPU rather than a GPU, on vLLM.

vLLM docs have a [fantastic FAQ section](https://docs.vllm.ai/en/stable/getting_started/installation/cpu/#faq) exploring this further.

## VLLM_CPU_KVCACHE_SPACE

This environment variable will set the KV cache size in GB. Default value is 4GB, which often ends up being too small for most models you want to serve, and will cause an OOM error.

Set this to 2-3GB below the pod's memory request, to account for overhead.

Examples on how to set this particular variable in `LLMInferenceService` and `InferenceService` objects are in the [Parameters section](../parameters/index.md#setting-runtime-environment-variables).

## Example Manifest

Below is an example manifest that, when applied, will deploy [Qwen3-0.6B](https://huggingface.co/Qwen/Qwen3-0.6B), without llm-d or MaaS enabled.

```yaml
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: qwen
  labels:
    opendatahub.io/dashboard: 'true'
spec:
  model:
    name: qwen
    uri: 'hf://qwen/qwen3-0.6b'
  replicas: 1
  router:
    gateway: {}
    route: {}
    scheduler: {}
  template:
    containers:
      - image: 'registry.redhat.io/rhaii/vllm-cpu-rhel9:3.5'
        name: main
        env:
          - name: VLLM_CPU_KVCACHE_SPACE
            value: '6'
        resources:
          limits:
            cpu: '4'
            memory: 12Gi
          requests:
            cpu: '4'
            memory: 12Gi
```

Note the following:

- `spec.template.containers[0].image` has to be specifically defined. When not defined, the default vLLM image being used is an NVIDIA/CUDA-enabled one. 
