---
title: Tuning Loop
description: Iterating on configuration to improve metrics.
weight: 90
icon: fa-solid fa-arrows-rotate
---
The Tuning Loop describes the strategy to take when performance tuning your vLLM model deployments. This page won't go over specific techniques and will instead describe a generic methodology to find an optimal deployment.

> [!WARNING]
> Model tuning is an iterative process and so dependent on your environment. There is (tragically) no "perfect model deployment".

![image](./img/tuning-loop.jpeg)

#### Prepare

Okay, I lied, some preparation is needed, it's not _just_ 3 stages.

- You should have some idea of your model use case and request characteristics. If you're just planning to deploy a model for a chatbot, you know you're tuning for context lengths closer to 200-10k tokens, instead of agentic workloads that can be up to 1M tokens.
- Be aware of what would be reasonable Service Level Objectives (SLOs) for your use case. 
- Have an idea of a "reasonable" starting point. [ConfigIQ](../preparation/gpu-sizing/index.md#configiq) can help you with this. This helps set expectations on the hardware available.

## Measure

This is the most important part of tuning your model. You need to have an understanding of where you started as a point of comparison to where you end up, after tuning.

If you've only just started the loop, how you measure the model needs to be very well defined. Consider the following points;

- If possible, you should benchmark against a realistic workload and data that you're expecting this model to have. There's no point measuring the metrics of your model with 5 concurrent requests, with a context of 5000 tokens, if you expect 100 concurrent requests with 50,000 token contexts! 
- Test against a range of concurrencies around what you're expecting to service. The more information you have, the better! If you expect 100 concurrent requests to your model, _knowing_ it performs well up to 150 concurrent requests gives you headroom in case the request characteristics change.
- Use a repeatable benchmarking process/tool so each measurement run is directly comparable to the last. My suggested pick would be [GuideLLM](../observability/performance-benchmarking/index.md#guidellm).

## Compare

This step is about comparing your measured results, to your previous measurement and to SLOs you have defined. 

- Distinguish the "goodput" of the current iteration of your model. That is, requests / throughput numbers that are _not_ in violation of SLOs. If you have an interactive chatbot, it doesn't matter if you can get more raw tokens per second with 20 concurrent requests over 10, if having 20 causes each request to take minutes to finish. 
- Measurements should be compared against both the previous baseline, **and** your SLOs. Your SLOs are there as a minimum level of service and shouldn't be violated. But comparing against your previous baseline will tell you whether you're still benefitting from the tuning, if there's any headroom, or if you've "overfit" parameters.
- In the concurrency curve, there will be a point of "overlap" in which a higher concurrency provides only little benefit to throughput, at a large detriment to latency. Looking at this (_obviously_ real) graph, you can see that happens at 60 concurrent requests.

![image](./img/concurrency-knee.png)

[This blog](https://blog.lo0.es/en/posts/llm-inference-benchmarking-frameworks-metrics-state-of-the-art/#:~:text=cross%2Dvendor%20comparability-,The%20concurrency%20sweep%3A%20finding%20the%20knee,-The%20most%20useful) describes it as "Finding the Knee".

## Tune

This is the main technical part of the loop. This is where you tune _something_ about your deployment, be that deploying llm-d, tuning a vLLM parameter or turning on speculative decoding. 

Consider these as you tune;

- If possible (time-wise), change 1 variable between each iteration. It can be a big 'thing' like implementing llm-d, or swapping the model to a quantised version, or smaller like tuning vLLM runtime parameters. Either way, if you change 1 variable at a time, you know the cause and effect.
- Be aware of the expected effect that changing a variable will have and set a hypothesis. This stops the "chuck everything and anything at it" approach and should help you get to an optimised model deployment faster.

> [!NOTE]
> If you need ideas on how to tune, you can see the relevant vLLM [[1](../vllm/runtime-tuning/index.md),[2](../vllm/optimisations/index.md)] or llm-d sections. 