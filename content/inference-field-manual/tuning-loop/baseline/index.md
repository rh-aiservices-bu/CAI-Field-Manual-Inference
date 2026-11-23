---
title: Baseline
description: Determining a starting point before making any changes.
weight: 10
icon: fa-solid fa-flag
---
Determining your starting point is paramount to understand if what you change is beneficial or deterimental to your customer's usecase. To this end, you should run a "baseline" performance test against your initial model deployment. There are some considerations that should be taken when doing this;

## Request characteristics

Requests can differ significantly depending on the usecase of an LLM. For instance, an interactive chat workload could have a few thousand input tokens, and a few hundred output tokens, where an agentic workload may have 10s of thousands of input tokens and thousands of output tokens. **TODO: rewrite this bit**

These request characteristic will change how a model performs, and so will change what you're tuning for. In an ideal world, you would take real-world request data to determine current average request input and output tokens - for instance with the observability components mentioned in [Observability]({{< ref "/inference-field-manual/observability" >}}).

In instances where that isn't possible, you can approximate your values depending on the customers' usecase;

**TODO: Convert to a proper table**

| Usecase | Approx. Input Tokens | Approx. Output Tokens |
| --- | --- | --- |
| Interactive Chat | 8192 | 512 |
| RAG / Search | 16384 | 512 |
| Agentic / Coding | 32768 | 2048 |
| Batch | 65536 | 4096 |
| Voice / Real Time | 512 | 128 |

> Note: These numbers are sourced from ConfigIQ's defaults. **TODO: Link**

## Expected concurrent users

In addition with the request characteristics, the number of expected concurrent users will affect the performance of a model. Think of it like electricity, you may have enough to power a TV, but by the time you have 60, some will stop turning on. There is a crossover point where additional users of your model will result in a negative effect on your latency.
