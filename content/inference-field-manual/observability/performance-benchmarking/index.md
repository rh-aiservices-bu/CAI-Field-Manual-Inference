---
title: Performance Benchmarking
description: Benchmarking a model deployment's performance with GuideLLM.
weight: 30
icon: fa-solid fa-flask
---
[GuideLLM](https://vllm-project.github.io/guidellm/main/) is an evaluation and benchmarking tool used to simulate real-world workloads on Open-AI compatible and vLLM native servers. This is entirely client-side driven and so it's applicability isn't affected by the model's deployment environment.

This should be your main benchmarking tool when testing a model deployment's performance. Not only is it highly configurable so you can send requests similar to the customers' own requests, but it will also provide a summary of those requests and their metrics. For example;

**TODO: Get a more complete output / consider if needed**

```bash
ℹ Request Latency Statistics (Completed Requests)
|============|=========|========|=======|=======|======|======|======|======|
| Benchmark  | Request Latency || TTFT         || ITL        || TPOT       ||
| Strategy   | Sec             || ms           || ms         || ms         ||
|            | Mdn     | p95    | Mdn   | p95   | Mdn  | p95  | Mdn  | p95  |
|------------|---------|--------|-------|-------|------|------|------|------|
| concurrent | 3.8     | 4.5    | 184.1 | 500.7 | 14.5 | 17.0 | 15.3 | 18.2 |
| concurrent | 6.1     | 7.5    | 241.0 | 872.2 | 23.1 | 28.2 | 24.4 | 29.9 |
|============|=========|========|=======|=======|======|======|======|======|
```

The vLLM project provides [a guide](https://vllm-project.github.io/guidellm/main/examples/optimal_concurrency/) on how you can use GuideLLM to find an optimal concurrency limit and operator point for your model deployment. This in turn will also give you benchmark metrics to compare against when optimising the model's deployment.


## GuideLLM
