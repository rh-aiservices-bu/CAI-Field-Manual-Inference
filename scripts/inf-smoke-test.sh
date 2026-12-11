#!/usr/bin/env bash
# inf-smoke-test.sh — confirm an RHOAI/RHAII inference environment is in a
# known-good state before building on it. See index.md "What it tests" for
# the full list; functions below are added one at a time, each backed by a
# command actually run against a real cluster (see the inf-smoke-test
# namespace for the scratch resources this creates).
#
# Usage: ./inf-smoke-test.sh [--no-cleanup]
#   --no-cleanup   Leave the inf-smoke-test namespace and its models running
#                  after the script exits (default: delete it on exit,
#                  success or failure, so re-runs start from scratch).
set -euo pipefail

NAMESPACE="${NAMESPACE:-inf-smoke-test}"
NO_CLEANUP=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-cleanup) NO_CLEANUP=true; shift ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

# Simulator image is ghcr.io/llm-d/llm-d-inference-sim — a mock inference
# server (random-mode responses, no real model weights loaded), the same one
# the rhoai-maas-guide project's manifests/05-maas-models/simulator uses. It
# exists to prove the deploy -> route -> serve path works without needing a
# real model download or a GPU.
SIMULATOR_NAME="cpu-simulator"

# granite-tiny-gpu from the rhoai-maas-guide project's
# manifests/05-maas-models/granite-tiny-gpu: a small (~1B param) real model,
# pulled as an OCI modelcar and served by the RHAII vLLM CUDA image. Timed on
# a live GPU node with both images uncached: modelcar pull 2m10s (7.1Gi),
# vLLM image pull 4m35s (16.2Gi), then model load — Ready at ~12 minutes
# total. GPU_MODEL_TIMEOUT defaults to 900s (15m) to leave margin over that
# cold-start measurement; images are cached node-local after the first run.
GPU_MODEL_NAME="granite-tiny-gpu"
GPU_MODEL_TIMEOUT="${GPU_MODEL_TIMEOUT:-900s}"

# Base (non-MaaS) inference gateway — discovered in check_stack_configuration
# from the cluster's real Gateways. Env overrides let the test target a
# different gateway without editing the script (e.g. INFERENCE_GATEWAY_NAME=data-science-gateway).
INFERENCE_GATEWAY_NAME="${INFERENCE_GATEWAY_NAME:-}"
INFERENCE_GATEWAY_NS="${INFERENCE_GATEWAY_NS:-}"
MAAS_ENABLED=false
MAAS_TENANT_NS=""
MAAS_GATEWAY_NAME=""
MAAS_GATEWAY_NS=""
MAAS_API_KEY_ID=""
MAAS_HOST=""

# --- output helpers ---------------------------------------------------------

info() { printf '[INFO] %s\n' "$*"; }
ok()   { printf '[ OK ] %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*" >&2; }

# Tracks whether any check has failed so the script can report every problem
# in one run instead of stopping at the first one.
SMOKE_TEST_FAILED=0
mark_failed() { SMOKE_TEST_FAILED=1; }

# --- checks ------------------------------------------------------------------

check_prereqs() {
  info "Checking prerequisites..."

  if ! command -v oc >/dev/null 2>&1; then
    fail "oc CLI not found in PATH"
    mark_failed
    return
  fi

  if ! oc whoami >/dev/null 2>&1; then
    fail "not logged in to a cluster (oc whoami failed) — run 'oc login' first"
    mark_failed
    return
  fi

  ok "oc CLI present, logged in as $(oc whoami) against $(oc whoami --show-server)"
}

check_node_health() {
  info "Checking node health..."

  local not_ready
  not_ready="$(oc get nodes --no-headers 2>/dev/null | awk '$2 != "Ready" {print $1 " (" $2 ")"}')"

  if [[ -n "${not_ready}" ]]; then
    fail "node(s) not Ready:"
    printf '%s\n' "${not_ready}" >&2
    mark_failed
    return
  fi

  local node_count
  node_count="$(oc get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')"
  ok "${node_count} node(s), all Ready"
}

check_operator_health() {
  info "Checking cluster operator health..."

  local degraded
  degraded="$(oc get clusteroperators -o jsonpath='{range .items[*]}{.metadata.name}{" "}{range .status.conditions[?(@.type=="Degraded")]}{.status}{end}{"\n"}{end}' 2>/dev/null \
    | awk '$2 == "True" {print $1}')"

  if [[ -n "${degraded}" ]]; then
    fail "cluster operator(s) Degraded:"
    printf '%s\n' "${degraded}" >&2
    mark_failed
  else
    ok "no cluster operators report Degraded=True"
  fi

  info "Checking Red Hat OpenShift AI (RHOAI) operator health..."

  local rhoai_csv rhoai_phase
  rhoai_csv="$(oc get csv -n redhat-ods-operator -o name 2>/dev/null | grep '^clusterserviceversion.operators.coreos.com/rhods-operator' | head -n1)"

  if [[ -z "${rhoai_csv}" ]]; then
    fail "no rhods-operator ClusterServiceVersion found in redhat-ods-operator — is RHOAI installed?"
    mark_failed
    return
  fi

  rhoai_phase="$(oc get -n redhat-ods-operator "${rhoai_csv}" -o jsonpath='{.status.phase}' 2>/dev/null)"

  if [[ "${rhoai_phase}" != "Succeeded" ]]; then
    fail "${rhoai_csv} phase is '${rhoai_phase}', expected 'Succeeded'"
    mark_failed
  else
    ok "${rhoai_csv} phase is Succeeded"
  fi

  info "Checking DataScienceCluster readiness..."

  local dsc_name dsc_ready
  dsc_name="$(oc get dsc -o name 2>/dev/null | head -n1)"

  if [[ -z "${dsc_name}" ]]; then
    fail "no DataScienceCluster found on the cluster"
    mark_failed
    return
  fi

  dsc_ready="$(oc get "${dsc_name}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)"

  if [[ "${dsc_ready}" != "True" ]]; then
    fail "${dsc_name} Ready condition is '${dsc_ready}', expected 'True'"
    mark_failed
  else
    ok "${dsc_name} Ready condition is True"
  fi
}

