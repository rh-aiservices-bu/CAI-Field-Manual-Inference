#!/usr/bin/env bash
# benchmark-demo-models.sh — run GuideLLM against whichever demo model(s)
# from content/inference-field-manual/demos/ are currently deployed and
# Ready (see small-cpu-model-rhoai/index.md and simple-gpu-model-rhoai/index.md).
#
# Unlike the guidellm-job reference this is based on
# (https://github.com/rh-aiservices-bu/rhoai-community-dashboards/tree/main/validation/guidellm-job),
# the run itself isn't configurable per-invocation — each demo always uses the
# same fixed `concurrent` profile, so there's nothing to tune on the command
# line. What *is* auto-detected is which demo(s) to run against: the script
# checks all three known demo services and benchmarks every one that's
# deployed and Ready, skipping the rest.
#
# The CPU demo gets its own lighter profile than the GPU demos: a CPU-served
# 0.6B model tops out around 0.1-0.2 req/s regardless of concurrency (no
# extra cores to exploit), so the GPU demos' streams=1,4,8,16/max_requests=40
# setup mostly produces timed-out, incomplete requests on it instead of more
# data. streams=1,2,4/max_requests=15 comfortably completes at every level.
#
# Each run is a short-lived OpenShift Job (ghcr.io/vllm-project/guidellm)
# that targets the LLMInferenceService's external gateway address
# (`status.url` — this is the external gateway regardless of whether MaaS is
# enabled), so traffic takes the same path a real client's would.
#
# Usage: ./benchmark-demo-models.sh [--cleanup]
#   --cleanup   Delete each benchmark Job after its logs are printed
#               (default: leave Jobs in place for later inspection).
set -euo pipefail

CLEANUP=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cleanup) CLEANUP=true; shift ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

info() { printf '[INFO] %s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*" >&2; }

GUIDELLM_IMAGE="ghcr.io/vllm-project/guidellm:v0.8.1"

# namespace|service|tokenizer|streams|max_requests|max_duration_seconds — the
# three LLMInferenceServices the demo docs deploy. model name and whether auth
# is required are read live from each CR rather than hardcoded here, since
# those are already authoritative on-cluster.
DEMOS=(
  "inf-demo-cpu|qwen3-06b-cpu|Qwen/Qwen3-0.6B|1,2,4|15|150"
  "inf-demo-gpu|granite-tiny-gpu|ibm-granite/granite-4.0-h-tiny|1,4,8,16|40|120"
  "inf-demo-gpu|phi-4-gpu|RedHatAI/phi-4-FP8-dynamic|1,4,8,16|40|120"
)

# Discover which demos are deployed and Ready before spinning up any pod —
# the whole point of this check is to avoid paying for a GuideLLM Job against
# a model that isn't actually serving yet.
found=()
for demo in "${DEMOS[@]}"; do
  IFS='|' read -r ns svc tokenizer streams max_requests max_duration <<<"${demo}"

  if ! oc get "llminferenceservice/${svc}" -n "${ns}" >/dev/null 2>&1; then
    info "${svc} (${ns}) not deployed — skipping"
    continue
  fi

  ready="$(oc get "llminferenceservice/${svc}" -n "${ns}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)"
  if [[ "${ready}" != "True" ]]; then
    info "${svc} (${ns}) deployed but not Ready — skipping"
    continue
  fi

  ok "${svc} (${ns}) is Ready"
  found+=("${demo}")
done

if [[ ${#found[@]} -eq 0 ]]; then
  fail "no demo models are deployed and Ready — deploy one first, see"
  fail "content/inference-field-manual/demos/small-cpu-model-rhoai/ or"
  fail "content/inference-field-manual/demos/simple-gpu-model-rhoai/"
  exit 1
fi

# Run sequentially: these demo clusters are sized for one model's worth of
# load at a time, and interleaved Job logs would be hard to read anyway.
for entry in "${found[@]}"; do
  IFS='|' read -r ns svc tokenizer streams max_requests max_duration <<<"${entry}"
  job_name="guidellm-bench-${svc}"

  model_name="$(oc get "llminferenceservice/${svc}" -n "${ns}" -o jsonpath='{.spec.model.name}')"
  target_url="$(oc get "llminferenceservice/${svc}" -n "${ns}" -o jsonpath='{.status.url}')"

  # The shared external gateway (e.g. openshift-ai-inference or data-science-gateway
  # depending on the stack) enforces auth regardless of the per-model
  # security.opendatahub.io/enable-auth annotation, so always send a token —
  # harmless if the gateway doesn't require it for a given route.
  token="$(oc whoami -t)"

  info "Benchmarking ${svc} (${ns}) via ${target_url} ..."

  oc delete job "${job_name}" -n "${ns}" --ignore-not-found >/dev/null

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: batch/v1
kind: Job
metadata:
  name: ${job_name}
  namespace: ${ns}
  labels:
    app.kubernetes.io/name: guidellm
    app.kubernetes.io/component: load-generator
spec:
  backoffLimit: 0
  template:
    metadata:
      labels:
        app.kubernetes.io/name: guidellm
        app.kubernetes.io/component: load-generator
    spec:
      restartPolicy: Never
      containers:
        - name: guidellm
          image: ${GUIDELLM_IMAGE}
          command:
            - /bin/sh
            - -c
            - |
              set -euo pipefail
              backend="kind=openai_http,target=\${TARGET_URL},model=\${MODEL_NAME},verify=false"
              if [ -n "\${TOKEN:-}" ]; then
                backend="\${backend},api_key=\${TOKEN}"
              fi
              guidellm run \\
                --backend "\${backend}" \\
                --tokenizer "kind=huggingface_auto,model=\${TOKENIZER}" \\
                --data "kind=synthetic_text,prompt_tokens=64,output_tokens=64" \\
                --profile "kind=concurrent" \\
                --override 'profile.streams' "\${STREAMS}" \\
                --constraint "kind=max_requests,count=\${MAX_REQUESTS}" \\
                --constraint "kind=max_duration,seconds=\${MAX_DURATION}" \\
                --disable-console-interactive
          env:
            - name: TARGET_URL
              value: "${target_url}"
            - name: MODEL_NAME
              value: "${model_name}"
            - name: TOKENIZER
              value: "${tokenizer}"
            - name: TOKEN
              value: "${token}"
            - name: STREAMS
              value: "${streams}"
            - name: MAX_REQUESTS
              value: "${max_requests}"
            - name: MAX_DURATION
              value: "${max_duration}"
          securityContext:
            allowPrivilegeEscalation: false
            runAsNonRoot: true
            capabilities:
              drop: ["ALL"]
            seccompProfile:
              type: RuntimeDefault
          resources:
            requests:
              cpu: 500m
              memory: 1Gi
            limits:
              cpu: "2"
              memory: 2Gi
EOF
  then
    fail "failed to apply Job/${job_name} in ${ns}"
    exit 1
  fi

  if ! oc wait --for=condition=complete "job/${job_name}" -n "${ns}" --timeout=600s >/dev/null 2>&1; then
    fail "Job/${job_name} did not complete within 600s — dumping logs so far:"
    oc logs "job/${job_name}" -n "${ns}" --tail=-1 || true
    exit 1
  fi

  oc logs "job/${job_name}" -n "${ns}" --tail=-1

  if [[ "${CLEANUP}" == true ]]; then
    oc delete job "${job_name}" -n "${ns}" --ignore-not-found >/dev/null
  fi
done
