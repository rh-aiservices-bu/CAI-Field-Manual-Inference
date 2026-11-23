---
title: Measure
description: Throughput, latency, and goodput — what to measure and why.
weight: 30
icon: fa-solid fa-ruler
---
The most common goal in inference tuning is to optimise throughput while maintaining reasonable latency requirements. This is usually due to hardware constraints where people want the absolute most out of what they do have. This isn't to say that latency isn't important - quite the opposite - the workload type is what determines the importance of latency, and how restrictive it is, in the pursuit of high throughput.

**TODO: Make better**

| Workload type | Typical importance |
| --- | --- |
| Interactive | Important |
| Batch | Not important |
| Real-Time | VERY important |

This is where the idea of "Goodput" comes from - this is defined as the throughput of a model, only where requests meet your SLOs. This is ultimately the metric that you tune for, as throughput isn't very helpful if users are waiting 2 minutes for a response from their chatbot.