check_stack_configuration() {
  info "Checking stack configuration..."

  # Detection logic follows the rhoai-maas-guide project's setup-maas.sh: MaaS
  # moved from kserve.modelsAsService (RHOAI 3.4) to aigateway.modelsAsAService
  # (RHOAI 3.5+), so check both and treat either as Managed = MaaS enabled.
  #
  # TODO: this does not yet distinguish RHAII from RHOAI — add that signal
  # once RHAII ships and its detection method is known.
  local dsc_name maas_34 maas_35
  dsc_name="$(oc get dsc -o name 2>/dev/null | head -n1)"

  if [[ -z "${dsc_name}" ]]; then
    fail "no DataScienceCluster found — cannot determine stack configuration"
    mark_failed
    return
  fi

  maas_34="$(oc get "${dsc_name}" -o jsonpath='{.spec.components.kserve.modelsAsService.managementState}' 2>/dev/null)"
  maas_35="$(oc get "${dsc_name}" -o jsonpath='{.spec.components.aigateway.modelsAsAService.managementState}' 2>/dev/null)"

  if [[ "${maas_34}" == "Managed" || "${maas_35}" == "Managed" ]]; then
    MAAS_ENABLED=true
    ok "stack: RHOAI with Models-as-a-Service (MaaS) enabled"

    # AITenant is the source of truth for where the MaaS governance objects
    # (MaaSAuthPolicy/MaaSSubscription) must live and which Gateway serves
    # them — confirmed on a live cluster these are read from .status, not
    # assumed from naming convention (e.g. a tenant namespace need not match
    # the AITenant's own metadata.namespace).
    MAAS_TENANT_NS="$(oc get aitenant -A -o jsonpath='{.items[0].status.tenantNamespace}' 2>/dev/null)"
    MAAS_GATEWAY_NAME="$(oc get aitenant -A -o jsonpath='{.items[0].status.gatewayRef.name}' 2>/dev/null)"
    MAAS_GATEWAY_NS="$(oc get aitenant -A -o jsonpath='{.items[0].status.gatewayRef.namespace}' 2>/dev/null)"

    if [[ -z "${MAAS_TENANT_NS}" || -z "${MAAS_GATEWAY_NAME}" || -z "${MAAS_GATEWAY_NS}" ]]; then
      fail "MaaS is Managed but no AITenant with a resolved tenantNamespace/gatewayRef was found"
      mark_failed
      MAAS_ENABLED=false
    fi
  else
    ok "stack: RHOAI basic (Models-as-a-Service not enabled)"
  fi

  # Discover the non-MaaS inference gateway — the default entrypoint models
  # attach to when no explicit router.gateway.refs is set. Env overrides
  # (INFERENCE_GATEWAY_NAME/NS) bypass discovery; otherwise probe known
  # gateway names in preference order. The KServe controller's
  # GlobalConfig.kserveIngressGateway (inferenceservice-config) hardcodes
  # openshift-ai-inference on some stacks, but the real Gateway provisioned
  # by GatewayConfig on RHOAI 3.5+ is data-science-gateway — discovery lets
  # the script target what actually exists.
  if [[ -z "${INFERENCE_GATEWAY_NAME}" ]]; then
    for _gw in openshift-ai-inference data-science-gateway; do
      if oc get gateway "${_gw}" -n openshift-ingress >/dev/null 2>&1; then
        INFERENCE_GATEWAY_NAME="${_gw}"
        INFERENCE_GATEWAY_NS="openshift-ingress"
        break
      fi
    done
  else
    INFERENCE_GATEWAY_NS="${INFERENCE_GATEWAY_NS:-openshift-ingress}"
  fi

  if [[ -n "${INFERENCE_GATEWAY_NAME}" ]]; then
    info "Inference gateway: ${INFERENCE_GATEWAY_NS}/${INFERENCE_GATEWAY_NAME}"
  else
    info "No base inference gateway discovered — models will need explicit gateway refs"
  fi
}

