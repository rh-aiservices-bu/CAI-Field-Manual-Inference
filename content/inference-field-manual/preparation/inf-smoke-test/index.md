---
title: Inference smoke test
description: A known-good starting point, early. Confirm the environment works before building on it.
weight: 10
icon: fa-solid fa-vial
---
This section is focussed on confirming that your current environment is in a known good state before we address anything else. In aid of this, the [smoke test script](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/blob/main/scripts/inf-smoke-test.sh) is included in this repo.

The smoke test does **not** provision an environment to a known-good state. See the [Pre Reqs](#pre-reqs) below for what's expected to exist before running the script.

> [!NOTE]
> For directions on installing Red Hat OpenShift AI, please refer to the [Red Hat Documentation](https://docs.redhat.com/en/documentation/red_hat_openshift_ai/latest/install-rhoai_3_install_and_deploy_openshift_ai_in_connected_environments).

## Pre Reqs

- `oc` logged in to the target cluster with `cluster-admin` permissions (`oc whoami` succeeds).
- RHOAI already installed, with a `DataScienceCluster` present.
- At least one node labelled `nvidia.com/gpu.present=true`, for the GPU model check.
- Outbound image pulls allowed for `ghcr.io/llm-d/llm-d-inference-sim`, `registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic`, and `registry.redhat.io/rhaii/vllm-cuda-rhel9`.
- `curl` available locally.
- If RHOAI MaaS is enabled: permission to create a `MaaSModelRef`, `MaaSAuthPolicy`, and `MaaSSubscription`, and to provision a MaaS API key. The `MaaSAuthPolicy`/`MaaSSubscription` live in the cluster's shared MaaS tenant namespace (not `inf-smoke-test`); the script names them uniquely and deletes them on exit, but it is touching shared state, not just its own namespace.

## What it tests

- Infrastructure health - Environment, Node health, Operator health
- Stack configuration - Whether models will be deployed with RHOAI MaaS or RHOAI basic, plus discovery of the base inference gateway.
- AI inference gateway - Confirm the base `Gateway` (e.g. `openshift-ai-inference` or `data-science-gateway` in `openshift-ingress`, depending on the stack) is `Accepted`/`Programmed`. This is the default, non-MaaS entrypoint models attach to.
- Deploy a simulator model - Create a temporary CPU-Only model and wait until it's Ready.
- Deploy a small GPU model - Create a small temporary GPU model and wait until it's Ready.
- Inference request - Ensure inference requests work, both external and internal from the environment. When MaaS governs the model, these direct checks are skipped — the MaaS gateway request (below) is the source of truth on those stacks.
- MaaS gateway request - If RHOAI MaaS is enabled, additionally provision a MaaS API key and send a request through the MaaS gateway, to prove that path through MaaS governance. When present, direct inference checks are skipped as the raw gateway route is intercepted by the MaaS AuthPolicy.
- Checks metrics - Ensure metrics are being accurately collected about the model. Skipped automatically when user workload monitoring has no scrape infrastructure (no Prometheus in `openshift-user-workload-monitoring`), as PodMonitors cannot be scraped — common on lightweight/SNO clusters where only the platform Prometheus exists.

The script auto-detects the base gateway name: it checks `openshift-ai-inference` then `data-science-gateway` in `openshift-ingress`, using whichever exists. Override with `INFERENCE_GATEWAY_NAME` / `INFERENCE_GATEWAY_NS` env vars if your stack uses a different gateway.

> [!NOTE]
> The script checks health; it doesn't install anything. Any issues will be flagged, but not fixed automatically.

## Run inf-smoke-test.sh

```bash
git clone https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference.git
cd CAI-Field-Manual-Inference
```

```bash
./scripts/inf-smoke-test.sh [--no-cleanup]
```

Pass `--no-cleanup` to leave the `inf-smoke-test` namespace and its models running afterwards, in case you want to poke around; by default the script deletes the namespace on exit, pass or fail.

## Expected Output

> [!NOTE]
> Execution takes about 10 minutes.

Everything working (with GPU node and full UWM Prometheus):

> [!NOTE]
> On lightweight/SNO clusters without a GPU node and without user workload monitoring, expect two additional INFO lines — `Skipping direct … (MaaS-governed)` and `Skipping metrics check …` — and a `GPU model: FAIL` (see below). Those are expected; the cluster is healthy.

```
[INFO] Checking prerequisites...
[ OK ] oc CLI present, logged in as admin against https://api.ocp.example.com:6443
[INFO] Checking node health...
[ OK ] 8 node(s), all Ready
[INFO] Checking cluster operator health...
[ OK ] no cluster operators report Degraded=True
[INFO] Checking Red Hat OpenShift AI (RHOAI) operator health...
[ OK ] clusterserviceversion.operators.coreos.com/rhods-operator.3.5.4 phase is Succeeded
[INFO] Checking DataScienceCluster readiness...
[ OK ] datasciencecluster.datasciencecluster.opendatahub.io/default-dsc Ready condition is True
[INFO] Checking stack configuration...
[ OK ] stack: RHOAI with Models-as-a-Service (MaaS) enabled
[INFO] Inference gateway: openshift-ingress/openshift-ai-inference
[INFO] Checking the AI inference gateway (Gateway/openshift-ai-inference in openshift-ingress)...
[ OK ] Gateway/openshift-ai-inference in openshift-ingress is Accepted and Programmed
[INFO] Deploying CPU-only simulator model (cpu-simulator)...
[ OK ] LLMInferenceService/cpu-simulator is Ready
[INFO] Deploying small GPU model (granite-tiny-gpu)...
[ OK ] LLMInferenceService/granite-tiny-gpu is Ready
[INFO] Checking inference requests (external and internal)...
[INFO] Skipping direct external inference check (MaaS-governed — see MaaS gateway check)
[INFO] Skipping direct internal inference check (MaaS-governed — see MaaS gateway check)
[INFO] Checking inference request through the MaaS gateway...
[ OK ] MaaS gateway inference request to https://<maas-gateway-host> for publishers/inf-smoke-test/models/facebook/opt-125m returned HTTP 200
[INFO] Checking that model metrics are being collected...
[ OK ] vllm:num_requests_running metric found for cpu-simulator in namespace inf-smoke-test

[ OK ] smoke test passed so far
```

> [!NOTE]
> The GPU model step can take up to ~12 minutes on a cold node (pulling the modelcar and the vLLM image); it's fast on subsequent runs once those images are cached.

> [!NOTE]
> The MaaS gateway step only runs when stack configuration detects MaaS is enabled; on RHOAI basic it's skipped entirely.

Something broken: here the GPU model didn't come up in time, but the script keeps going and still reports everything else:

```
[INFO] Checking the AI inference gateway (Gateway/openshift-ai-inference in openshift-ingress)...
[ OK ] Gateway/openshift-ai-inference in openshift-ingress is Accepted and Programmed
[INFO] Deploying small GPU model (granite-tiny-gpu)...
[FAIL] LLMInferenceService/granite-tiny-gpu did not become Ready within 900s
[INFO] Checking inference requests (external and internal)...
[INFO] Skipping direct external inference check (MaaS-governed — see MaaS gateway check)
[INFO] Skipping direct internal inference check (MaaS-governed — see MaaS gateway check)
[INFO] Checking inference request through the MaaS gateway...
[ OK ] MaaS gateway inference request to https://<maas-gateway-host> for publishers/inf-smoke-test/models/facebook/opt-125m returned HTTP 200
[INFO] Checking that model metrics are being collected...
[INFO] Skipping metrics check — no Prometheus in openshift-user-workload-monitoring (only k8s Prometheus present; PodMonitors not scraped on this cluster)

[FAIL] smoke test FAILED — see above for details
```

Every `[FAIL]` line also prints the relevant `oc` output (conditions, events, or HTTP status) straight to stderr, so the cause is visible without re-running anything by hand. The script exits non-zero if anything failed.


