---
title: Performance Benchmarking
description: Benchmarking a model deployment's performance with GuideLLM.
weight: 30
icon: fa-solid fa-flask
---

Performance Benchmarking is the process of running a load test against your model, to get an analog for the performance you may see when deploying it in the real world. 

It's incredibly important when it comes to [tuning your model](../../tuning-loop/_index.md#measure) for your optimal deployment. 

## GuideLLM

[GuideLLM](https://vllm-project.github.io/guidellm/main/) is an evaluation and benchmarking tool used to simulate real-world workloads on Open-AI compatible and vLLM native servers. This is entirely client-side driven and so it's applicability isn't affected by the model's deployment environment.

GuideLLM is used in Red Hat to produce the performance benchmarks for the [Red Hat Validated Models](https://www.redhat.com/en/products/ai/validated-models) that are available in the RHOAI Model Catalog.

### How to use it

> [!NOTE]
> For the most up to date information, look at the [GuideLLM docs](https://vllm-project.github.io/guidellm/main/getting-started/benchmark/).

GuideLLM is a CLI that will send requests to a model backend. It can be configured in various ways to affect the requests characteristics and how they're sent to the model backend including:

- **Profile** - This refers to the profile that requests are sent. For instance, "synchronous" will send requests sequentially, "Throughput" will send many requests concurrently to find the theoretical max concurrency.
- **Data** - The characteristics of the body of the request. This can be synthetically generated, or use a dataset.
- **Constraints** - When to stop the stream of requests. Can be time or request based.

Here's a very basic example of what it looks like to start a GuideLLM run;

```bash
MODEL_URL=""

guidellm run \
  --backend kind=openai_http,target=${MODEL_URL} \
  --profile kind=sweep \
  --data kind=synthetic_text,prompt_tokens=256,output_tokens=128 \
  --constraint kind=max_duration,seconds=60
```

### Example output

The example here are the result of running GuideLLM against the CPU and GPU model deployments in the [Demos section.](../../demos/_index.md)

Both runs below are taken straight from the "Use against the demo models" script, sweeping a fixed set of concurrency levels against a demo model — note latency and TTFT climbing as concurrency rises, which is exactly the trade-off GuideLLM is here to quantify.

<details>
<summary> Against CPU Demo </summary>

CPU demo (`qwen3-06b-cpu`, streams 1/2/4 — a CPU-served 0.6B model tops out quickly regardless of concurrency, so it uses a lighter profile than the GPU demos, see below):

```bash
ℹ Run Summary Info
|==============|==========|==========|=======|======|======|======|=====|=====|========|=====|=====|=======|=====|=====|
| Benchmark    | Timings                               ||||| Requests       ||| Input Tokens     ||| Output Tokens   |||
| Strategy     | Start    | End      | Dur   | Warm | Cool | Comp | Inc | Err | Comp   | Inc | Err | Comp  | Inc | Err |
|              |          |          | Sec   | Sec  | Sec  | Tot  | Tot | Tot | Tot    | Tot | Tot | Tot   | Tot | Tot |
|--------------|----------|----------|-------|------|------|------|-----|-----|--------|-----|-----|-------|-----|-----|
| concurrent@1 | 12:00:43 | 12:02:44 | 120.5 | 0.0  | 0.0  | 15   | 0   | 0   | 1080.0 | 0.0 | 0.0 | 960.0 | 0.0 | 0.0 |
| concurrent@2 | 12:02:49 | 12:04:10 | 81.4  | 0.0  | 0.0  | 15   | 0   | 0   | 1080.0 | 0.0 | 0.0 | 960.0 | 0.0 | 0.0 |
| concurrent@4 | 12:04:17 | 12:05:26 | 69.6  | 0.0  | 0.0  | 15   | 0   | 0   | 1080.0 | 0.0 | 0.0 | 960.0 | 0.0 | 0.0 |
|==============|==========|==========|=======|======|======|======|=====|=====|========|=====|=====|=======|=====|=====|


ℹ Text Metrics Statistics (Completed Requests)
|==============|=======|======|======|======|=======|======|======|======|=======|=======|======|======|
| Benchmark    | Input Tokens            |||| Input Words             |||| Input Characters         ||||
| Strategy     | Per Request || Per Second || Per Request || Per Second || Per Request  || Per Second ||
|              | Mdn   | p95  | Mdn  | Mean | Mdn   | p95  | Mdn  | Mean | Mdn   | p95   | Mdn  | Mean |
|--------------|-------|------|------|------|-------|------|------|------|-------|-------|------|------|
| concurrent@1 | 72.0  | 72.0 | 8.9  | 9.6  | 53.0  | 54.0 | 6.5  | 7.0  | 338.0 | 371.0 | 41.9 | 45.0 |
| concurrent@2 | 72.0  | 72.0 | 13.7 | 15.1 | 53.0  | 54.0 | 10.0 | 11.1 | 339.0 | 365.0 | 64.3 | 71.4 |
| concurrent@4 | 72.0  | 72.0 | 16.2 | 20.9 | 52.0  | 54.0 | 12.1 | 15.2 | 340.0 | 358.0 | 76.2 | 98.1 |
|==============|=======|======|======|======|=======|======|======|======|=======|=======|======|======|
| Benchmark    | Output Tokens           |||| Output Words            |||| Output Characters        ||||
| Strategy     | Per Request || Per Second || Per Request || Per Second || Per Request  || Per Second ||
|              | Mdn   | p95  | Mdn  | Mean | Mdn   | p95  | Mdn  | Mean | Mdn   | p95   | Mdn  | Mean |
|--------------|-------|------|------|------|-------|------|------|------|-------|-------|------|------|
| concurrent@1 | 64.0  | 64.0 | 8.0  | 8.5  | 54.0  | 57.0 | 6.7  | 7.1  | 291.0 | 327.0 | 35.9 | 39.4 |
| concurrent@2 | 64.0  | 64.0 | 12.2 | 13.5 | 51.0  | 54.0 | 9.7  | 10.7 | 293.0 | 320.0 | 54.6 | 61.4 |
| concurrent@4 | 64.0  | 64.0 | 14.4 | 18.6 | 53.0  | 56.0 | 12.1 | 15.3 | 286.0 | 313.0 | 64.5 | 83.1 |
|==============|=======|======|======|======|=======|======|======|======|=======|=======|======|======|


ℹ Request Token Statistics (Completed Requests)
|==============|======|======|======|======|=======|=======|=======|======|=========|========|
| Benchmark    | Input Tok  || Output Tok || Total Tok    || Stream Iter || Output Tok      ||
| Strategy     | Per Req    || Per Req    || Per Req      || Per Req     || Per Stream Iter ||
|              | Mdn  | p95  | Mdn  | p95  | Mdn   | p95   | Mdn   | p95  | Mdn     | p95    |
|--------------|------|------|------|------|-------|-------|-------|------|---------|--------|
| concurrent@1 | 72.0 | 72.0 | 64.0 | 64.0 | 136.0 | 136.0 | 67.0  | 67.0 | 1.0     | 1.0    |
| concurrent@2 | 72.0 | 72.0 | 64.0 | 64.0 | 136.0 | 136.0 | 67.0  | 67.0 | 1.0     | 1.0    |
| concurrent@4 | 72.0 | 72.0 | 64.0 | 64.0 | 136.0 | 136.0 | 67.0  | 67.0 | 1.0     | 1.0    |
|==============|======|======|======|======|=======|=======|=======|======|=========|========|


ℹ Request Latency Statistics (Completed Requests)
|==============|============|======|=======|=================|========|=========|=================|========|=========|=======|=======|=======|=======|=======|=======|
| Benchmark    | Request Latency         ||| TTFT                             ||| TTFOT                            ||| ITL                 ||| TPOT                |||
| Strategy     | Sec                     ||| ms                               ||| ms                               ||| ms                  ||| ms                  |||
|              | Mean       | Mdn  | p95   | Mean            | Mdn    | p95     | Mean            | Mdn    | p95     | Mean  | Mdn   | p95   | Mean  | Mdn   | p95   |
|--------------|------------|------|-------|-----------------|--------|---------|-----------------|--------|---------|-------|-------|-------|-------|-------|-------|
| concurrent@1 | 8.0 ± 0.04 | 8.0  | 8.1*  | 1711.0 ± 28.0   | 1713.0 | 1766.9* | 1711.0 ± 28.0   | 1713.0 | 1766.9* | 100.3 | 100.0 | 101.7 | 125.5 | 125.6 | 126.8 |
| concurrent@2 | 10.3 ± 0.4 | 10.5 | 10.7* | 2553.9 ± 480.3  | 1858.9 | 3505.3* | 2553.9 ± 480.3  | 1858.9 | 3505.3* | 123.0 | 113.9 | 139.9 | 161.0 | 163.7 | 166.9 |
| concurrent@4 | 17.5 ± 0.7 | 18.0 | 18.5* | 5061.2 ± 1155.2 | 6430.8 | 6527.7* | 5061.2 ± 1155.2 | 6430.8 | 6527.7* | 198.2 | 186.0 | 263.7 | 274.2 | 281.6 | 288.6 |
|==============|============|======|=======|=================|========|=========|=================|========|=========|=======|=======|=======|=======|=======|=======|
* confidence interval unavailable at this sample size


ℹ Server Throughput Statistics (All Requests)
|==============|=======|======|=========|==============|===============|==============|
| Benchmark    | Requests             ||| Input Tokens | Output Tokens | Total Tokens |
| Strategy     | Concurrency || Per Sec | Per Sec      | Per Sec       | Per Sec      |
|              | Mdn   | Mean | Mean                                               ||||
|--------------|-------|------|---------|--------------|---------------|--------------|
| concurrent@1 | 1.0   | 1.0  | 0.1     | 9.0          | 8.0           | 16.9         |
| concurrent@2 | 2.0   | 1.9  | 0.2     | 13.3         | 11.8          | 25.1         |
| concurrent@4 | 4.0   | 3.8  | 0.2     | 15.5         | 13.8          | 29.3         |
|==============|=======|======|=========|==============|===============|==============|
```
</details>

<details>
<summary> Against GPU Demo </summary>

GPU demo (`granite-tiny-gpu`, streams 1/4/8/16):

```bash

ℹ Run Summary Info
|===============|==========|==========|======|======|======|======|=====|=====|========|=====|=====|========|=====|=====|
| Benchmark     | Timings                              ||||| Requests       ||| Input Tokens     ||| Output Tokens    |||
| Strategy      | Start    | End      | Dur  | Warm | Cool | Comp | Inc | Err | Comp   | Inc | Err | Comp   | Inc | Err |
|               |          |          | Sec  | Sec  | Sec  | Tot  | Tot | Tot | Tot    | Tot | Tot | Tot    | Tot | Tot |
|---------------|----------|----------|------|------|------|------|-----|-----|--------|-----|-----|--------|-----|-----|
| concurrent@1  | 11:48:05 | 11:48:31 | 25.9 | 0.0  | 0.0  | 40   | 0   | 0   | 3760.0 | 0.0 | 0.0 | 2560.0 | 0.0 | 0.0 |
| concurrent@4  | 11:48:38 | 11:48:48 | 10.5 | 0.0  | 0.0  | 40   | 0   | 0   | 3760.0 | 0.0 | 0.0 | 2560.0 | 0.0 | 0.0 |
| concurrent@8  | 11:49:00 | 11:49:07 | 6.8  | 0.0  | 0.0  | 40   | 0   | 0   | 3760.0 | 0.0 | 0.0 | 2560.0 | 0.0 | 0.0 |
| concurrent@16 | 11:49:22 | 11:49:27 | 5.1  | 0.0  | 0.0  | 40   | 0   | 0   | 3760.0 | 0.0 | 0.0 | 2560.0 | 0.0 | 0.0 |
|===============|==========|==========|======|======|======|======|=====|=====|========|=====|=====|========|=====|=====|


ℹ Text Metrics Statistics (Completed Requests)
|===============|=======|======|=======|========|=======|======|=======|=======|=======|=======|=======|========|
| Benchmark     | Input Tokens               |||| Input Words               |||| Input Characters            ||||
| Strategy      | Per Request || Per Second    || Per Request || Per Second   || Per Request  || Per Second    ||
|               | Mdn   | p95  | Mdn   | Mean   | Mdn   | p95  | Mdn   | Mean  | Mdn   | p95   | Mdn   | Mean   |
|---------------|-------|------|-------|--------|-------|------|-------|-------|-------|-------|-------|--------|
| concurrent@1  | 94.0  | 94.0 | 145.6 | 149.0  | 53.0  | 54.0 | 82.1  | 83.8  | 338.0 | 370.0 | 524.4 | 539.2  |
| concurrent@4  | 94.0  | 94.0 | 181.2 | 398.9  | 53.0  | 54.0 | 102.0 | 223.6 | 341.0 | 367.0 | 668.7 | 1445.3 |
| concurrent@8  | 94.0  | 94.0 | 139.6 | 688.9  | 53.0  | 54.0 | 78.7  | 385.3 | 340.0 | 358.0 | 519.7 | 2483.1 |
| concurrent@16 | 94.0  | 94.0 | 110.4 | 1157.2 | 53.0  | 54.0 | 61.1  | 650.0 | 336.0 | 358.0 | 383.6 | 4137.6 |
|===============|=======|======|=======|========|=======|======|=======|=======|=======|=======|=======|========|
| Benchmark     | Output Tokens              |||| Output Words              |||| Output Characters           ||||
| Strategy      | Per Request || Per Second    || Per Request || Per Second   || Per Request  || Per Second    ||
|               | Mdn   | p95  | Mdn   | Mean   | Mdn   | p95  | Mdn   | Mean  | Mdn   | p95   | Mdn   | Mean   |
|---------------|-------|------|-------|--------|-------|------|-------|-------|-------|-------|-------|--------|
| concurrent@1  | 64.0  | 64.0 | 99.2  | 101.5  | 53.0  | 58.0 | 82.2  | 83.3  | 315.0 | 373.0 | 485.8 | 507.0  |
| concurrent@4  | 64.0  | 64.0 | 123.4 | 271.6  | 54.0  | 58.0 | 104.1 | 230.0 | 316.0 | 342.0 | 643.5 | 1335.9 |
| concurrent@8  | 64.0  | 64.0 | 95.0  | 469.0  | 54.0  | 57.0 | 83.9  | 392.3 | 327.0 | 371.0 | 496.5 | 2425.8 |
| concurrent@16 | 64.0  | 64.0 | 75.2  | 787.9  | 54.0  | 56.0 | 59.9  | 660.2 | 321.0 | 369.0 | 398.3 | 4008.9 |
|===============|=======|======|=======|========|=======|======|=======|=======|=======|=======|=======|========|


ℹ Request Token Statistics (Completed Requests)
|===============|======|======|======|======|=======|=======|=======|======|=========|========|
| Benchmark     | Input Tok  || Output Tok || Total Tok    || Stream Iter || Output Tok      ||
| Strategy      | Per Req    || Per Req    || Per Req      || Per Req     || Per Stream Iter ||
|               | Mdn  | p95  | Mdn  | p95  | Mdn   | p95   | Mdn   | p95  | Mdn     | p95    |
|---------------|------|------|------|------|-------|-------|-------|------|---------|--------|
| concurrent@1  | 94.0 | 94.0 | 64.0 | 64.0 | 158.0 | 158.0 | 67.0  | 67.0 | 1.0     | 1.0    |
| concurrent@4  | 94.0 | 94.0 | 64.0 | 64.0 | 158.0 | 158.0 | 67.0  | 67.0 | 1.0     | 1.0    |
| concurrent@8  | 94.0 | 94.0 | 64.0 | 64.0 | 158.0 | 158.0 | 67.0  | 67.0 | 1.0     | 1.0    |
| concurrent@16 | 94.0 | 94.0 | 64.0 | 64.0 | 158.0 | 158.0 | 67.0  | 67.0 | 1.0     | 1.0    |
|===============|======|======|======|======|=======|=======|=======|======|=========|========|


ℹ Request Latency Statistics (Completed Requests)
|===============|=============|=====|======|==============|=======|========|==============|=======|========|======|======|======|======|======|======|
| Benchmark     | Request Latency        ||| TTFT                        ||| TTFOT                       ||| ITL              ||| TPOT             |||
| Strategy      | Sec                    ||| ms                          ||| ms                          ||| ms               ||| ms               |||
|               | Mean        | Mdn | p95  | Mean         | Mdn   | p95    | Mean         | Mdn   | p95    | Mean | Mdn  | p95  | Mean | Mdn  | p95  |
|---------------|-------------|-----|------|--------------|-------|--------|--------------|-------|--------|------|------|------|------|------|------|
| concurrent@1  | 0.6 ± 0.001 | 0.6 | 0.6* | 59.7 ± 0.8   | 59.1  | 64.0*  | 59.7 ± 0.8   | 59.1  | 64.0*  | 9.2  | 9.2  | 9.3  | 10.0 | 10.0 | 10.1 |
| concurrent@4  | 1.0 ± 0.01  | 1.0 | 1.1* | 97.1 ± 3.1   | 93.0  | 124.6* | 97.1 ± 3.1   | 93.0  | 124.6* | 15.0 | 15.0 | 15.5 | 16.3 | 16.3 | 16.7 |
| concurrent@8  | 1.4 ± 0.003 | 1.4 | 1.4* | 126.5 ± 7.3  | 113.0 | 171.5* | 126.5 ± 7.3  | 113.0 | 171.5* | 19.5 | 19.6 | 19.9 | 21.2 | 21.1 | 21.4 |
| concurrent@16 | 1.7 ± 0.1   | 1.8 | 1.8* | 199.0 ± 16.0 | 197.0 | 255.9* | 199.0 ± 16.0 | 197.0 | 255.9* | 24.3 | 25.0 | 26.1 | 27.0 | 28.4 | 28.6 |
|===============|=============|=====|======|==============|=======|========|==============|=======|========|======|======|======|======|======|======|
* confidence interval unavailable at this sample size


ℹ Server Throughput Statistics (All Requests)
|===============|=======|======|=========|==============|===============|==============|
| Benchmark     | Requests             ||| Input Tokens | Output Tokens | Total Tokens |
| Strategy      | Concurrency || Per Sec | Per Sec      | Per Sec       | Per Sec      |
|               | Mdn   | Mean | Mean                                               ||||
|---------------|-------|------|---------|--------------|---------------|--------------|
| concurrent@1  | 1.0   | 1.0  | 1.5     | 145.3        | 98.9          | 244.2        |
| concurrent@4  | 4.0   | 4.0  | 3.8     | 358.8        | 244.3         | 603.0        |
| concurrent@8  | 8.0   | 8.0  | 5.7     | 552.2        | 375.9         | 928.1        |
| concurrent@16 | 16.0  | 13.7 | 7.7     | 743.8        | 506.4         | 1250.2       |
|===============|=======|======|=========|==============|===============|==============|
```

</details>

Once GuideLLM has finished it's configured run, you'll get the output such as above. The results are divided so you can easily see:

- **The run summary** - For each stream, the number of total, failed and successful requests, and summary latency and throughput info.
- **Text and token statistics**: - Number of words, characters and tokens inputted and outputted, per second and per request.
- **Request latency statistics** - End-to-end (E2E) latency, time to first token (TTFT), inter-token latency (ITL), time per output token (TPOT), each with the mean, median and P95 quartile.
- **Throughput statistics** - Input, output and total tokens generated per second.  

### Use against the demo models

[`benchmark-demo-models.sh`](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/blob/main/scripts/benchmark-demo-models.sh) runs GuideLLM against whichever [demo models](../../demos/) you have currently deployed and is in a `Ready` state.

For the sake of demonstration, the GuideLLM runs are always using the same fixed `concurrent` profile - The CPU runs 1/2/4 concurrent streams, whereas the GPU runs will run 1/4/8/16 concurrent streams. 

You can use run GuideLLM against the demo models using this script;

```bash
./scripts/benchmark-demo-models.sh
```
Deploy one of the [demo models](../../demos/) first if nothing is detected. Pass `--cleanup` to delete each benchmark `Job` once its logs are printed; by default they're left in place so you can inspect them with `oc get job`/`oc logs` afterwards.
