---
title: Quantisation
description: Quantisation and trade-offs.
weight: 50
icon: fa-solid fa-compress
---

```bash
Model Weights:

     BF16  (2 bytes each)                          FP8  (1 byte each)

     ●━━━━ 0.914234 ━━━━●                          ●━━━━ 0.914 ━━━━●
     ●━━━━ 2.387100 ━━━━●                          ●━━━━ 2.387 ━━━━●
     ●━━━━ 0.004310 ━━━━●   ──── Quantise ────►    ●━━━━ 0.004 ━━━━●
     ●━━━━ 1.765400 ━━━━●                          ●━━━━ 1.765 ━━━━●
     ●━━━━ 0.482100 ━━━━●                          ●━━━━ 0.482 ━━━━●
     ●━━━━ 3.120000 ━━━━●                          ●━━━━ 3.120 ━━━━●

     16 bits · full precision                       8 bits · 50% less memory
```

## Why Quantise?

Quantisation is the process of taking a model's weights and shrinking them to a lower precision format (i.e. 16 bit to 8 bit). 

The major benefit of this is to reduce the memory footprint of the model (**by up to 75%**, depending on format). This means higher parameter models can run in more hardware constrained environments. 

As mentioned in the [parameters section](../parameters/index.md#model-characteristics), you can also quantise the kv cache separately to reduce the memory requirement, with the `--kv-cache-dtype` runtime argument.

The tradeoff of this is that the model quality can reduce, meaning that answers can be less accurate, consistent or reliable.

## Using Quantised Model Weights 

Quantising a model is a time consuming process and needs to be done prior to model deployment. Thankfully Red Hat provides many quantised models for you, and you can access them through either;

- [RedHatAI Huggingface Org](https://huggingface.co/RedHatAI) - to pull models directly or load into a pvc.
- [RHOAI model catalog](../../preparation/model-catalog/index.md) - models in modelcar images.

From a vLLM perspective, a quantised model is just a different model from the base one - therefore once you've found a quantised model that [works for your hardware](#hardware-support), you simply change your deployment object to the "new" model.

For instance, here's the difference going from [RedHatAI/gemma-4-31B-it](https://huggingface.co/RedHatAI/gemma-4-31B-it) to the FP8-quantised [RedHatAI/gemma-4-31B-it-FP8-dynamic](https://huggingface.co/RedHatAI/gemma-4-31B-it-FP8-dynamic).

<details>
<summary> Original Model Manifest </summary>

```yaml
spec:
  model:
    name: gemma-4-31b-it
    uri: 'hf://RedHatAI/gemma-4-31B-it'
```
</details>

<details>
<summary> Quantised Model Manifest </summary>

```yaml
spec:
  model:
    name: gemma-4-31b-it-fp8
    uri: 'hf://RedHatAI/gemma-4-31B-it-FP8-dynamic'
```
</details>

In this instance, the model weights are quantised from BF16 to FP8 - this means each parameter is being stored in half as many bits - thereby **reducing the disk + GPU memory requirements by 50%.**

## Hardware support

Hardware support varies by format and GPU generation. Certain formats are specific to, or run better on, certain hardware (or hardware providers). A non-exhaustive list has been provided below.

| Format | Approx reduction vs BF16 | Vendor lock-in | Characteristic |
|---|---|---|---|
| FP8 | 50% | None | Native acceleration on newer GPUs (i.e NVIDIA Ada, AMD CDNA 3). Near lossless accuracy vs BF16. |
| INT8 (W8A8) | 50% | None | Broader hardware support than FP8 (i.e. NVIDIA Ampere, CPUs). Slightly worse quality degradation vs FP8. |
| INT4 | 75% | None | Support for older architectures. The standard for fitting LLMs on consumer grade GPUs, at the cost of higher quality degradation vs FP8. |
| MXFP4 | 75% | None | Open standard. Supported on NVIDIA Blackwell and AMD MI355x. Noticeably better than INT4 for accuracy. |
| NVFP4 | 75% | NVIDIA | NVIDIA Native FP4 tensor cores required (blackwell and newer). Higher accuracy than MXFP4. |

## Model quality degradation

Model quality degradation is a reduction in accuracy, consistency, or reliability of responses from an LLM. 

This degradation is usually determined via [model evaluations](../../observability/model-quality-evaluations/index.md), where there's specific evaluations for specific tasks (i.e. reasoning, maths, coding, etc.)

**Certain quantisation methods affect the model differently**, so, when picking the quantisation format, consider the evaluation results (which are often in a model's "model card" on huggingface).
