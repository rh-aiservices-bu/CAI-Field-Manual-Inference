---
title: Runtime Tuning
description: Adjoining settings to get a sensible outcome from the runtime.
weight: 60
icon: fa-solid fa-gears
---

This section is highlighting the parameters you can tune (or knobs you can turn), to optimise your vLLM runtime deployment.

See the [Parameters section](../parameters/index.md#setting-runtime-arguments) for explanation on how to set these in your manifests.

> [!NOTE]
> This section does not include large functional differences such as "KV cache offloading" or "speculative decoding". That information can be found in the ['Further Optimisations'](../optimisations/index.md) section.

| Argument | Description | Default | Expected difference |
|---|---|---|---|
| `--kv-cache-dtype` | This refers to the format vLLM will store the KV cache in. (i.e. FP8, BF16 etc.). | By default, this will match the model's default weight data type | Significantly reduces (half or quarter) the memory usage of the KV cache when serving models, thereby increasing max concurrency and throughput. |
| `--gpu-memory-utilization` | Set this to a decimal between 0-1. Refers to the maximum amount of GPU memory that can be used for vLLM.  | `0.9` | A higher memory utilisation for the GPU. This helps to squeeze the most KV cache headroom from your hardware, thereby improving the concurrency and throughput. |
| `--max-num-seq` | Sets how many sequences can run simultaneously. Too low can cause the GPU to be idle and increase request latency, whereas too high can result in memory saturation | `256` | Finding the sweet spot for this will allow you to maximise the throughput of your model without hitting OOM errors. |
| `--block-size` | Sets the number of tokens that goes into a block to be stored in the KV Cache. Small blocks ensure there's less memory fragmentation, at the risk of block allocation overhead. Large blocks ensure less overhead, but result in more wasted memory. | Derived from model |  Fine tune this based on your expected request characteristics. Larger context requests benefit from a higher block size, whereas smaller context benefits from a smaller (or the default) block size. |
| `--max-model-len` | The max size in tokens, that your context can be (i.e. Input tokens and Output tokens). | Derived from model | Increasing this allows for higher context requests. Reducing this will reduce the memory usage of the KV cache, allowing for higher concurrency and throughput. |
| `--max-num-batched-tokens` | Limits the total number of tokens processed in a single forward pass. | `2048` | Increasing this allows for a higher throughput, at the expense of a reduction to per-request latency. Decreasing is the inverse. |

> [!WARNING]
> With vLLM v0.34.0, "Extensible KV Cache" is on by default. This bypasses the need for setting `--gpu-memory-utilization`