check_ai_inference_gateway() {
  if [[ -z "${INFERENCE_GATEWAY_NAME}" ]]; then
    fail "no base inference gateway found (checked openshift-ai-inference, data-science-gateway in openshift-ingress) — models deployed without an explicit router.gateway.refs won't be reachable"
    mark_failed
    return
  fi

  info "Checking the AI inference gateway (Gateway/${INFERENCE_GATEWAY_NAME} in ${INFERENCE_GATEWAY_NS})..."
  if ! oc get gateway "${INFERENCE_GATEWAY_NAME}" -n "${INFERENCE_GATEWAY_NS}" >/dev/null 2>&1; then
    fail "Gateway/${INFERENCE_GATEWAY_NAME} not found in ${INFERENCE_GATEWAY_NS} — models deployed without an explicit router.gateway.refs won't be reachable"
    mark_failed
    return
  fi

  local accepted programmed
  accepted="$(oc get gateway "${INFERENCE_GATEWAY_NAME}" -n "${INFERENCE_GATEWAY_NS}" -o jsonpath='{.status.conditions[?(@.type=="Accepted")].status}' 2>/dev/null)"
  programmed="$(oc get gateway "${INFERENCE_GATEWAY_NAME}" -n "${INFERENCE_GATEWAY_NS}" -o jsonpath='{.status.conditions[?(@.type=="Programmed")].status}' 2>/dev/null)"

  if [[ "${accepted}" != "True" || "${programmed}" != "True" ]]; then
    fail "Gateway/${INFERENCE_GATEWAY_NAME} is unhealthy (Accepted=${accepted:-<none>}, Programmed=${programmed:-<none>})"
    oc get gateway "${INFERENCE_GATEWAY_NAME}" -n "${INFERENCE_GATEWAY_NS}" -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}' >&2 || true
    mark_failed
    return
  fi

  ok "Gateway/${INFERENCE_GATEWAY_NAME} in ${INFERENCE_GATEWAY_NS} is Accepted and Programmed"
}


ensure_namespace() {
  if ! oc get namespace "${NAMESPACE}" >/dev/null 2>&1; then
    info "Creating namespace ${NAMESPACE}..."
    oc create namespace "${NAMESPACE}" >/dev/null
  fi

  if [[ "${MAAS_ENABLED}" == true ]]; then
    # Required by maas-default-gateway's listener allowedRoutes (a namespace
    # selector on this exact label) — confirmed on a live cluster that
    # without it, HTTPRoutes in this namespace are rejected with
    # "NotAllowedByListeners".
    oc label namespace "${NAMESPACE}" maas.opendatahub.io/gateway-access=true --overwrite >/dev/null
  fi
}

cleanup() {
  if [[ "${NO_CLEANUP}" == true ]]; then
    info "--no-cleanup set, leaving namespace ${NAMESPACE} in place"
    return
  fi

  # MaaSAuthPolicy/MaaSSubscription and the API key live outside NAMESPACE
  # (in the cluster's one shared MaaS tenant namespace), so deleting
  # NAMESPACE alone would leave them behind.
  if [[ "${MAAS_ENABLED}" == true && -n "${MAAS_TENANT_NS}" ]]; then
    oc delete maassubscription "${NAMESPACE}-subscription" -n "${MAAS_TENANT_NS}" --ignore-not-found >/dev/null 2>&1 || true
    oc delete maasauthpolicy "${NAMESPACE}-access" -n "${MAAS_TENANT_NS}" --ignore-not-found >/dev/null 2>&1 || true

    if [[ -n "${MAAS_API_KEY_ID}" && -n "${MAAS_HOST}" ]]; then
      curl -sk --max-time 20 -X DELETE "${MAAS_HOST}/maas-api/v1/api-keys/${MAAS_API_KEY_ID}" \
        -H "Authorization: Bearer $(oc whoami -t 2>/dev/null)" >/dev/null 2>&1 || true
    fi
  fi

  if oc get namespace "${NAMESPACE}" >/dev/null 2>&1; then
    info "Deleting namespace ${NAMESPACE}..."
    oc delete namespace "${NAMESPACE}" --ignore-not-found >/dev/null 2>&1 || true
  fi
}

