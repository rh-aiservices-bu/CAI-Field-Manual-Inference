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


## Resolved

_(move resolved findings here with a short resolution note)_
