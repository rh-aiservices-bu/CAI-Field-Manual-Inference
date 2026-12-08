# Review — review/erwan

Collect review comments about the manual here; this branch (review/erwan) is just the scratchpad — entries are parked here, not scoped to the branch. One entry per finding; keep each one actionable (file + line/section + what and why).

## How to use this file

- Add findings under the matching area below, or open a new `###` subsection for a new area.
- Mark each item `[ ]` open, `[x]` resolved, or `won't fix` with a one-line reason.
- Reference paths and headings so comments stay actionable.

## Findings

### General
- [ ]

### Content
- [ ]

### Build / tooling
- [ ]
### Content > Landing (2026-12-07)
- [ ] 2026-12-07 — Erwan — landing hero title too long + CTA says "playbook" (screenshot: docs/review/2026-12-07-landing-hero.png)

  **Issue 1 — H1 title too long.** Hero renders "CAI Field Manual for Inference with RHAI" (`data/home.yaml` → `hero.title_lines[0].words[0].text`, line 7); should be "CAI Field Manual: Inference". Not sourced from `hugo.yaml` (`title: CAI Field Manual`, site chrome only) nor from `content/` (grep found no occurrences) — `data/home.yaml` is the only source.

  **Issue 2 — CTA label uses wrong term (needs decision).** Hero button reads "Start the playbook" (`data/home.yaml` → `hero.actions[0].label`, line 10). "Playbook" is not the right term for this manual — propose "Start the manual" / "Open the manual" / "Start reading". Note the term also appears in `data/home.yaml` → `cards.eyebrow: Playbook` (line 13); fix consistently once a label is chosen. Site config (`hugo.yaml`) and `content/` contain no other occurrences.

### Content > Glossary / Acronyms (2026-12-07)
- [ ] 2026-12-07 — Erwan — missing acronym/glossary page (RH, RHOAI, RHAII, RHAIE, …) — needs content decision (owner to supply canonical expansions)

  **Why.** Acronyms are used throughout the manual but never defined in one place. `_index.md` (line 11) is the only spot that expands RHOAI/RHAII, and terms like RHAIE (vllm/overview), MAAS, KServe, llm-d, vLLM appear with no definition anywhere. Readers new to the RH AI portfolio hit unknown terms on first pages; a glossary would also improve search/discovery and make audits easier (grep-able single source of terms).

  **Proposal.** Add a dedicated glossary page, e.g. `content/inference-field-manual/reference/glossary/` (new top-level section) or `content/inference-field-manual/additional-help/glossary/` — note `additional-help/` is already linked from `data/home.yaml` line 61 ("Additional Support" card) but the directory does not exist yet, so hosting it there would also fix that dangling link. Format: canonical expansion + one-line definition per term, alphabetical. Link it from the intro/preparation section and consider a Shell-level shared glossary if other CAI Field Manuals reuse the same terms (RHOAI, RHAII are cross-manual).

  **Seed list (candidates from grep of content/, counts in parens — NOT finalized definitions; owner to confirm canonical expansions):** RHOAI (62) — Red Hat OpenShift AI; RHAII (18) — Red Hat AI Inference; RHAIE (1) — Red Hat AI Inference Server? (used in vllm/overview, expansion unconfirmed); RH — Red Hat; vLLM (104); llm-d (66); MaaS (62, case-insensitive) — Models-as-a-Service (per `preparation/inf-smoke-test/index.md:65`); KServe (14); OCP (2) — OpenShift Container Platform; PVC (17) — persistent volume claim; KV-cache (20); FP8 (40) / INT8 (1) — quantization formats; SLO (7); TTFT (5) / TPOT (4) / ITL (49) — latency metrics; HF (1) — Hugging Face.