trap cleanup EXIT

check_deploy_simulator_model() {
  info "Deploying CPU-only simulator model (${SIMULATOR_NAME})..."

  ensure_namespace

  # Build gateway refs from discovery: the base gateway is whatever was found
  # in check_stack_configuration (openshift-ai-inference on older stacks,
  # data-science-gateway on RHOAI 3.5+). On this stack data-science-gateway
  # only allows routes from redhat-ods-applications/openshift-ingress, so
  # attaching inf-smoke-test to it is rejected with NotAllowedByListeners —
  # verified live via HTTPRoute parents status. When MaaS is enabled, route
  # only through the MaaS gateway; otherwise use the base gateway explicitly
  # (or bare if none was discovered, letting KServe default).
  local gateway_refs="router:
    route: {}"
  if [[ "${MAAS_ENABLED}" == true ]]; then
    gateway_refs="router:
    route: {}
    gateway:
      refs:
        - name: ${MAAS_GATEWAY_NAME}
          namespace: ${MAAS_GATEWAY_NS}"
  elif [[ -n "${INFERENCE_GATEWAY_NAME}" ]]; then
    gateway_refs="router:
    route: {}
    gateway:
      refs:
        - name: ${INFERENCE_GATEWAY_NAME}
          namespace: ${INFERENCE_GATEWAY_NS}"
  fi

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: ${SIMULATOR_NAME}
  namespace: ${NAMESPACE}
spec:
  model:
    uri: hf://sshleifer/tiny-gpt2
    name: facebook/opt-125m
  replicas: 1
  ${gateway_refs}
  template:
    containers:
      - name: main
        image: "ghcr.io/llm-d/llm-d-inference-sim:v0.7.1"
        imagePullPolicy: Always
        command: ["/app/llm-d-inference-sim"]
        args:
          - --port
          - "8000"
          - --model
          - facebook/opt-125m
          - --mode
          - random
          - --ssl-certfile
          - /var/run/kserve/tls/tls.crt
          - --ssl-keyfile
          - /var/run/kserve/tls/tls.key
        env:
          - name: POD_NAME
            valueFrom:
              fieldRef:
                apiVersion: v1
                fieldPath: metadata.name
          - name: POD_NAMESPACE
            valueFrom:
              fieldRef:
                apiVersion: v1
                fieldPath: metadata.namespace
        ports:
          - name: https
            containerPort: 8000
            protocol: TCP
        livenessProbe:
          httpGet:
            path: /health
            port: https
            scheme: HTTPS
        readinessProbe:
          httpGet:
            path: /ready
            port: https
            scheme: HTTPS
        resources:
          requests:
            cpu: 100m
            memory: 256Mi
          limits:
            cpu: 500m
            memory: 512Mi
EOF
  then
    fail "failed to apply LLMInferenceService/${SIMULATOR_NAME}"
    mark_failed
    return
  fi

  if ! oc wait --for=condition=Ready "llminferenceservice/${SIMULATOR_NAME}" -n "${NAMESPACE}" --timeout=300s >/dev/null 2>&1; then
    fail "LLMInferenceService/${SIMULATOR_NAME} did not become Ready within 300s"
    oc get "llminferenceservice/${SIMULATOR_NAME}" -n "${NAMESPACE}" -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}' >&2 || true
    mark_failed
    return
  fi

  ok "LLMInferenceService/${SIMULATOR_NAME} is Ready"
}

