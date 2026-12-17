---
title: Small CPU model on RHOAI
description: Demo of a small model served on CPU.
weight: 10
icon: fa-solid fa-microchip
---
A CPU-only deployment needs no GPU node, so it's the quickest way to prove the deploy → route → inference path end to end. This walks through serving [Qwen3-0.6B](https://huggingface.co/Qwen/Qwen3-0.6B), which is small enough to run comfortably on CPU, with vLLM.

For a demonstration on serving models with CPU to address a specific business case, check out the ["Serve a Lightweight HR assistant" Quickstart](https://docs.redhat.com/en/learn/ai-quickstarts/rh-llm-cpu-serving)! 

## Pre-reqs

- `oc` logged in to the target cluster.
- The [inference smoke test](../../preparation/inf-smoke-test/) has passed, confirming RHOAI, the `DataScienceCluster`, and other technical components are all in a known-good state.

## Automated Deployment

The [`deploy-small-cpu-model.sh`](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/blob/main/scripts/deploy-small-cpu-model.sh) script applies the same `LLMInferenceService` as the manual steps below, waits for it to become `Ready`, and takes three optional flags:

```bash
./scripts/deploy-small-cpu-model.sh [--replicas N] [--enable-llmd] [--enable-maas]
```

- `--replicas N`: number of replicas (default: `1`).
- `--enable-llmd`: add `router.scheduler: {}` so the model is scheduled via llm-d.
- `--enable-maas`: route through `maas-default-gateway` instead of the plain route (needs RHOAI MaaS enabled).

With no flags, the deployed manifest is identical to the one in "Manual Deploy" below, except for the `vllm-cpu-rhel9` image tag: the script reads the installed RHOAI version (`rhods-operator` CSV) and uses its major.minor as the tag, rather than a hardcoded version.

## Manual Deployment

This is how you can deploy the CPU model manually, if you wanted to understand how it worked. 

The below manifest will deploy a CPU model with a single replica, **without** llm-d and **without** Models-as-a-Service (MaaS) enabled.

```bash
oc new-project inf-demo-cpu
```

```bash
cat <<EOF | oc apply -f -
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: qwen3-06b-cpu
  namespace: inf-demo-cpu
spec:
  model:
    name: qwen3-06b-cpu
    uri: 'hf://qwen/qwen3-0.6b'
  replicas: 1
  router:
    gateway: {}
    route: {}
#    scheduler: {}  # This will deploy the model with llm-d routing
  template:
    containers:
      - env:
          - name: VLLM_CPU_KVCACHE_SPACE
            value: '6'
        image: 'registry.redhat.io/rhaii/vllm-cpu-rhel9:3.5'
        name: main
        resources:
          limits:
            cpu: '4'
            memory: 12Gi
          requests:
            cpu: '4'
            memory: 12Gi
    tolerations:
      - effect: NoSchedule
        key: nvidia.com/gpu
        operator: Exists
EOF
```

> [!NOTE]
> Check the RHOAI version your cluster has installed (`oc get csv -n redhat-ods-operator`) and match the image tag. `3.5` is a reference point, not necessarily the latest.

## Verify

```bash
oc wait --for=condition=Ready llminferenceservice/qwen3-06b-cpu -n inf-demo-cpu --timeout=300s
```

Expected output:

> [!NOTE]
> It takes around 4-5 minutes for the CPU model to be pulled and stood up.

```
llminferenceservice.serving.kserve.io/qwen3-0-6b-cpu condition met
```

Send an inference request:

```bash
URL="$(oc get llminferenceservice/qwen3-0-6b-cpu -n inf-demo-cpu -o jsonpath='{.status.url}')"

curl -s "${URL}/v1/chat/completions" \
  -H "Authorization: Bearer $(oc whoami -t)" \
  -H "Content-Type: application/json" \
  -d '{"model":"qwen3-06b-cpu","messages":[{"role":"user","content":"Say hello in one sentence."}],"max_tokens":30}'
```

Expected output: HTTP 200 with a `choices[0].message.content` string in the response body.

## Accessing the Model via MaaS

If you want to make the model accessible via MaaS, you can change the CR above to reference specifically the MaaS Gateway.

```yaml
  router:
    gateway:
      refs:
        - name: maas-default-gateway
          namespace: openshift-ingress
    route: {}"
```

To inference with the model in this state, you will need to create a MaaS Subscription and API key to authenticate with the model. The endpoint will also change to be the generic MaaS one. More details can be found either in the [docs](https://docs.redhat.com/en/documentation/red_hat_openshift_ai_self-managed/3.5/html-single/govern_llm_access_with_models-as-a-service/index#use-models-as-a-service_maas-deploy) or the [MaaS Field Manual](https://rh-aiservices-bu.github.io/CAI-Field-Manual-MaaS/).

## Running GuideLLM against the model

Information on how you can run GuideLLM against this model is in the [Performance Benchmark section](../../observability/performance-benchmarking/index.md#use-against-the-demo-models).