### Content > Version wording (2026-12-07)
- [ ] 2026-12-07 — Erwan — version wording: "3.X" in hero subtitle not useful

  **Current.** `data/home.yaml` → `hero.lead` (line 8): "Understand model deployments with Red Hat OpenShift AI and Red Hat AI Inference 3.X". Only occurrence of "3.X" in the repo (grep of `data/`, `content/`).

  **Why.** "3.X" is vague: it neither states which minor version the manual targets nor which it covers. User intent: assume version 3 as the baseline, and qualify per-version differences explicitly instead of a blanket "3.X" label.

  **Variant axis exists but is unwired.** `hugo.yaml` → `params.variants` (lines 79–91) already defines a `version` axis (label "RHAIE Version", default 3.6, options all / 3.4 / 3.5 / 3.6, status "RHAIE {value}" / "all versions"), but grep of `content/` finds zero `{{< variant` shortcodes — nothing uses it yet. Note the axis label says RHAIE (server) while the subtitle names Red Hat AI Inference; confirm which version numbering applies when wiring.

  **Action.** 1) Update `hero.lead` to drop "3.X" — e.g. "…Red Hat AI Inference 3" or no version suffix (needs decision on exact subtitle wording). 2) Establish convention: plain prose assumes version 3; points that actually diverge by minor version go in `{{< variant version "…" >}}` blocks so the toggle surfaces them per 3.4 / 3.5 / 3.6.


### Content > Scope framing / naming (2026-12-07)
- [ ] 2026-12-07 — Erwan — first page should frame RH scope, then drop "on RHAI" repetition (needs editorial decision on wording of scope sentence)

  **User intent.** Establish once, up front, that this manual is specific to Red Hat products (the RHOAI/RHAII stack); everywhere else just say "Inference" — repeating "Inference on RHAI" throughout is noisy/tiresome.

  **Current first-page framing.** `content/inference-field-manual/_index.md` does state the scope on the landing page, but only as product naming, not as a convention:

  - Front matter description (line 3): "Deploying models with RHAI 3.x, including validation, tuning and lifecycle."
  - Intro (line 11): "CAI's Inference Field Manual is a guide to help with model deployment and inference using Red Hat OpenShift AI (RHOAI) and Red Hat AI Inference (RHAII)."
  - Line 22: "…a starting point for deploying, tuning and troubleshooting models on RHOAI and RHAII."
  - Line 33: "This guide is specific to **inference** with RHOAI and RHAII. For any other components of RHAI, please see the other [CAI Field Manuals]."

  Baseline hero framing (`data/home.yaml`): title "CAI Field Manual for Inference with RHAI" (line 7), lead "Understand model deployments with Red Hat OpenShift AI and Red Hat AI Inference 3.X" (line 8) — see also the separate Landing finding for that hero.

  **Repetition pattern (grep of content/).** "Inference on RHAI"/"inference on RHAI": 4 hits, all in `content/inference-field-manual/background-knowledge/` — `_index.md:3` (description) and `reading-materials/index.md:3,8,12` (description + 2 body sentences; the section uses it 3× in two paragraphs). Bare "RHAI" (word-bounded, excluding RHAII/RHAIE): 12 hits — 6 are prose/front matter (`_index.md:3,33` + the background-knowledge hits) and 6 are `registry.redhat.io/rhai/…` image URIs (must keep as-is). The heavy cluster is background-knowledge/, where "inference on RHAI" adds nothing the landing page didn't already establish.

  **Action (needs editorial decision on exact wording of the scope sentence).**

  1. Tighten the `_index.md` intro so the opening paragraph/abstract makes the RH scope explicit as a convention, e.g. "…using Red Hat OpenShift AI (RHOAI) and Red Hat AI Inference (RHAII); throughout this manual we simply say 'Inference'."
  2. Add a naming-convention note on the first page: "In this manual, 'Inference' means inference on Red Hat AI products (RHOAI/RHAII) unless noted."
  3. Sweep `content/` and replace redundant "Inference on RHAI" with "Inference" where scope is already clear — i.e. the 4 background-knowledge/ hits; keep product names (RHOAI/RHAII), the `_index.md` scope statement, and all registry URIs.

