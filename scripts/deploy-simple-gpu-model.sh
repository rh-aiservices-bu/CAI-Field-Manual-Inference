#!/usr/bin/env bash
# deploy-simple-gpu-model.sh — deploy the Simple GPU model demo's
# LLMInferenceService (see content/inference-field-manual/demos/simple-gpu-model-rhoai/index.md
# "Manual Deployment" section, which this mirrors exactly by default),
# optionally wiring it up for llm-d scheduling and/or the MaaS gateway.
#
# Usage: ./deploy-simple-gpu-model.sh [--model granite|phi-4] [--replicas N] [--enable-llmd] [--enable-maas]
#   --model granite|phi-4   Which model to deploy (default: granite).
#                             granite = Granite 4.0-h-tiny FP8 — fits most GPUs.
#                             phi-4   = Phi-4 FP8 (14B) — needs >=24GB vRAM.
#   --replicas N            Number of replicas to deploy (default: 1).
#   --enable-llmd           Add `router.scheduler: {}` so the model is scheduled via llm-d.
#   --enable-maas           Route through maas-default-gateway instead of the
#                            plain route (requires RHOAI MaaS enabled on the cluster).
#
# With no flags, the applied manifest is identical to the Option A (Granite)
# manifest in the doc's "Manual Deployment" section.
set -euo pipefail

NAMESPACE="${NAMESPACE:-inf-demo-gpu}"
MODEL="granite"
REPLICAS=1
ENABLE_LLMD=false
ENABLE_MAAS=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --model)
      MODEL="$2"
      shift 2
      ;;
    --replicas)
      REPLICAS="$2"
      shift 2
      ;;
    --enable-llmd)
      ENABLE_LLMD=true
      shift
      ;;
    --enable-maas)
      ENABLE_MAAS=true
      shift
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

info() { printf '[INFO] %s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*" >&2; }

# Per-model settings, taken straight from the doc's Option A/B manifests — no
# container image is pinned for either, since RHOAI auto-applies a vLLM-CUDA
# preset for the detected GPU hardware.
case "${MODEL}" in
  granite)
    SERVICE_NAME="granite-tiny-gpu"
    MODEL_NAME="granite-tiny-gpu"
    MODEL_URI="oci://registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic:3.0"
    DISPLAY_NAME="Tiny Granite"
    LIMITS_CPU="4"
    LIMITS_MEMORY="24Gi"
    REQUESTS_CPU="2"
    REQUESTS_MEMORY="8Gi"
    ;;
  phi-4)
    SERVICE_NAME="phi-4-gpu"
    MODEL_NAME="phi-4-fp8"
    MODEL_URI="hf://RedHatAI/phi-4-FP8-dynamic"
    DISPLAY_NAME="RedHatAI Phi-4 FP8"
    LIMITS_CPU="8"
    LIMITS_MEMORY="24Gi"
    REQUESTS_CPU="4"
    REQUESTS_MEMORY="8Gi"
    ;;
  *)
    fail "unknown --model '${MODEL}' — expected 'granite' or 'phi-4'"
    exit 1
    ;;
esac

if ! oc get namespace "${NAMESPACE}" >/dev/null 2>&1; then
  info "Creating namespace ${NAMESPACE}..."
  oc create namespace "${NAMESPACE}" >/dev/null
fi

# router.gateway.refs only appears with --enable-maas; otherwise router stays
# exactly as it is in the doc's plain manifest (gateway: {}).
if [[ "${ENABLE_MAAS}" == true ]]; then
  router_block="    gateway:
      refs:
        - name: maas-default-gateway
          namespace: openshift-ingress
    route: {}"
else
  router_block="    gateway: {}
    route: {}"
fi

# scheduler nests under router (alongside gateway/route), and is only added
# at all with --enable-llmd — this is the uncommented form of the doc's
# `#    scheduler: {}` line.
if [[ "${ENABLE_LLMD}" == true ]]; then
  router_block="${router_block}
    scheduler: {}"
fi

info "Deploying ${SERVICE_NAME} (model=${MODEL}, replicas=${REPLICAS}, llm-d=${ENABLE_LLMD}, maas=${ENABLE_MAAS})..."

if ! cat <<EOF | oc apply -f -
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  annotations:
    openshift.io/display-name: "${DISPLAY_NAME}"
    opendatahub.io/model-type: generative
    security.opendatahub.io/enable-auth: "true"
  labels:
    opendatahub.io/dashboard: "true"
    opendatahub.io/genai-asset: "true"
  name: ${SERVICE_NAME}
  namespace: ${NAMESPACE}
spec:
  model:
    name: ${MODEL_NAME}
    uri: '${MODEL_URI}'
  replicas: ${REPLICAS}
  router:
${router_block}
  template:
    containers:
      - name: main
        resources:
          limits:
            cpu: '${LIMITS_CPU}'
            memory: ${LIMITS_MEMORY}
            nvidia.com/gpu: '1'
          requests:
            cpu: '${REQUESTS_CPU}'
            memory: ${REQUESTS_MEMORY}
            nvidia.com/gpu: '1'
    tolerations:
      - effect: NoSchedule
        key: nvidia.com/gpu
        operator: Exists
EOF
then
  fail "failed to apply LLMInferenceService/${SERVICE_NAME}"
  exit 1
fi

if ! oc wait --for=condition=Ready "llminferenceservice/${SERVICE_NAME}" -n "${NAMESPACE}" --timeout=900s >/dev/null 2>&1; then
  fail "LLMInferenceService/${SERVICE_NAME} did not become Ready within 900s"
  oc get "llminferenceservice/${SERVICE_NAME}" -n "${NAMESPACE}" -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}' >&2 || true
  exit 1
fi

ok "LLMInferenceService/${SERVICE_NAME} is Ready"
