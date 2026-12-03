---
title: Request Scheduling
description: How llm-d schedules requests across replicas.
weight: 20
icon: fa-solid fa-route
---
## Request Path

![image](./img/llm-d-request-flow.jpeg)

The Endpoint Picker (EPP) sits between the Inference Gateway and your backend model server pods. Every request passes through two sequential layers:

- **Flow Control layer (Optional)** — controls *when* and *in what order* requests are dispatched.
- **Scheduling layer** — controls *where* each request is routed. 

> [!WARNING]
> Flow Control is **Technology Preview** in RHOAI 3.5. For information on how to enable it, see [Configuring Flow Control](#configuring-flow-control).

## Configuring the scheduler

The scheduler uses a profile made up of various weight plugins, to score against each model server in the `InferencePool`. 

### Default scheduler profile

If you don't specify a custom scheduler configuration (i.e. leave it as `.spec.router.scheduler: {}` in the `LLMInferenceService` object), RHOAI applies a default profile combining four scorer plugins:

| Plugin | Weight | Purpose |
| --- | --- | --- |
| `queue-scorer` | 2 | Scores replicas by queue depth, for even load distribution |
| `kv-cache-utilization-scorer` | 2 | Scores replicas by available KV cache capacity |
| `prefix-cache-scorer` | 3 | Routes requests with similar prompt prefixes to the same replica, for cache reuse |
| `no-hit-lru-scorer` | 2 | Least Recently Used (LRU) tiebreaker when no prefix cache hit is found |

This weighting prioritises KV cache reuse while keeping load reasonably balanced. 

The `prefix-cache-scorer` in this default profile uses hash-based cache hit detection, so **it works in disconnected/air-gapped environments** too.

You can override the default profile in two, mutally exclusive, ways;

### Inline

Embedding the configuration directly in `LLMInferenceObject`'s spec. Obviously, this is as ephemeral as the object itself, so, it's good if you wanted to test something briefly, but not ideal for production.

Here's an example, applied to the granite-tiny LLMInferenceService object shown in the [llm-d overview](../overview/index.md)

<details>
<summary> Inline Scheduler Config </Summary>

```yaml
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  annotations:
    opendatahub.io/model-type: generative
    openshift.io/display-name: Tiny Granite
  name: granite-tiny-gpu
  namespace: inf-demo-gpu
  labels:
    opendatahub.io/dashboard: 'true'
spec:
  model:
    name: granite-tiny-gpu
    uri: 'oci://registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic:3.0'
  router:
    scheduler:
      config:
        inline:
          apiVersion: llm-d.ai/v1alpha1
          kind: EndpointPickerConfig
          plugins:
            - type: queue-scorer
            - type: kv-cache-utilization-scorer
            - type: prefix-cache-scorer
            - type: no-hit-lru-scorer
          schedulingProfiles:
            - name: default
              plugins:
                - pluginRef: queue-scorer
                  weight: 2
                - pluginRef: kv-cache-utilization-scorer
                  weight: 2
                - pluginRef: prefix-cache-scorer
                  weight: 3
                - pluginRef: no-hit-lru-scorer
                  weight: 2
  template:
    containers:
      - name: main
        resources:
          limits:
            cpu: '4'
            memory: 24Gi
            nvidia.com/gpu: '1'
          requests:
            cpu: '2'
            memory: 8Gi
            nvidia.com/gpu: '1'
```
</details>

### ConfigMap reference

Storing the configuration separately and referencing it from the `LLMInferenceService` object. This is the preferred method if you're using the same scheduler method on several model deployments.

<details>
<summary> ConfigMap Scheduler Config </Summary>

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: default-scheduler-config
  namespace: inf-demo-gpu
data:
  default-scheduler: |
    apiVersion: llm-d.ai/v1alpha1
    kind: EndpointPickerConfig
    plugins:
      - type: queue-scorer
      - type: kv-cache-utilization-scorer
      - type: prefix-cache-scorer
      - type: no-hit-lru-scorer
    schedulingProfiles:
      - name: default
        plugins:
          - pluginRef: queue-scorer
            weight: 2
          - pluginRef: kv-cache-utilization-scorer
            weight: 2
          - pluginRef: prefix-cache-scorer
            weight: 3
          - pluginRef: no-hit-lru-scorer
            weight: 2
```

And then reference it from the `LLMInferenceService`, such as:

```yaml
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  annotations:
    opendatahub.io/model-type: generative
    openshift.io/display-name: Tiny Granite
  name: granite-tiny-gpu
  namespace: inf-demo-gpu
  labels:
    opendatahub.io/dashboard: 'true'
spec:
  model:
    name: granite-tiny-gpu
    uri: 'oci://registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic:3.0'
  router:
    scheduler:
      config:
        ref:
          name: default-scheduler-config # ConfigMap name
          key: default-scheduler         # ConfigMap key
  template:
    containers:
      - name: main
        resources:
          limits:
            cpu: '4'
            memory: 24Gi
            nvidia.com/gpu: '1'
          requests:
            cpu: '2'
            memory: 8Gi
            nvidia.com/gpu: '1'
```
</details>

### Extended Scheduler Plugins

The plugins that are available to you are depending on the version of llm-d you have. Info about this was mentioned in the [Overview section](../overview/index.md#what-llm-d-version-do-i-have)

Ensuring you're on the correct version of the llm-d docs, you can see a subsection of the plugins available to you in the [llm-d documentation](https://llm-d.ai/docs/0.9/architecture/core/router/epp/scheduling#concrete-plugins).

## Configuring flow control

> [!WARNING]
> Flow Control is **Technology Preview** in RHOAI 3.5. For information on how to enable it, see [Configuring Flow Control](#configuring-flow-control).

Flow control adds priority-based queuing and saturation protection to the EPP's Flow Control layer. This is not configured by default.

Use it when:

- Several tenants with different SLAs share the same GPU infrastructure.
- You need to guarantee latency for interactive workloads but allow batch jobs to soak up spare capacity.
- You want to protect critical workloads from noisy-neighbour effects.

If you only have one workload type with uniform SLAs, flow control adds unnecessary complexity — skip it.

### Enabling flow control

Flow control is configured in the same `EndPointPickerConfig` block as the scheduler plugins - you can apply it with either method, inline or via a configMap. Here's an example of what it looks like:

<details>
<summary> EPP Flow Control Config </summary>

```yaml

apiVersion: llm-d.ai/v1alpha1
kind: EndpointPickerConfig
featureGates:
  - "flowControl"
flowControl:
  saturationDetector:
    pluginRef: utilization-detector
plugins:
  - name: utilization-detector
    type: utilization-detector
    parameters:
      queueDepthThreshold: 5     # Default value
      kvCacheUtilThreshold: 0.8  # Default value
      metricsStalenessThreshold: 200ms
```

Both `queueDepthThreshold` and `kvCacheUtilThreshold` control when the pool is considered saturated. Lowering `queueDepthThreshold` toward 1 for maximum fairness, or raise it toward your model server's max batch size for maximum throughput.

</details>

### Defining priority tiers

Flow control routes by priority using `InferenceObjective` resources. Higher integers are higher priority; negative values are sheddable (queued and dispatched last).

<details>
<summary> InferenceObjective Example </summary>

```yaml
apiVersion: llm-d.ai/v1alpha2
kind: InferenceObjective
metadata:
  name: critical-tenant
  namespace: inf-demo-gpu  # Must be the same namespace as where the model is deployed.
spec:
  priority: 100
  poolRef:
    group: llm-d.ai
    kind: InferencePool
    name: granite-tiny-gpu-inference-pool
```
</details>

| Tier | Priority | Use case |
| --- | --- | --- |
| Critical | 100 | Interactive applications |
| Standard | 0 (default) | Standard API calls |
| Sheddable | -1 | Batch workloads |

### Gotchyas

#### Naming `InferenceObjectives` 

Flow control relies on the Gateway's `AuthPolicy` injecting the `x-gateway-inference-objective` header into the request, and assigning it the value of the `InferenceObject`. This is then read to determine the priority.

The value of this header, is based on how you authenticate to the model, so, the name of the `InferenceObjective` **must** correlate. 

If you're authenticating via;
  - Service account token - the `InferenceObject` must be named the same as the namespace of the service account.
  - User tokens - the `InferenceObject` must be named "authenticated".
  - Anonymous requests - the `InferenceObject` must be named "unauthenticated".

### Full Demonstration

A demonstration of llm-d's flowcontrol capabilities, with deployable manifests, can be found in the [llm-d-flowcontrol git repo](https://github.com/rh-aiservices-bu/llm-d-flowcontrol/tree/main).