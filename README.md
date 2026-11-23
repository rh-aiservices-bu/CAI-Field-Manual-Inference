Rendered site: https://rh-aiservices-bu.github.io/CAI-Field-Manual-Inference/

# CAI Field Manual — Inference

A guide to the *methodology* of an inference proof-of-concept (PoC) engagement, intended to help SSAs and anyone new to inference work scope, size, run, and support an engagement.

This is not a deeply technical guide — technical how-tos are linked to externally rather than duplicated here. It is not restricted to Inference PoCs; it also applies to services engagements around inference, or in-production deployments.

## Sections

- **Knowledge Prereqs** — generic background reading and concepts useful before starting.
- **Preparation** — smoke tests, model catalog, choosing a model and storage, GPU sizing.
- **vLLM** — upstream vLLM, versions, and the RHAII build.
- **llm-d** — request scheduling and optimisations.
- **Predictive inference** — runtimes and vision models (placeholder).
- **Metrics & Observability** — measuring model performance with dashboards and evals.
- **Day 2** — high availability, upgrades, and advanced networking.
- **Tuning Loop** — baseline, tune, measure, repeat.
- **Demos** — ready-to-run demos for common deployment shapes.
- **Troubleshooting** — methods and tools for troubleshooting a deployment.
- **Additional Support** — who to contact and when.

This repo is the **rendered site + all content**. Look-and-feel, layout
overrides, and build rules come from the
[`CAI-Field-Manual-Shell`](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Shell)
Hugo module (imported via `hugo.yaml` → `module.imports`).

Built with [Hugo](https://gohugo.io/) and the [OINK](https://oink.pgsty.com/)
theme (`github.com/pgsty/oink`, transitively via the Shell module).

## Report issues, propose changes

- **Issues** — file a [GitHub Issue](https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference/issues)
  with the page URL (or the `content/` path) and what you hit.
- **Changes** — PRs to `main` are welcome. Content lives in `content/inference-field-manual/`. Run the publication gate (below) before opening a PR. Merges to `main` deploy automatically via GitHub Actions; repo Settings → Pages → Source must be **GitHub Actions** (one-time admin step).

Where things live:

- `hugo.yaml` — site config: title, baseURL, markup, outputs, module imports, plus the display-option (variant) axes and customize fields (user, cluster). Chrome defaults (`logo`, `offline_search`, `copyright`, `footer_center_info`, `ui`) live in the Shell module's `hugo.yaml` and are deep-merged; site values win on conflict.
- `content/inference-field-manual/` — the manual content, one section per page bundle (`knowledge-prereqs/`, `preparation/`, `vllm/`, `llm-d/`, `predictive-inference/`, `observability/`, `day-2/`, `tuning-loop/`, `demos/`, `troubleshooting/`, `additional-help/`).
- Layouts, assets, and static (chrome): live in the Shell module (`CAI-Field-Manual-Shell`). See that repo's README for what it exports. To pick up shell updates: edit the Shell import's `version:` hash in `hugo.yaml` to the new commit (e.g. `git ls-remote https://github.com/rh-aiservices-bu/CAI-Field-Manual-Shell main | cut -c1-12`), then re-run the publication gate.

## Disclaimers

- **Orientation, not a support statement.** Commands and versions reflect
  what worked during field work when the manual was written; verify against
  the current official product documentation before relying on them.
- **Not official product documentation.** These are field notes from
  prototypes, maintained by project contributors.
- **Prototype.** Structure, pages, and URLs are under development and may
  change or move.

## Clone and render locally

Prerequisites:

- Hugo Extended ≥ 0.168 (`hugo version`)
- Go ≥ 1.27 — no Node.js needed (Hugo modules fetch the theme)

```sh
git clone https://github.com/rh-aiservices-bu/CAI-Field-Manual-Inference.git
cd CAI-Field-Manual-Inference
hugo server
```

With a path in `baseURL`
(`https://rh-aiservices-bu.github.io/CAI-Field-Manual-Inference/`), the dev
server serves at `http://localhost:1313/CAI-Field-Manual-Inference/` — a 404
at the root is expected, not a broken build. Builds use the Shell commit pinned in
`hugo.yaml` `module.imports[].version`, not Shell `main` — deliberate, commit-precise;
the `hugo.work` workspace replacement below overrides it only for testing unpushed Shell work.

To verify a Shell working-tree change locally (before it is pushed), add a
workspace replacement — create `hugo.work` in this repo root containing:

```
go 1.27.3

use .

replace github.com/rh-aiservices-bu/CAI-Field-Manual-Shell => ../CAI-Field-Manual-Shell
```

Then run with the workspace:

```sh
HUGO_MODULE_WORKSPACE=hugo.work hugo server
```

Verify with `hugo config` / `hugo mod graph` that the replacement is active.
`hugo.work` is gitignored — never commit it.

### Publication gate

One implementation, used locally and by CI (both the deploy build and PR
checks run it). Locally the raw build is enough:

```sh
hugo --cleanDestinationDir --gc --minify --environment production \
  --printPathWarnings 2>&1 | grep -i warn | grep -v "css.Sass: libsass"
```

In CI the gate runs via the Shell checkout:

```sh
shell/scripts/publication-gate.sh --baseURL "https://example.invalid/docs/"
```

The build must succeed and the only WARN allowed is the known oink libsass
deprecation; anything else fails with exit 1.

Optional contract check (needs sibling Shell clone + `public/` from the
production build):

```sh
sh ../CAI-Field-Manual-Shell/scripts/check-contracts.sh
```

Note: `--panicOnWarning` is intentionally not used. The pinned theme version
(v1.4.0) still transpiles SCSS with Hugo's deprecated LibSass, which emits a
WARNING on Hugo ≥ 0.153 and would abort the build. The gate asserts the build
emits no WARN lines other than the known libsass one. Revisit when the theme
moves to the Dart Sass transpiler.

## One-time admin

- **GitHub Pages**: Settings → Pages → Source = **GitHub Actions**.
