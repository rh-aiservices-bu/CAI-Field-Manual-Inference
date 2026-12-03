---
title: Overview
description: What llm-d is and how it fits into the stack.
weight: 10
icon: fa-solid fa-circle-info
---
## What llm-d is (briefly)

llm-d is a Kubernetes-native framework that speeds up distributed LLM inference at scale. It is able to orchestrate several model server pods, allowing key optimisations so you can serve high scale production traffic efficiently and reliably.

> [!WARNING]
> llm-d is NOT an alternative to vLLM. It is a framework _around_ vLLM, that extends it.

## What is llm-d to Red Hat AI Enterprise

Functionally, llm-d acts as a router pod to your "inference pods". The secret sauce is in the real time metrics it gathers from the inference pods:

- KV cache utilisation - Requests are routed to model server replicas with more available memory.
- Queue depth - Avoid overloaded or currently busy replicas.
- Prefix cache locality - Requests can be routed to model server replicas that already have relevant KV cache entries, thereby increasing "cache-hits" and reducing latency by removing repeated prefill computation. 

All of this information comes together and is used to determine the optimal model replica to schedule a request to, resulting in a very intelligent LLM-aware request routing system.

## What llm-d version do I have?

An up to date mapping of llm-d version to GA RHOAI + RHAII releases can be found [in this Red Hat KB article](https://access.redhat.com/kb/llm-d_components), along with the supportability of different llm-d Well-Lit Paths.

| RHOAI Version | RHAII Version | [llm-d upstream version](https://github.com/llm-d/llm-d/releases) |
|---|---|---|
| 3.5 | 3.5 | 0.9 |
| 3.4 | 3.4 | 0.6 |
| 3.3 | 3.3 | 0.4 |
| 2.25 | 3.2.2 | 0.2 |

## How do I enable llm-d in RHOAI?

> [!NOTE]
> llm-d can only be utilised, in  supported way, with models deployed on RHOAI with an `LLMInferenceService` object.

llm-d is enabled in your models when the `.spec.router.scheduler` dictionary is **defined**, in the `LLMInferenceService` object. 

Even when the dictionary is empty, the llm-d router pod will still spin up. For instance, deploying this:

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
  replicas: 1
  router:
    gateway: {}
    route: {}
    scheduler: {} # <=== Here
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

..spins up the router pod in the namespace.

```bash
oc get pods -n inf-demo-gpu
```
```bash
NAME                                                       READY   STATUS    RESTARTS      AGE
granite-tiny-gpu-kserve-6bd5688d6-29hcw                    2/2     Running   0             49m
granite-tiny-gpu-kserve-router-scheduler-7c45674b6-5m29k   1/1     Running   0             49m
```