check_deploy_gpu_model() {
  info "Deploying small GPU model (${GPU_MODEL_NAME})..."

  local gpu_nodes
  gpu_nodes="$(oc get nodes -l nvidia.com/gpu.present=true --no-headers 2>/dev/null | wc -l | tr -d ' ')"

  if [[ "${gpu_nodes}" -eq 0 ]]; then
    fail "no node labelled nvidia.com/gpu.present=true — cannot deploy a GPU model"
    mark_failed
    return
  fi

  ensure_namespace

  # router.gateway.refs omitted for the same reason as the CPU simulator —
  # confirmed to default to the cluster's AI inference gateway.
  # No container image is set here: RHOAI auto-applies an
  # LLMInferenceServiceConfig preset per hardware type (confirmed via
  # status.appliedConfigs on a live cluster, e.g. v3-5-4-kserve-config-llm-
  # template for nvidia-cuda) which supplies the vLLM image that ships with
  # the cluster's own RHOAI version — pinning one here would fight that and
  # tie the test to a version that will drift.
  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: serving.kserve.io/v1alpha1
kind: LLMInferenceService
metadata:
  name: ${GPU_MODEL_NAME}
  namespace: ${NAMESPACE}
  annotations:
    openshift.io/display-name: "RedHatAI Granite 4.0-h-tiny FP8"
    opendatahub.io/model-type: generative
    security.opendatahub.io/enable-auth: "true"
  labels:
    opendatahub.io/dashboard: "true"
    opendatahub.io/genai-asset: "true"
spec:
  model:
    name: granite-4-tiny
    uri: oci://registry.redhat.io/rhai/modelcar-granite-4-0-h-tiny-fp8-dynamic:3.0
  replicas: 1
  router:
    route: {}
  template:
    tolerations:
      - effect: NoSchedule
        key: nvidia.com/gpu
        operator: Exists
    containers:
      - name: main
        command:
          - python
          - -m
          - vllm.entrypoints.openai.api_server
        args:
          - "--served-model-name={{.Name}}"
          - --model=/mnt/models
          - --enable-ssl-refresh
          - --ssl-certfile=/var/run/kserve/tls/tls.crt
          - --ssl-keyfile=/var/run/kserve/tls/tls.key
          - --enable-force-include-usage
        ports:
          - containerPort: 8000
            name: http
            protocol: TCP
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
            scheme: HTTPS
          initialDelaySeconds: 300
          periodSeconds: 30
          timeoutSeconds: 30
          failureThreshold: 5
        readinessProbe:
          httpGet:
            path: /health
            port: 8000
            scheme: HTTPS
          initialDelaySeconds: 300
          periodSeconds: 15
          timeoutSeconds: 15
          failureThreshold: 30
        resources:
          requests:
            cpu: "2"
            memory: 8Gi
            nvidia.com/gpu: "1"
          limits:
            cpu: "4"
            memory: 24Gi
            nvidia.com/gpu: "1"
        volumeMounts:
          - mountPath: /dev/shm
            name: shm
    volumes:
      - name: shm
        emptyDir:
          medium: Memory
          sizeLimit: 2Gi
EOF
  then
    fail "failed to apply LLMInferenceService/${GPU_MODEL_NAME}"
    mark_failed
    return
  fi

  if ! oc wait --for=condition=Ready "llminferenceservice/${GPU_MODEL_NAME}" -n "${NAMESPACE}" --timeout="${GPU_MODEL_TIMEOUT}" >/dev/null 2>&1; then
    fail "LLMInferenceService/${GPU_MODEL_NAME} did not become Ready within ${GPU_MODEL_TIMEOUT}"
    oc get "llminferenceservice/${GPU_MODEL_NAME}" -n "${NAMESPACE}" -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}' >&2 || true
    mark_failed
    return
  fi

  ok "LLMInferenceService/${GPU_MODEL_NAME} is Ready"
}

