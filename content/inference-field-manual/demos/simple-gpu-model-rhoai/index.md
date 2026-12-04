---
title: Simple GPU model on RHOAI
description: Demo serving a simple model served on GPU, on RHOAI.
weight: 20
icon: fa-solid fa-microchip
---
Two sizes are covered here: a tiny model that fits on most GPUs, and a larger one for readers with bigger cards to spare. Pick whichever matches your hardware — both follow the same deploy/verify shape.

## Pre-reqs

- `oc` logged in to the target cluster.
- The [inference smoke test](../../preparation/inf-smoke-test/) has passed — this confirms RHOAI, the `DataScienceCluster`, and other technical components are all in a known-good state.

## Automated Deployment

The [`deploy-simple-gpu-model.sh`](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/blob/main/scripts/deploy-simple-gpu-model.sh) script applies the same `LLMInferenceService` as the manual steps below, waits for it to become `Ready`, and takes four optional flags:

```bash
./scripts/deploy-simple-gpu-model.sh [--model granite|phi-4] [--replicas N] [--enable-llmd] [--enable-maas]
```

- `--model granite|phi-4` — which model to deploy (default: `granite`, i.e. Option A below).
- `--replicas N` — number of replicas (default: `1`).
- `--enable-llmd` — add `router.scheduler: {}` so the model is scheduled via llm-d.
- `--enable-maas` — route through `maas-default-gateway` instead of the plain route (needs RHOAI MaaS enabled).

With no flags, the deployed manifest is identical to the Option A (Granite) manifest in "Manual Deployment" below.

## Manual Deployment

First, we need to create a project for these to live in. 

```bash
oc new-project inf-demo-gpu
```

> [!NOTE]
> Both models are pulling at runtime rather than storing the weights — the first start will take longer while the ~14GB of weights download. See [Choosing storage](../../preparation/choosing-storage/) for faster alternatives (i.e. PVC) once you've settled on a model.

### Option A: fits most GPUs — Granite 4.0-h-tiny

The same ~1B-param modelcar the [inference smoke test](../../preparation/inf-smoke-test/) uses to confirm GPU inference works. This will fit in pretty much all modern GPU VRAM sizes.

```bash
cat <<EOF | oc apply -f -
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  annotations:
    openshift.io/display-name: "Tiny Granite"
    opendatahub.io/model-type: generative
    security.opendatahub.io/enable-auth: "true"
  labels:
    opendatahub.io/dashboard: "true"
    opendatahub.io/genai-asset: "true"
  name: granite-tiny-gpu
  namespace: inf-demo-gpu
spec:
  model:
    name: granite-tiny-gpu
    uri: 'oci://registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic:3.0'
  replicas: 1
  router:
    gateway: {}
    route: {}
#    scheduler: {} # Uncomment this to deploy the model with the llm-d framework.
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
    tolerations:
      - effect: NoSchedule
        key: nvidia.com/gpu
        operator: Exists
EOF
```

### Option B: bigger GPUs — Phi-4 (14B, FP8)

For a GPU with at least 24GB vRAM (e.g. L40S, A10, A100), [Phi-4](https://huggingface.co/RedHatAI/phi-4-FP8-dynamic) quantized to FP8 gives a noticeably more capable model while still fitting on a single card.

```bash
cat <<EOF | oc apply -f -
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: phi-4-gpu
  namespace: inf-demo-gpu
  annotations:
    openshift.io/display-name: "RedHatAI Phi-4 FP8"
    opendatahub.io/model-type: generative
    security.opendatahub.io/enable-auth: "true"
  labels:
    opendatahub.io/dashboard: "true"
    opendatahub.io/genai-asset: "true"
spec:
  model:
    name: phi-4-fp8
    uri: 'hf://RedHatAI/phi-4-FP8-dynamic'
  replicas: 1
  router:
    gateway: {}
    route: {}
#    scheduler: {} # Uncomment this to deploy the model with the llm-d framework.
  template:
    containers:
      - name: main
        resources:
          limits:
            cpu: '8'
            memory: 24Gi
            nvidia.com/gpu: '1'
          requests:
            cpu: '4'
            memory: 8Gi
            nvidia.com/gpu: '1'
    tolerations:
      - effect: NoSchedule
        key: nvidia.com/gpu
        operator: Exists
EOF
```

## Verify

Swap in whichever service name you deployed (`granite-tiny-gpu` or `phi-4-gpu`):

```bash
oc wait --for=condition=Ready llminferenceservice/granite-tiny-gpu -n inf-demo-gpu --timeout=900s
```

Expected output:

```
llminferenceservice.serving.kserve.io/granite-tiny-gpu condition met
```

Send an inference request. Remember to change the `MODEL` variable if you've deployed phi-4:

```bash
MODEL="granite-4-tiny"
URL="$(oc get llminferenceservice/${MODEL} -n inf-demo-gpu -o jsonpath='{.status.url}')"
BODY=$(printf '{"model":"%s","messages":[{"role":"user","content":"Say hello in one sentence."}],"max_tokens":30}' "${MODEL}")

curl -s "${URL}/v1/chat/completions" \
  -H "Authorization: Bearer $(oc whoami -t)" \
  -H "Content-Type: application/json" \
  -d ${BODY}
```

Expected output: HTTP 200 with a `choices[0].message.content` string in the response body.

## Accessing the Model via MaaS

If you want to make the model accessible via MaaS, you can change the CRs above to reference specifically the MaaS Gateway.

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