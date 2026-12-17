---
title: Metrics
description: Important performance metrics and how to see them.
weight: 10
icon: fa-solid fa-gauge
---

Metrics are the insight into what your model is doing, and how it is performing. This section goes over the metrics that are important when looking at inference, and how to access them in OpenShift.

## Metrics

### Latency

These constitute the metrics that measure aspects of time surrounding requests made to the model.

<details>
<summary> Latency metrics summary table </summary>

| Metric | Description | Use Case |
| --- | --- | --- |
| Time to first token (TTFT) | Constitutes the time to generate a single token and return it to the user. | Measures the "pause" between submitting a request and retrieving an output |
| Inter-token latency (ITL) | The latency between token generation (excluding the first token) | Measures how quickly and smoothly tokens are streamed back. |
| Time per output token (TPOT) | The latency between token generation (including the first token) | A measure of the model's total token generation efficiency. |
| Request / end-to-end latency | The overall time of a single request. | Measures the responsiveness of the system. |

</details>

### Throughput

These metrics measure the output of a model.

<details>
<summary> Throughput metrics summary table </summary>

| Metric | Description | Use Case |
| --- | --- | --- |
| Output Tokens per second | The average number of output tokens generated across all requests. | Gives insight into a model's performance at a specific concurrency level. |
| Total Tokens per second | The average number of processed input and output tokens across all requests | Gives insights into overall performance for both prompt and output tokens |
| Requests per second | Number of requests processed per second | Indicates a system's ability to handle concurrent workloads. |

</details>

## Exposing vLLM metrics

Both vLLM model serving pods and llm-d's EPP pod will expose their metrics, to be scraped by the observability stack of the environment that the container is deployed in.

An up to date reference of the metrics exposed via vLLM can be found [here](https://docs.vllm.ai/en/stable/design/metrics/).

To see the metrics of a currently running vLLM instance, you can run the following:

```bash
oc exec pod/<pod name> -- /usr/bin/curl -k https://localhost:8000/metrics
```
```bash
...
ELP vllm:estimated_flops_per_gpu_total Estimated number of floating point operations per GPU (for Model Flops Utilization calculations).
# TYPE vllm:estimated_flops_per_gpu_total counter
vllm:estimated_flops_per_gpu_total{engine="0",model_name="granite-tiny-gpu"} 0.0
# HELP vllm:estimated_flops_per_gpu_created Estimated number of floating point operations per GPU (for Model Flops Utilization calculations).
# TYPE vllm:estimated_flops_per_gpu_created gauge
vllm:estimated_flops_per_gpu_created{engine="0",model_name="granite-tiny-gpu"} 1.7963726946959293e+09
# HELP vllm:estimated_read_bytes_per_gpu_total Estimated number of bytes read from memory per GPU (for Model Flops Utilization calculations).
# TYPE vllm:estimated_read_bytes_per_gpu_total counter
vllm:estimated_read_bytes_per_gpu_total{engine="0",model_name="granite-tiny-gpu"} 0.0
# HELP vllm:estimated_read_bytes_per_gpu_created Estimated number of bytes read from memory per GPU (for Model Flops Utilization calculations).
# TYPE vllm:estimated_read_bytes_per_gpu_created gauge
...etc
```

> [!WARNING]
> For llm-d in RHOAI 3.5, you can't easily hit the metrics endpoint in the EPP pod itself, as you can with the vLLM pods, due to [RBAC issues](https://github.com/llm-d/llm-d-router/issues/2370). 

Alternatively, you can look in the OpenShift Console under **Observe** > **Metrics** and look for either `kserve_vllm:*` or `kserve_llm_d_*` metrics.

## OpenShift Observability

OpenShift has 2 paths to deploying a monitoring stack for your RHOAI-deployed models.

### User Workload Monitoring (UWM)

> [!WARNING]
> UWM itself needs to be [enabled](https://docs.redhat.com/en/documentation/openshift_container_platform/latest/html/monitoring/configuring-user-workload-monitoring) explicitly, before any metrics are scraped.

This is the "original" way of monitoring clusters, and ties in to the whole OpenShift monitoring stack. Once UWM is enabled, `PodMonitor` and `ServiceMonitor` objects cause pod metrics to be scraped and aggregated. 

Child objects of `LLMInferenceService` objects automatically create `PodMonitor` and `ServiceMonitor` objects, so, assuming UWM has been enabled, the metrics of your deployed models will be scraped automatically.

You can verify the monitors exist in your namespace by:

```bash
oc get podmonitors -n <namespace> -l app.kubernetes.io/component=llm-monitoring
oc get servicemonitors -n <namespace> -l app.kubernetes.io/component=llm-monitoring
```

And confirm by ad hoc queries via the console: **Observe** > **Metrics**, for example:

```promql
histogram_quantile(0.99, sum by(le, model_name) (rate(vllm:time_to_first_token_seconds_bucket[5m])))
```

> [!NOTE]
> Metrics can take up to 60 seconds to appear after an `LLMInferenceService` is deployed, and requests come in.

Use UWM for ad hoc PromQL, alerting rules, and feeding your own Grafana instance.

### Cluster Observability Operator (COO)

> [!WARNING]
> The following operators must be installed manually from the OperatorHub, to use this stack:
> - **Cluster Observability Operator**
> - **Red Hat Build of OpenTelemetry**
>
> If you want to configure traces too, you also need the **Tempo Operator**. 

This is specific to RHOAI, and can be enabled in the `DSCInitialization` CR.

```yaml
apiVersion: dscinitialization.opendatahub.io/v2
kind: DSCInitialization
metadata:
  name: default-dsci
spec:
  ...
  monitoring:
    managementState: Managed
    namespace: redhat-ods-monitoring
    alerting: {}
    metrics:
      replicas: 1
      resources:
        cpulimit: 500m
        cpurequest: 100m
        memorylimit: 512Mi
        memoryrequest: 256Mi
      storage:
        size: 5Gi
        retention: 90d
      exporters: {}
  ...
```

> [!NOTE]
> The above object was taken from [the docs](https://docs.redhat.com/en/documentation/red_hat_openshift_ai_self-managed/latest/html/managing_openshift_ai/managing-observability_managing-rhoai#enabling-the-observability-stack_managing-rhoai). See them for a better idea of what each option does.

Installing the COO and enabling this setting has the COO deploy its own Prometheus, Alertmanager, and OpenTelemetry Collector stack, independent of the rest of OpenShift's monitoring stack. This is ideal for situations where OCP clusters may have more than GPU workloads, and you don't want to blanket-enable UWM.

Once enabled, on the RHOAI console, you'll be able to navigate to some out-of-the-box `PersesDashboards` in **Observe & monitor** > **Dashboard**.

## Dashboards

See the [Dashboards section](../dashboards/index.md) for what these look like and how to use them.