check_inference_request() {
  info "Checking inference requests (external and internal)..."

  # Tests against the CPU simulator (cheap and always deployed by this point)
  # rather than the GPU model — this step is about proving the gateway/auth/
  # routing path works, not benchmarking either model.
  local served_model='facebook/opt-125m'
  local body
  body="$(printf '{"model":"%s","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}' "${served_model}")"

  local token
  token="$(oc whoami -t 2>/dev/null)"

  if [[ -z "${token}" ]]; then
    fail "oc whoami -t returned no token — cannot authenticate inference requests"
    mark_failed
    return
  fi

  # --- external ---
  # When MaaS governs this model, the raw gateway route is intercepted
  # by Authorino and returns 403/500 (live-verified: status.url + oc token
  # -> 500, MaaS API key -> 200). Skip direct checks; the MaaS section
  # validates inference through the proper path.
  if [[ "${MAAS_ENABLED}" == true ]]; then
    info "Skipping direct external inference check (MaaS-governed — see MaaS gateway check)"
  else
    local ext_url http_code
    ext_url="$(oc get "llminferenceservice/${SIMULATOR_NAME}" -n "${NAMESPACE}" -o jsonpath='{.status.url}' 2>/dev/null)"

    if [[ -z "${ext_url}" ]]; then
      fail "LLMInferenceService/${SIMULATOR_NAME} has no status.url — cannot test external inference"
      mark_failed
    else
      http_code="$(curl -s -o /dev/null --max-time 20 -w '%{http_code}' "${ext_url}/v1/chat/completions" \
        -H "Authorization: Bearer ${token}" \
        -H "Content-Type: application/json" \
        -d "${body}" 2>/dev/null || true)"

      if [[ "${http_code}" == "200" ]]; then
        ok "external inference request to ${ext_url} returned HTTP 200"
      else
        fail "external inference request to ${ext_url} returned HTTP ${http_code:-<no response>}, expected 200"
        mark_failed
      fi
    fi
  fi

  # --- internal ---
  # Confirmed on a live cluster that the simulator pod's image has no shell
  # and no curl, so the request runs from a throwaway curl pod instead. The
  # token is piped over stdin to `oc exec`, never written into the pod spec
  # or command-line args — embedding it directly in the pod's command was
  # flagged (correctly) as a credential-leakage risk, since pod specs stay
  # readable by anyone with namespace access.
  # When MaaS is enabled the simulator has two gateways, so status.addresses
  # carries several "gateway-internal" entries (one per gateway, per
  # http/https listener) — confirmed on a live cluster that a plain name
  # filter picks whichever happens to come first, not necessarily the base
  # gateway. Filter on origin.name too, via a delimited line format rather
  # than a jsonpath filter expression (kubectl's jsonpath doesn't reliably
  # support compound && filters across versions).
  local int_url
  if [[ "${MAAS_ENABLED}" == true ]]; then
    # MaaS-only: data-science-gateway rejects inf-smoke-test, so pick MaaS internal
    int_url="$(oc get "llminferenceservice/${SIMULATOR_NAME}" -n "${NAMESPACE}" \
      -o jsonpath='{range .status.addresses[*]}{.name}{"|"}{.origin.name}{"|"}{.url}{"\n"}{end}' 2>/dev/null \
      | awk -F'|' -v gw="${MAAS_GATEWAY_NAME}" '$1 == "gateway-internal" && $2 == gw {print $3; exit}')"
  else
    local _base_gw="${INFERENCE_GATEWAY_NAME:-}"
    int_url="$(oc get "llminferenceservice/${SIMULATOR_NAME}" -n "${NAMESPACE}" \
      -o jsonpath='{range .status.addresses[*]}{.name}{"|"}{.origin.name}{"|"}{.url}{"\n"}{end}' 2>/dev/null \
      | awk -F'|' -v gw="${_base_gw}" '$1 == "gateway-internal" && (gw == "" || $2 == gw) {print $3; exit}')"
  fi
  if [[ "${MAAS_ENABLED}" == true ]]; then
    info "Skipping direct internal inference check (MaaS-governed — see MaaS gateway check)"
    return
  fi

  if [[ -z "${int_url}" ]]; then
    fail "LLMInferenceService/${SIMULATOR_NAME} has no gateway-internal address — cannot test internal inference"
    mark_failed
    return
  fi

  local curl_pod="inf-smoke-test-curl"
  oc delete pod "${curl_pod}" -n "${NAMESPACE}" --ignore-not-found >/dev/null 2>&1 || true

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: ${curl_pod}
  namespace: ${NAMESPACE}
spec:
  restartPolicy: Never
  containers:
    - name: curl
      image: registry.access.redhat.com/ubi9/ubi-minimal:latest
      command: ["sleep", "300"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: ["ALL"]
        runAsNonRoot: true
        seccompProfile:
          type: RuntimeDefault
EOF
  then
    fail "failed to create ${curl_pod} for internal inference test"
    mark_failed
    return
  fi

  if ! oc wait --for=condition=Ready "pod/${curl_pod}" -n "${NAMESPACE}" --timeout=60s >/dev/null 2>&1; then
    fail "${curl_pod} did not become Ready within 60s"
    mark_failed
    oc delete pod "${curl_pod}" -n "${NAMESPACE}" --ignore-not-found >/dev/null 2>&1 || true
    return
  fi

  http_code="$(oc whoami -t | oc exec -i "${curl_pod}" -n "${NAMESPACE}" -- sh -c '
    read -r TOK
    curl -s -o /dev/null --max-time 20 -w "%{http_code}" "'"${int_url}"'/v1/chat/completions" \
      -H "Authorization: Bearer ${TOK}" \
      -H "Content-Type: application/json" \
      -d '"'"'{"model":"'"${served_model}"'","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}'"'"'
  ' 2>/dev/null || true)"

  oc delete pod "${curl_pod}" -n "${NAMESPACE}" --ignore-not-found >/dev/null 2>&1 || true

  if [[ "${http_code}" == "200" ]]; then
    ok "internal inference request to ${int_url} returned HTTP 200"
  else
    fail "internal inference request to ${int_url} returned HTTP ${http_code:-<no response>}, expected 200"
    mark_failed
  fi
}

# Extracts a flat string value for "key" from a single-level JSON object,
# without depending on jq being installed. Good enough for the maas-api
# responses used here (flat key/value, no nesting before the field).
json_string_field() {
  local json="$1" key="$2"
  printf '%s' "${json}" | grep -o "\"${key}\":\"[^\"]*\"" | head -n1 | sed -E 's/.*:"(.*)"/\1/'
}

