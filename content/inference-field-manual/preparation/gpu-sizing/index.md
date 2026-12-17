---
title: GPU Sizing
description: Matching hardware, models, and expected performance.
weight: 50
icon: fa-solid fa-scale-balanced
---
Fundamentally, one of the biggest limiting factors for people to deploy their models, is access to hardware. Therefore sizing correctly matters an awful lot!

This section is looking at how you can answer the following questions;
- How much VRAM does a model use?
- What are some reasonable performance metrics I can expect?

> [!NOTE]
> ConfigIQ answers both of these questions itself and is much faster to use. However, if you want a more accurate number or want to know the theory behind it, see the [Theoretical VRAM Usage](#theoretical-vram-usage).

## ConfigIQ

[ConfigIQ](https://configiq.io/) is a tool developed by Red Hat's "Performance and Scale for AI Platforms" (PSAP) team. This tool directly helps you to answer both of the above questions.

Full documentation can be found either on [the website](https://configiq.dev/docs), or in the [GitHub repo](https://github.com/redhat-performance/configiq/blob/main/README.md).

### Sizing Estimator

The [sizing estimator](https://configiq.io/recommend?v=1) in ConfigIQ, gives you an idea of how many GPUs you'd need for a given model and request characteristics. 

The strength in this function is finding a setup for you, given your workload characteristics, hardware AND your Service-Level-Objectives (SLOs).

Say I have the current environment:
  - Hardware: NVIDIA L40S
  - Model: google/gemma-4-31B-it
  - Concurrency: 5
  - Request Workload: Interactive Chat (input tokens: 4k, output tokens: 300)

The tool will simulate various configurations until it finds one that hits your SLOs. For instance, if I set;
 - Max E2E Latency <5s
 - Max Time Per Output Token <30ms
 - Max Time to First Token <1s

The tool estimated that using 8 NVIDIA L40S was sufficient.

![image](./img/configiq-sp.png)

### Performance Predictor

The [performance predictor](https://configiq.io/predict?v=1) gives you an idea of "baseline" performance metrics that you can expect for your given model, and its deployment parameters.

For example, say I have the current environment:
  - Hardware: NVIDIA L40S x4
  - Model: google/gemma-4-31B-it
  - Concurrency: 10
  - Request Workload: Interactive Chat

Putting this into ConfigIQ gives me estimated metrics, and a breakdown of the memory layout per GPU. 

![image](./img/configiq-pp.png)

## Theoretical VRAM usage

If you know you want a specific model, you can do some maths to figure out your VRAM requirement to serve this model to your desired concurrency.

This process also allows you to work backwards, so, if you already have hardware, you can use this to check if a prospective model will actually fit!

LLMs fill a GPU's VRAM with 2 major components;
  - its model weights
  - the KV cache

With the relationship being:

```
Total VRAM = 1.1 × (Model Weights + (Single full-length Request × Desired Concurrency))
```

Where:
  - 1.1 is accounting for an aimed 90% GPU utilisation
  - `Model Weights` and `Single full-length Request` are what we will work out.
  - `Desired Concurrency` is how many concurrent requests (or people) you expect to use this model.

Let's work through this with an example model like [Microsoft's Phi-4 model](https://huggingface.co/microsoft/phi-4) (14B Parameters).

### Model Weights

How much space the model weights take to fill up is fairly easy to estimate;

```
Model Weights (in GB) = Number of Parameters (in billions) × (Bits per weight ÷ 8)
```

Applying our example model to this;

- At BF**16**, our maths looks like this `14 × (16 ÷ 8)` - which equals **28GB**.
- By comparison, if we took a [Red Hat quantised version](https://huggingface.co/RedHatAI/phi-4-FP8-dynamic), that uses FP**8** format, we'd get `14 × (8 ÷ 8)` - which halves the model weights requirement to **14GB**

### KV Cache

Now, looking at the KV cache, the maths is a bit trickier. Fundamentally, we need to find the "Bytes per token" for a given model, and then multiply that by the max model length. 

> [!WARNING]
> **You are better off Googling or using an agent for this.** This is documented primarily for posterity, and for the nerds.

```
KV Bytes per token = 2 × Number of Layers × Number of KV Heads × Head Dimension × Bytes per "Element" 
```

- "Number of Layers" & "Number of KV Heads" are usually found in a model's [`config.json`](https://huggingface.co/microsoft/phi-4/blob/main/config.json) as `num_hidden_layers` and `num_key_value_heads` respectively.
- "Head Dimension" is either in the `config.json` (for newer models) under `head_dim` - or you need to work it out manually by dividing [`hidden_size`](https://huggingface.co/microsoft/phi-4/blob/main/config.json#L12) by [`num_attention_heads`](https://huggingface.co/microsoft/phi-4/blob/main/config.json#L17) in the `config.json` 
- "Bytes per Element" is the number of bytes in the format that the KV Cache is stored in. (i.e. 2 for BF16, 1 for FP8)

Plugging Phi-4 in;

- Using a Full weight (BF16) KVCache, `KV Bytes per token = 2 × 40 × 10 × (5120 ÷ 40) × 2` which equals 204,800 Bytes, or about **204 KB per token**.
- Using a quantized weight (FP8) KVCache will half it, so, `KV Bytes per token = 2 × 40 × 10 × (5120 ÷ 40) × 1` which equals 102,400 Bytes, or about **102 KB per token**.

And if we take those numbers, and multiply it by the `max_model_len`, you get the amount of space a single full-length request will take up. Phi-4 max_model_len is ~16k tokens so;

- At BF16, we have `204KB × 16k` equaling **~3.3GB**
- At FP8, it'll be **~1.65 GB**

### Total

So - we finally have our numbers; let's put them together and figure out how much VRAM we need. I'll show some different contexts so you can get an idea of the range of numbers this can be;

- Using a full weight PHI-4, full-weight KV Cache, and handling 100 people's requests at once; `1.1 × (28 + (3.3 × 100))` **our VRAM requirement would be `393.8GB`!** 

- Using an FP8 quantised PHI-4 and KV cache, handling only 5 people's requests at once; `1.1 × (14 + (1.65 × 5))` we'd **only need `24.5GB` of VRAM**.