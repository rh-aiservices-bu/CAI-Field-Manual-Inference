---
title: Parameters
description: Parameters to help models boot.
weight: 20
icon: fa-solid fa-sliders
---

This section is going over a selection of vLLM runtime parameters that are added that affect how the model functions. This is not an exhaustive list (by far), and if you want a full reference of all of the engine arguments, check out the [vLLM docs](https://docs.vllm.ai/en/stable/configuration/engine_args/).

> [!NOTE]
> This section will **not** go over the parameters you can tune for your specific workload, to squeeze more performance from your hardware. That is in the [runtime-tuning](../runtime-tuning/index.md) section.

## Setting Runtime Arguments

These primarily control the inference engine, and will affect things regarding the model, memory allocation, scheduling, API server, etc. This is your main way configuring the model and vLLM, in RHOAI/RHAII.

<details>
<summary><code>LLMInferenceService</code> objects</summary>

```yaml
spec:
  template:
    containers:
      - env:
        - name: VLLM_ADDITIONAL_ARGS
          value: >-
            --max-model-len=262144 --kv-cache-dtype=fp8 ...etc
```
</details>

<details>
<summary><code>InferenceService</code> objects</summary>

```yaml
spec:
  predictor:
    model:
      args:
        - '--max-model-len=262144'
        - '--kv-cache-dtype-fp8'
        - ...etc
```
</details>

## Setting Runtime Environment Variables

These are used to configure the low-level system behaviour, such as hardware backends, CUDA initialisation, or anything else that needs configuring before the Python engine starts. You'll change these less in Kubernetes than the runtime arguments.

<details>
<summary><code>LLMInferenceService</code> objects</summary>

```yaml
spec:
  template:
    containers:
      - env:
        - name: VLLM_CPU_KVCACHE_SPACE
          value: '6'
```
</details>

<details>
<summary><code>InferenceService</code> objects</summary>

```yaml
spec:
  predictor:
    env:
      - name: VLLM_CPU_KVCACHE_SPACE
        value: "6"
```

</details>

## Parameters

The [vLLM user guide](https://docs.vllm.ai/en/latest/usage/) contains more in-depth information about setting these arguments and the knock on effects of it. When relevant, specific sections of it will be linked in the headers.

> [!WARNING]
> This section currently only contains [runtime arguments](#setting-runtime-arguments), not [runtime environment variables](#setting-runtime-environment-variables).

### Model characteristics

- `--max-model-len` - Limits the maximum context length of a model. Use this if you want reduce the memory requirement for serving a specific model.
- `--kv-cache-dtype` - This quantises the kv-cache weight data, to reduce the memory requirement for it when serving a model, at the slight potential cost of model quality (i.e. answer accuracy, reliability, consistency)

### Parallelism

- `--tensor-parallel-size` — shard a model's layers across a node's GPUs. i.e. set this to 4 if you have 4 GPUs in a worker.
- `--pipeline-parallel-size` — shard a model's layers across nodes. This requires fast networking (i.e. Infiniband) to be setup between the nodes.

> [!NOTE]
> These are multiplicative. If you set `tensor-parallel-size` to 4 and `pipeline-parallel-size` to 2, you're serving your model across 2 nodes, with 4 GPUs _each_, so 8 GPUs total.

### [Reasoning config](https://docs.vllm.ai/en/latest/features/reasoning_outputs/)

- `--reasoning-parser` - This specifies an in-built parser that separates the "reasoning" tokens from "content" tokens. Not strictly required, but makes for nicer formatting in request responses.

### [Tool Config](https://docs.vllm.ai/en/latest/features/tool_calling/)

- `--enable-auto-tool-choice` - This tells vLLM that the model can generate it's own tool calls when it deems appropriate.
- `--tool-call-parser` - Selects the in-built parser to use when calling tools. These get added to vLLM with releases. The list of latest parsers are can be found [in the docs](https://docs.vllm.ai/en/latest/features/tool_calling/#automatic-function-calling).

> [!NOTE]
> `--enable-auto-tool-choice` is required when setting `--tool-call-parser`