check_maas_inference_request() {
  if [[ "${MAAS_ENABLED}" != true ]]; then
    return
  fi

  info "Checking inference request through the MaaS gateway..."

  # Confirmed on a live cluster:
  #  - MaaSModelRef can live in NAMESPACE (cleaned up with it); MaaSAuthPolicy
  #    and MaaSSubscription must live in the shared MAAS_TENANT_NS — a
  #    MaaSModelRef only reaches phase Ready once a policy+subscription pair
  #    references it ("GovernanceAttached").
  #  - Requests go to https://<gateway-listener-hostname>/v1/chat/completions
  #    (not a per-model path) with "model" in the body set to the
  #    MaaSModelRef's resolvedModelAlias (publishers/<ns>/models/<name>), and
  #    are authenticated with a maas-api API key, not an oc token.
  local modelref_name="${NAMESPACE}-cpu-simulator"
  local policy_name="${NAMESPACE}-access"
  local subscription_name="${NAMESPACE}-subscription"

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: maas.opendatahub.io/v1alpha1
kind: MaaSModelRef
metadata:
  name: ${modelref_name}
  namespace: ${NAMESPACE}
spec:
  modelRef:
    kind: LLMInferenceService
    name: ${SIMULATOR_NAME}
EOF
  then
    fail "failed to apply MaaSModelRef/${modelref_name}"
    mark_failed
    return
  fi

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: maas.opendatahub.io/v1alpha1
kind: MaaSAuthPolicy
metadata:
  name: ${policy_name}
  namespace: ${MAAS_TENANT_NS}
spec:
  modelRefs:
    - name: ${modelref_name}
      namespace: ${NAMESPACE}
  subjects:
    groups:
      - name: system:authenticated
    users: []
EOF
  then
    fail "failed to apply MaaSAuthPolicy/${policy_name} in ${MAAS_TENANT_NS}"
    mark_failed
    return
  fi

  if ! cat <<EOF | oc apply -f - >/dev/null
apiVersion: maas.opendatahub.io/v1alpha1
kind: MaaSSubscription
metadata:
  name: ${subscription_name}
  namespace: ${MAAS_TENANT_NS}
spec:
  owner:
    groups:
      - name: system:authenticated
    users: []
  modelRefs:
    - name: ${modelref_name}
      namespace: ${NAMESPACE}
      tokenRateLimits:
        - limit: 100
          window: 1m
  priority: 10
EOF
  then
    fail "failed to apply MaaSSubscription/${subscription_name} in ${MAAS_TENANT_NS}"
    mark_failed
    return
  fi

  local phase model_alias elapsed=0
  while :; do
    phase="$(oc get maasmodelref "${modelref_name}" -n "${NAMESPACE}" -o jsonpath='{.status.phase}' 2>/dev/null)"
    [[ "${phase}" == "Ready" ]] && break

    if [[ "${elapsed}" -ge 120 ]]; then
      fail "MaaSModelRef/${modelref_name} did not reach phase Ready within 120s (last phase: ${phase:-<none>})"
      mark_failed
      return
    fi

    sleep 10
    elapsed=$((elapsed + 10))
  done

  model_alias="$(oc get maasmodelref "${modelref_name}" -n "${NAMESPACE}" -o jsonpath='{.status.resolvedModelAlias}' 2>/dev/null)"

  if [[ -z "${model_alias}" ]]; then
    fail "MaaSModelRef/${modelref_name} is Ready but has no status.resolvedModelAlias"
    mark_failed
    return
  fi

  MAAS_HOST="https://$(oc get gateway "${MAAS_GATEWAY_NAME}" -n "${MAAS_GATEWAY_NS}" -o jsonpath='{.spec.listeners[0].hostname}' 2>/dev/null)"

  if [[ "${MAAS_HOST}" == "https://" ]]; then
    fail "could not resolve a hostname from gateway ${MAAS_GATEWAY_NAME} in ${MAAS_GATEWAY_NS}"
    mark_failed
    return
  fi

  local token key_response
  token="$(oc whoami -t 2>/dev/null)"
  key_response="$(curl -sk --max-time 20 -X POST "${MAAS_HOST}/maas-api/v1/api-keys" \
    -H "Authorization: Bearer ${token}" \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"${NAMESPACE}-key\",\"description\":\"inf-smoke-test verification key\",\"expiresIn\":\"1h\",\"subscription\":\"${subscription_name}\"}" 2>/dev/null)"

  local api_key
  api_key="$(json_string_field "${key_response}" key)"
  MAAS_API_KEY_ID="$(json_string_field "${key_response}" id)"

  if [[ -z "${api_key}" ]]; then
    fail "failed to create a MaaS API key for subscription ${subscription_name}"
    printf '%s\n' "${key_response}" >&2
    mark_failed
    return
  fi

  local body http_code attempt
  body="$(printf '{"model":"%s","messages":[{"role":"user","content":"Hello"}],"max_tokens":10}' "${model_alias}")"

  # Confirmed on a live cluster: a request sent right after the
  # MaaSAuthPolicy/MaaSSubscription go Active can still get HTTP 403 for a
  # few seconds — MaaSModelRef's own "Ready" phase reflects the Kubernetes
  # objects pairing up, not the gateway's live Kuadrant/Authorino config
  # finishing propagation. Retrying a plain request (not re-creating
  # anything) resolves it.
  for attempt in 1 2 3 4 5 6; do
    http_code="$(curl -sk -o /dev/null --max-time 20 -w '%{http_code}' "${MAAS_HOST}/v1/chat/completions" \
      -H "Authorization: Bearer ${api_key}" \
      -H "Content-Type: application/json" \
      -d "${body}" 2>/dev/null || true)"

    [[ "${http_code}" == "200" ]] && break
    sleep 5
  done

  if [[ "${http_code}" == "200" ]]; then
    ok "MaaS gateway inference request to ${MAAS_HOST} for ${model_alias} returned HTTP 200"
  else
    fail "MaaS gateway inference request to ${MAAS_HOST} for ${model_alias} returned HTTP ${http_code:-<no response>}, expected 200"
    mark_failed
  fi
}