### Content > Stack diagram (2026-12-07)
- [ ] 2026-12-07 — Erwan — stack diagram is good but needs labeling tweaks (needs design decision)

  **Positive.** User likes it — most such stack diagrams are unreadable; this one is a good start and worth iterating on rather than replacing.

  **Diagram source / edit surface.** Page `content/inference-field-manual/background-knowledge/diagram/index.md` (front-matter `title: Stack diagram`, line 2; intro sentence line 7) embeds the diagram as a PNG include at line 9: `![image](./img/inference-stack.png)` → binary `content/inference-field-manual/background-knowledge/diagram/img/inference-stack.png` (1900×1820 PNG, last touched in commit 31ff9de "Background knowledge section"). No editable source (svg / mermaid / draw.io / flowstory data) exists in the repo — `static/visualizers/fm-flow.html` (and its root copy `flow.html`) is a different diagram ("Field Manual Repos"), the `{{< visualizer >}}` shortcode (`layouts/_shortcodes/visualizer.html`) has zero uses in `content/`, and no other file renders a stack. Edit surface is the PNG only: labels cannot be tweaked in place; changes require regenerating from the original source (lives outside this repo — owner to point at it) or adopting an in-repo editable format. This constraint gates both issues below.

  **Issue 1 — labeling needs product/platform qualifiers (needs content decision).** What the diagram currently shows: outer boundary "Red Hat OpenShift Container Platform (RHOCP)"; inside it a red "Red Hat OpenShift AI (RHOAI)" boundary containing Gateway (inference routing / API), llm-d (distributed serving & scheduling), 4× "Model" boxes, vLLM (inference runtime); below the RHOAI box, still inside RHOCP: Compute (CPU / GPU / accelerators), Storage (model weights, cache, data), Networking (Node / Storage), Observability (Prometheus / Grafana / Perses). User ask: the cluster box should read "Cluster (OpenShift)" (or "OpenShift cluster") so scope is unambiguous — the outer box already reads "RHOCP", so confirm with the user whether the ask retitles that box or adds a "Cluster" annotation. Other boxes lacking qualifiers, per the render: "Gateway (inference routing / API)" — which gateway (RHOAI MaaS gateway? KServe ingress?) is unstated; "Model" ×4 — what the boxes represent (served models? ISVCs?) and why exactly four; "Compute" / "Storage" — whether OCP-provided or customer-provided is unstated (matters doubly for the xKS variant below); "Networking (Node / Storage)" — sublabel reads like a copy/paste slip under "Networking"; "vLLM (inference runtime)" — upstream vLLM vs the RHAII build is not distinguished.

  **Issue 2 — consider splitting into 2 variants (needs design + content decision).** Variant A for OCP: full Red Hat stack on OpenShift, essentially as drawn today (RHOCP substrate + RHOAI/RHAII layer + RH-integrated compute/storage/networking/observability). Variant B for RHAI/RHAII + xKS: RHAII deployed onto customer-managed Kubernetes (EKS/GKE/AKS-style xKS), where the substrate is not OpenShift. Why: on xKS the ownership boundaries change — Red Hat provides the AI layer (RHAII, llm-d, gateway) while the customer's Kubernetes supplies the cluster, ingress, storage classes, GPU nodes and observability; the current diagram hard-wires RHOCP as the substrate, so an xKS reader cannot tell what Red Hat ships vs what their cluster must provide. Both variants would reuse the same inner AI-layer boxes and swap only the substrate/ownership boundary.

