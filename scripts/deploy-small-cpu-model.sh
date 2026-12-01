#!/usr/bin/env bash
# deploy-small-cpu-model.sh — deploy the Small CPU model demo's
# LLMInferenceService (see content/inference-field-manual/demos/small-cpu-model-rhoai/index.md
# "Manual Deploy" section, which this mirrors exactly by default), optionally
# wiring it up for llm-d scheduling and/or the MaaS gateway.
#
# Usage: ./deploy-small-cpu-model.sh [--replicas N] [--enable-llmd] [--enable-maas]
#   --replicas N     Number of replicas to deploy (default: 1).
#   --enable-llmd    Add `scheduler: {}` so the model is scheduled via llm-d.
#   --enable-maas    Route through maas-default-gateway instead of the plain
#                     route (requires RHOAI MaaS enabled on the cluster).
#
# With neither flag set, the applied manifest is identical to the one in the
# doc's "Manual Deploy" section, except the vllm-cpu-rhel9 image tag, which is
# detected from the installed RHOAI version rather than hardcoded (see
# detect_image_tag below).
set -euo pipefail

NAMESPACE="${NAMESPACE:-inf-demo-cpu}"
MODEL_NAME="qwen3-06b-cpu"
REPLICAS=1
ENABLE_LLMD=false
ENABLE_MAAS=false
FALLBACK_IMAGE_TAG="3.5"

while [[ $# -gt 0 ]]; do
  case "$1" in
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

# vllm-cpu-rhel9 is tagged by RHOAI major.minor (e.g. 3.5, 3.6) — read the
# installed rhods-operator CSV version the same way inf-smoke-test.sh does,
# and use its major.minor as the image tag. Falls back to FALLBACK_IMAGE_TAG
# if the CSV can't be found or parsed, so the script still runs somewhere
# without RHOAI installed (e.g. a dry run against a recorded manifest).
detect_image_tag() {
  local rhoai_csv rhoai_version

  rhoai_csv="$(oc get csv -n redhat-ods-operator -o name 2>/dev/null | grep '^clusterserviceversion.operators.coreos.com/rhods-operator' | head -n1)"

  if [[ -z "${rhoai_csv}" ]]; then
    fail "no rhods-operator ClusterServiceVersion found in redhat-ods-operator — defaulting image tag to ${FALLBACK_IMAGE_TAG}"
    echo "${FALLBACK_IMAGE_TAG}"
    return
  fi

  rhoai_version="$(oc get -n redhat-ods-operator "${rhoai_csv}" -o jsonpath='{.spec.version}' 2>/dev/null)"

  if [[ ! "${rhoai_version}" =~ ^[0-9]+\.[0-9]+ ]]; then
    fail "could not parse a version from ${rhoai_csv} (got '${rhoai_version}') — defaulting image tag to ${FALLBACK_IMAGE_TAG}"
    echo "${FALLBACK_IMAGE_TAG}"
    return
  fi

  echo "${rhoai_version}" | cut -d. -f1,2
}

IMAGE_TAG="$(detect_image_tag)"
info "Using vllm-cpu-rhel9:${IMAGE_TAG}"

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

# scheduler is a sibling of router/model/replicas/template under spec, and is
# only added at all with --enable-llmd — omitted entirely otherwise, same as
# the doc's plain manifest.
scheduler_block=""
if [[ "${ENABLE_LLMD}" == true ]]; then
  scheduler_block="
  scheduler: {}"
fi

info "Deploying ${MODEL_NAME} (replicas=${REPLICAS}, llm-d=${ENABLE_LLMD}, maas=${ENABLE_MAAS})..."

if ! cat <<EOF | oc apply -f -
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: ${MODEL_NAME}
  namespace: ${NAMESPACE}
spec:
  model:
    name: ${MODEL_NAME}
    uri: 'hf://qwen/qwen3-0.6b'
  replicas: ${REPLICAS}
  router:
${router_block}${scheduler_block}
  template:
    containers:
      - env:
          - name: VLLM_CPU_KVCACHE_SPACE
            value: '6'
        image: 'registry.redhat.io/rhaii/vllm-cpu-rhel9:${IMAGE_TAG}'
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
then
  fail "failed to apply LLMInferenceService/${MODEL_NAME}"
  exit 1
fi

if ! oc wait --for=condition=Ready "llminferenceservice/${MODEL_NAME}" -n "${NAMESPACE}" --timeout=600s >/dev/null 2>&1; then
  fail "LLMInferenceService/${MODEL_NAME} did not become Ready within 600s"
  oc get "llminferenceservice/${MODEL_NAME}" -n "${NAMESPACE}" -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}' >&2 || true
  exit 1
fi

ok "LLMInferenceService/${MODEL_NAME} is Ready"