check_metrics() {
  info "Checking that model metrics are being collected..."

  # Confirmed on a live cluster: RHOAI's LLMInferenceService metrics land in
  # user-workload-monitoring under vllm:* names, labelled with namespace and
  # llm_isvc_name, queryable through the openshift-monitoring thanos-querier
  # route with the user's own oc token.
  local thanos_host thanos_url token query
  thanos_host="$(oc get route thanos-querier -n openshift-monitoring -o jsonpath='{.spec.host}' 2>/dev/null)"

  if [[ -z "${thanos_host}" ]]; then
    fail "no thanos-querier route found in openshift-monitoring — is user workload monitoring enabled?"
    mark_failed
    return
  fi

  thanos_url="https://${thanos_host}"
  token="$(oc whoami -t 2>/dev/null)"
  query="vllm:num_requests_running{namespace=\"${NAMESPACE}\",llm_isvc_name=\"${SIMULATOR_NAME}\"}"

  # Lightweight/SNO clusters often have the openshift-user-workload-monitoring
  # namespace but no Prometheus in it (only openshift-monitoring/k8s), so
  # PodMonitors created by the LLMInferenceService are never scraped — the
  # thanos query will always return empty. Detect this and degrade to a soft
  # skip rather than failing the whole smoke test. Note: oc get with no
  # results still exits 0, so check the item list, not the exit code.
  if [[ -z "$(oc get prometheus -n openshift-user-workload-monitoring -o jsonpath='{.items[*].metadata.name}' 2>/dev/null)" ]]; then
    if oc get namespace openshift-user-workload-monitoring >/dev/null 2>&1; then
      info "Skipping metrics check — no Prometheus in openshift-user-workload-monitoring (only k8s Prometheus present; PodMonitors not scraped on this cluster)"
    else
      info "Skipping metrics check — no openshift-user-workload-monitoring namespace (user workload monitoring not enabled on this cluster)"
    fi
    return
  fi

  local attempt response
  for attempt in 1 2 3 4 5 6 7 8; do
    response="$(curl -sk --max-time 20 "${thanos_url}/api/v1/query" \
      --data-urlencode "query=${query}" \
      -H "Authorization: Bearer ${token}" 2>/dev/null || true)"

    if [[ "${response}" == *'"status":"success"'* && "${response}" != *'"result":[]'* ]]; then
      ok "vllm:num_requests_running metric found for ${SIMULATOR_NAME} in namespace ${NAMESPACE}"
      return
    fi

    sleep 15
  done

  fail "no vllm:num_requests_running metric found for ${SIMULATOR_NAME} in namespace ${NAMESPACE} after waiting"
  printf '%s\n' "${response}" >&2
  mark_failed
}


# --- main --------------------------------------------------------------------

main() {
  check_prereqs
  check_node_health
  check_operator_health
  check_stack_configuration
  check_ai_inference_gateway
  check_deploy_simulator_model
  check_deploy_gpu_model
  check_inference_request
  check_maas_inference_request
  check_metrics

  echo
  if [[ "${SMOKE_TEST_FAILED}" -eq 1 ]]; then
    fail "smoke test FAILED — see above for details"
    exit 1
  fi

  ok "smoke test passed so far"
}

main "$@"