### Content > Style — em dashes / AI voice (2026-12-07)
- [ ] 2026-12-07 — Erwan — too many em dashes; need deterministic counting + rewrites

  **Counts (grep of `content/` + `data/home.yaml`, 2026-12-07).** Em dash `—`: 30. En dash `–`: 0. Spaced double-hyphen ` -- `: 3, all inside command syntax (`oc exec … -- curl`, `-- sleep 600`) — legitimate kubectl separators, exempt. `data/home.yaml`: 0. Top 3 hotspots (em dashes per file):

  1. `content/inference-field-manual/demos/simple-gpu-model-rhoai/index.md` — 9
  2. `content/inference-field-manual/demos/small-cpu-model-rhoai/index.md` — 7
  3. `content/inference-field-manual/preparation/inf-smoke-test/index.md` — 5

  Remaining: llm-d/request-scheduling 3, vllm/parameters 2, observability/performance-benchmarking 2, predictive-inference/_index 1, plus 1 inside a code-fenced script output (`inf-smoke-test/index.md:104` `[FAIL] smoke test FAILED — see above…`) — code blocks are exempt, leave as-is. Note the flag list pattern: many of the rest are `flag` — description bullet pairs (e.g. `` `--model x` — which model to deploy ``), a CLI-doc convention; decide whether to keep those or convert to colons. The rest are prose asides, which is the AI-voice tell.

  **Why it matters.** Heavy em-dash use is a hallmark of AI-generated prose; the `humanizer` skill (skill://humanizer, available in this workstation's omp skill set — not present in-repo under `.omp/skills/`, and `hugo.yaml`/`AGENTS.md` carry no tone guidance) explicitly lists "dashes everywhere" as a tell to strip when rewriting toward the author's voice. Density here is roughly 1 per 60 lines of content, concentrated in demo pages.

  **Action (rewrite scope, not code fixes).**

  1. Deterministic count: `grep -rc '—' content/ --include='*.md' | grep -v ':0$' | sort -t: -k2 -rn` (add `–` and ` -- ` passes only if prose ever uses them; today both are 0/exempt). For a code-aware version, a small `scripts/lint-em-dashes.sh` that strips fenced blocks and inline code before counting would avoid the one false positive above; a raw grep is fine to start.
  2. Threshold: flag any `*.md` with >3 em dashes (today: the 3 hotspots above, plus a 4th file at exactly 3); treat 1–2 per page as acceptable.
  3. Rewrite flagged sentences per the humanizer skill: split the aside into its own sentence or use a colon/parentheses; keep code blocks, commands, and `flag` — description bullets (if we keep that convention) intact.
  4. Keep it low: add the lint step as a CI/pre-commit check so the count can't drift back up.

### Content > Smoke test / prerequisites (2026-12-07)
- [ ] 2026-12-07 — Erwan — unclear what is assumed done before "inference smoke test"; state RHOAI pre-req + required user/role

  **Position in the manual.** Preparation is the section right after background-knowledge (weights: landing 10 → background-knowledge 20 → preparation 30), and `preparation/inf-smoke-test/` is its first page (weight 10). So this is the first page a reader can actually run, and nothing before it installs or configures anything.

  **What the page currently says** (`content/inference-field-manual/preparation/inf-smoke-test/index.md`). It does have a "Pre Reqs" block (lines 23–31), so the reader isn't starting totally blind:

  - Line 25: "`oc` logged in to the target cluster (`oc whoami` succeeds)."
  - Line 26: "Permission to create/delete a namespace — the script owns the `inf-smoke-test` namespace and deletes it on exit."
  - Line 27: "RHOAI/RHAII already installed, with a `DataScienceCluster` present."

  **Gap 1 — "already installed" (line 27) names an end state but no origin.** Installing RHOAI is not covered anywhere in this manual (grep of `content/`: no install/setup page; background-knowledge is only the stack diagram + reading materials). The only anchor is the manual-level note `_index.md:18` pointing to official RHOAI docs as companion. A reader landing on the smoke test cannot tell whether they should have installed RHOAI already, whether the manual was supposed to do it, or whether a partially configured cluster is a valid target. Line 7's framing ("confirming that your environment is in a known good state") implies a pre-existing good state but never says whose job it was to create it.

  **Gap 2 — required user/role never stated.** Line 25's bar (`oc whoami` succeeds) passes for any authenticated user, but the script reads cluster-scoped resources: nodes (`scripts/inf-smoke-test.sh:85`), `clusteroperators` (:103), the `rhods-operator` CSV in `redhat-ods-operator` (:117), `DataScienceCluster` (:137), `aitenant -A` (:185), and `Gateway/openshift-ai-inference` in `openshift-ingress` (:207) — plus the writes already disclosed on the page (create/delete `inf-smoke-test`, LLMInferenceServices, MaaS CRs in the shared tenant namespace; index.md:26,31). None of that is available to a plain project developer; the sample output says "logged in as admin" (index.md:55) without defining what admin means. A reader with a developer login will get a cascade of `[FAIL]`s that look like a broken cluster but are just RBAC.

  **Action 1 — add an explicit prerequisites framing at the top of the smoke-test page.** Before the "Pre Reqs" list, state: this manual assumes a running, functional RHOAI 3 (per the version convention in the Version wording finding) already installed and configured on an OpenShift cluster; installing RHOAI is out of scope and covered by the official docs (link the same target as `_index.md:18`). Add a "if you haven't installed RHOAI yet, do that first, then come back" sentence. Where behavior differs by minor version — the MaaS config key does (`kserve.modelsAsService` vs `aigateway.modelsAsAService`, script lines 173–174) — use a `{{< variant version >}}` block (axis exists in `hugo.yaml` lines 79–91, currently unwired per the Version wording finding).

  **Action 2 — state the required identity (needs content decision; requires upstream confirmation).** Given the read/write surface above, the honest statement today is "cluster-admin (or an equivalent role granting cluster-scoped read + namespace create/delete + write access to the shared MaaS tenant namespace)". The page should say which, e.g. a first bullet "log in as cluster-admin; the script needs cluster-scoped reads of nodes/clusteroperators/DataScienceCluster and creates/deletes a namespace". Then decide explicitly: cluster-admin vs kubeadmin vs a dedicated serviceaccount with an aggregated role — if a dedicated SA is wanted, the script must ship the RBAC manifest, which it does not today (no Role/RoleBinding in `scripts/inf-smoke-test.sh`). Also state on the page that the script creates projects (the `inf-smoke-test` namespace) and models (implied by index.md lines 14–15) and touches shared state (line 31 covers this), so an approver can judge the blast radius.


### Content > Author blind spots / missing high-level context (2026-12-07)
- [ ] 2026-12-07 — Erwan — expert blind spot: obvious high-level info missing (e.g. quantization omits llm-compressor); needs systemic sweep

  **Example — quantization page says Red Hat provides quantized models, never says the customer can quantize their own.** `content/inference-field-manual/vllm/quantisation/index.md:35`: "Quantising a model is a time consuming process and needs to be done prior to model deployment. Thankfully Red Hat provides many quantised models for you, and you can access them through either;" — followed only by two consumption paths (RedHatAI Huggingface org and RHOAI model catalog, lines 37–38). What's omitted: that customers can quantize their own models with LLM Compressor (`llm-compressor`, https://docs.vllm.ai/projects/llm-compressor/en/stable/ — Red Hat's own library, documented by Red Hat in the "Red Hat AI Model Optimization Toolkit" docs for RHAII 3.4/3.5 and as "LLM Compressor" for Red Hat AI Inference Server 3.1). Repo-wide grep for `compressor`/`llmcompressor`: zero hits — the page covers why to quantize (lines 23–31), the format trade-offs (lines 72–78), and how to consume Red Hat's quantized artifacts, but never the "quantize it yourself" workflow. A naive reader takes away "quantizing is time-consuming, so I can't do it" and "only Red Hat produces quantized models" — if their model isn't in the RedHatAI org, quantization looks closed to them.

  **Underlying pattern — writer too close to the topic to notice what's missing.** The author knows self-quantization exists, so "Thankfully Red Hat provides many quantised models for you" doesn't read incomplete to them; the other half (self-serve tooling) never reaches the page. Same family as the Glossary finding (terms the author never had to define) and the smoke-test prereqs finding (setup the author never had to write down): the omissions are exactly what the author already knows. Light sampling (not exhaustive) shows the shape elsewhere — "provided X" stated without the companion "you can do X yourself, here's how":

  - `content/inference-field-manual/preparation/model-catalog/index.md:22` — "not every single model … published to the RedHatAI Huggingface org is available" states the limitation; the fix path (registering catalog sources) does exist on the same page but only from line 24 with no forward pointer at line 22. Mild — a naive reader at line 22 doesn't yet know the next heading solves it.
  - `content/inference-field-manual/preparation/gpu-sizing/index.md:91` and `content/inference-field-manual/demos/simple-gpu-model-rhoai/index.md:88` — both present RedHatAI pre-quantized models (phi-4 / gemma FP8) as the memory fix without noting the reader can produce an FP8 build of their own model.
  - `content/inference-field-manual/vllm/overview/index.md:26` — "each minor release usually comes with additional model support" implies support is something you wait for; no self-serve escape hatch mentioned. Weakest signal of the three — confirm during the sweep.

  Contrast (pages that get it right, use as template): `preparation/choosing-storage/index.md:35` ("you aren't bounded by the images Red Hat provides" — names the self-serve path) and `observability/dashboards/index.md:45-83` (OOTB dashboards → custom `PersesDashboard` CR → community repo).

  **Action 1 — fix the quantization page.** In `content/inference-field-manual/vllm/quantisation/index.md`, after the two access bullets (line 38), add a short paragraph: Red Hat's pre-quantized models are a convenience, not a requirement — you can quantize your own model with LLM Compressor (https://docs.vllm.ai/projects/llm-compressor/en/stable/; Red Hat docs: "Red Hat AI Model Optimization Toolkit", RHAII 3.4/3.5), which does post-training quantization into the FP8/INT8/INT4 formats in the hardware-support table. Workflow placement: quantization is an offline step done before deployment (line 35 already says this); once quantized, the model deploys unchanged — swap the URI exactly like the RedHatAI example at lines 42–63.

  **Action 2 — systemic sweep (proposal).** Method: a naive-reader review pass — a reviewer unfamiliar with the topic reads each page and, at every "Red Hat provides/ships X" or "X is available/comes with" claim, asks two questions: "can I do X myself?" and "does the page say how (tool + doc link)?" Deterministic seed for finding the claims: grep `content/` for `Red Hat provides|RedHatAI|out of the box|comes with|provided|prebuilt` (all sampled hits above came from these), then per hit apply the checklist: who ships it / can the customer do it themselves / tool + doc link if yes / what to do when their case isn't covered. Suggested starting points, in order: (1) vllm/quantisation (Action 1); (2) model-catalog:22 + gpu-sizing:91 + demos/simple-gpu-model-rhoai:88 (consume-RedHatAI-only framing); (3) vllm/overview:26. Runner: next content review pass owner (Erwan); roughly a dozen grep hits to triage, not a full audit.

