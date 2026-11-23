---
title: Metrics
description: The important latency and throughput metrics for an LLM deployment.
weight: 10
icon: fa-solid fa-gauge
---
The following tables describes metrics important to an LLM deployment. They fall into 2 categories; latency and throughput. The metrics described will align with GuideLLM's [definition of each metric](https://github.com/vllm-project/guidellm/blob/main/docs/en/guides/metrics.md).

## Latency

| Metric | Description | Use Case |
| --- | --- | --- |
| Time to first token (TTFT) | Constitutes the time to generate a single token and return it to the user. | Measures the "pause" between submitting a request and retrieving an output |
| Inter-token latency (ITL) | The latency between token generation (excluding the first token) | Measures quickly and smoothly are tokens streamed back. |
| Time per output token (TPOT) | The latency between token generation (including the first token) | A measure of the models total token generation efficiency. |
| Request / end-to-end latency | The overall time of a single request. | Measures the responsiveness of the system. |

## Throughput

| Metric | Description | Use Case |
| --- | --- | --- |
| Output Tokens per second | The average number of output tokens generated across all requests. | Gives insight into a model's performance at a specific concurrency level. |
| Total Tokens per second | The average number of processed input and output tokens across all requests | Gives insights into overall performance for both prompt and output tokens |
| Requests per second | Number of requests processed per second | Indicates a system's ability to handle concurrent workloads. |

## Quartiles

**TODO: Mention that 50% is your average, 90 and 95 represent the most frustrated of customers**

## vLLM and llm-d metrics

The vLLM and llm-d runtimes, when running in a pod, will expose their metrics, to be scraped by the observability stack of the environment that the container is deployed in.

An up to date reference of the metrics exposed via vLLM can be found [here](https://docs.vllm.ai/en/stable/design/metrics/).

These are server-side metrics, and can give insight into the characteristics of the requests that already deployed models recieve.
