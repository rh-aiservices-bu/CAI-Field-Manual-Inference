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

## Resolved

_(move resolved findings here with a short resolution note)_