### Content > Selectors — RHOAI on OCP vs RHAII on xKS (2026-12-07)
- [ ] 2026-12-07 — Erwan — consider platform selectors RHOAI on OCP vs RHAII on xKS (flag/consideration)

  **Flag.** The manual currently assumes one substrate. The most useful variant selectors for this manual would distinguish **RHOAI on OCP** vs **RHAII on xKS**: some knowledge is shared, but much of the operational content is substrate-specific (e.g. the smoke test script as written cannot run on xKS). This entry is the selector/IA companion to the existing **Content > Stack diagram (2026-12-07)** finding, Issue 2, which already proposed the same split at the diagram level — quoting to avoid duplication: "Variant A for OCP: full Red Hat stack on OpenShift, essentially as drawn today (RHOCP substrate + RHOAI/RHAII layer + RH-integrated compute/storage/networking/observability). Variant B for RHAI/RHAII + xKS: RHAII deployed onto customer-managed Kubernetes (EKS/GKE/AKS-style xKS), where the substrate is not OpenShift. Why: on xKS the ownership boundaries change — Red Hat provides the AI layer (RHAII, llm-d, gateway) while the customer's Kubernetes supplies the cluster, ingress, storage classes, GPU nodes and observability". Decide the two together: same two variants, different artifact (diagram vs content selectors).

  **Shared vs substrate-specific (sampled 2026-12-07).**
  - Shared (concept/product-level, no OCP machinery): `vllm/quantisation/index.md` — concept, memory math and quantized-weight manifests (lines 23–40; its llm-compressor gap is separately tracked in the Author blind spots finding); `vllm/parameters/` — vLLM runtime tuning, substrate-independent; `preparation/model-catalog/index.md` — the model-catalog concept travels, and the page's mechanics are just a ConfigMap in `rhoai-model-registries` (lines 8, 28) with no OCP-specific APIs; only the UI screenshots are RHOAI-flavored.
  - Substrate-specific (OCP/RHOAI only, would not survive an xKS port): `preparation/inf-smoke-test/index.md` — `oc whoami` (line 25), namespace create/delete lifecycle (line 26), `DataScienceCluster` present (line 27), MaaS CRs in the cluster-shared tenant namespace (line 31), and the `Gateway/openshift-ai-inference` in `openshift-ingress` (line 13); the script confirms the cluster-scoped surface (`scripts/inf-smoke-test.sh`: `clusteroperators` :103, DSC :134–140, `openshift-ingress` Gateway :207–215). Gateway/OCP networking — routes and the `openshift-ingress` Gateway are OpenShift constructs, so every deploy page that verifies via route/gateway host (e.g. `demos/simple-gpu-model-rhoai/`, lines 11, 25, 34: `oc` login, MaaS flag, `oc new-project`) is substrate-bound. Observability — the OOTB dashboards / `PersesDashboard` flow rides the OCP monitoring stack.

  **Current variants state (`hugo.yaml` `params.variants`, lines 79–103).** Two axes exist, neither platform-shaped:
  1. `version` — "RHAIE Version"; options all / 3.4 / 3.5 / 3.6; default 3.6; neutral all; status "RHAIE {value}".
  2. `mode` — "Ops Mode"; options all / gitops / manual / scripted; default all; neutral all; status "{value} steps".

  Nothing consumes them: zero `{{< variant` shortcodes in `content/` (grep, 2026-12-07; matches the Version wording finding). `data/home.yaml` carries no variant state either — the page-top selector (`td-variant-selector.html`, shell module) persists choices in localStorage per the `hugo.yaml` comment (lines 70–78). So axis naming/repurposing is still cheap. Repurpose check: `mode` (gitops/manual/scripted) is an authoring-style axis and `version` is RHAIE-scoped — neither fits a substrate split semantically, and there is no existing `platform` axis. A new third axis is the fit.

  **Proposal (needs product/IA decision).** Add a `platform` axis — label "Platform", options `ocp` ("RHOAI on OpenShift") / `xks` ("RHAII on xKS"), neutral `all`; default `all` (or `ocp` if the manual wants to default to today's substrate — decide). Then:
  1. Wrap substrate-specific pages/steps in `{{< variant platform "ocp" >}}` blocks — smoke-test sections referencing DSC / `openshift-ingress` / MaaS tenant, and the OCP deploy/verify paths in demos.
  2. Leave shared pages (quantisation, parameters, model-catalog) unmarked — neutral "all" shows everything, so unmarked content stays visible under every platform choice.
  3. Add xKS content later via `{{< variant platform "xks" >}}`. Feasibility flag: no RHAII-on-xKS content exists in the repo today, so the axis starts one-sided — acceptable; the cost is a few shortcodes on OCP-only pages now, and the split becomes mechanical once xKS material arrives.

## Resolved

_(move resolved findings here with a short resolution note)_
