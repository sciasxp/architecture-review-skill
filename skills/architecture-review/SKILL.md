---
name: architecture-review
description: Review a codebase's architecture on any stack, through profiles detected from the repo (apple: Swift/iOS/macOS; android: Kotlin/Java; others fall back to a generic profile): identify the styles already in use, size the target to the project, report deepening candidates as a visual HTML report, grill the chosen one, then execute the refactor and lock it in with fitness functions. A second mode, map, draws the current architecture as an annotated diagram (attention points, solutions already applied, styles, refactor opportunities) without changing code. A third mode, plan, orders every refactor the app needs, in architecture and security (OWASP MASVS/ASVS), into a roadmap of waves with a prompt per item, without changing code.
disable-model-invocation: true
---

# Architecture Review

Surface architectural friction in a codebase, propose **deepening** refactors sized to the project, execute the one the user picks, and lock the decision in with a **fitness function** so it cannot silently regress.

The aim is **fit**, not purity: the right architecture is the smallest one whose seams carry real variation. A solo app with five screens is better served by the framework's native pattern with two seams at I/O than by Clean Architecture with four layers. Every layer is a cost; it earns its place with two adapters or a dependency direction the project actually needs.

Vocabulary and the rulings between the source books live in [VOCABULARY.md](VOCABULARY.md). Read it first and use its terms exactly in every candidate, plan and report. If the `codebase-design` skill is installed (it may be namespaced, e.g. `mattpocock-skills:codebase-design`), load it too: it carries the full deep-module glossary, the dependency categories for deepening, and the design-it-twice pattern.

Everything that depends on the stack (probes, styles, platform lens, fitness templates, refactor guards) lives in a **profile** under `profiles/`. [PROFILES.md](PROFILES.md) detects which ones apply; both modes start there.

## Modes

| Mode | Use when the user wants | Does | Follow |
|---|---|---|---|
| `review` (default) | to improve the architecture | steps 1–8 below: candidates, grilling, refactor, lock-in | this file |
| `map` | to see the architecture as it is today ("map", "draw", "diagram the current architecture", "desenhar a arquitetura atual") | read-only: an annotated diagram with attention points, solutions already applied, styles and refactor opportunities | [MAP.md](MAP.md) |
| `plan` | a refactoring roadmap for the whole app, architecture and security together ("plan the refactors", "refactor roadmap", "planejar as refatorações") | read-only: every candidate with its full fields, security fixes first, ordered into waves that each leave the build green, a prompt per item | [PLAN.md](PLAN.md) |

If the request does not say, run `review`. A `map` opportunity the user picks continues in `review` at step 4, for that one seed. When it finishes step 8, close the item in the map file per [MAP.md](MAP.md#closing-an-item). A `plan` candidate the user picks continues at step 6 (its step-4 fields are complete), and is closed in the plan file the same way.

## Process (`review` mode)

### 1. Detect the profile and read the project's own rules

Detect the profile(s) per [PROFILES.md](PROFILES.md) and read each active `PROFILE.md`; every probe below runs with its **source set** block in front.

Read `CLAUDE.md` / `AGENTS.md`, the domain glossary (`GLOSSARY.md` or `CONTEXT.md`), and ADRs (`docs/adr/` or similar). Note the build/test commands, the module manifest and generator (the profile's *Project rules*) and the branch/commit conventions: the refactor step obeys them. ADRs record decisions this review does not re-litigate unless the friction is real enough to reopen one, and then it says so explicitly.

### 2. Scope

**Scope before you scan: YAGNI.** Deepening pays off in future changes, so weight the code that changes.

- If the user named a direction (a feature, a module, a pain point), take it.
- Otherwise find the **hot spots**: churn over a good stretch of history.

```bash
git log --since="6 months ago" --name-only --pretty=format: -- "${PATHSPEC[@]}" "${TESTX[@]}" | grep -v '^$' | grep -vE "$SKIP" | sort | uniq -c | sort -rn | head -30
```

No commits in that window (a dormant repo): use the 12 months up to the last commit, and say so.

Then name the 2–3 **quality attributes** that matter most for this app, inferred from evidence (tests, targets, README, issues): e.g. testability, modifiability of a volatile integration, launch time, offline correctness, multi-platform reuse. Write each as a one-line scenario (see [lenses/quality-attributes.md](lenses/quality-attributes.md)). Candidates are ranked by how much they move these, not by how many principles they satisfy.

Done when: the profile line is stated, and a scoped set of paths and 2–3 written scenarios exist.

**Budget and stops.** State the scoped paths before scanning. Use only a time or budget limit stated by the user or exposed by the harness; if neither is available, say it is unknown rather than guessing. If a known limit is tight, narrow the scope and say so; do not drop the evidence or completion gates. Do not stop with a candidate lacking `file:line` evidence or before the report verification gate in [REPORT.md](REPORT.md#build) passes: the checker exits 0 and captures are legible. If Playwright is unavailable, report that instead of claiming verification.

### 3. Fit: identify what is already there

Brownfield first. Before proposing anything, identify the architectural style(s) in use and the project's scale, following [ARCHITECTURE-FIT.md](ARCHITECTURE-FIT.md). The output is a **fit verdict**:

- **Keep**: the style fits; candidates deepen modules *within* it.
- **Evolve**: the style fits most of the app, one area outgrew it; candidates extract or merge seams locally, in the existing style's idiom.
- **Migrate**: the style itself is the friction across the scoped area (rare; needs evidence from several hot spots, and the target comes from the sizing rubric, which may mean *fewer* layers, not more).

Done when: every top-level source area is assigned a style (or "mixed: X + Y"), the scale tier is stated with its numbers, and the verdict names its evidence.

### 4. Explore through the lenses

Walk the scoped area yourself, loading the lens files as you need them. Delegate to a sub-agent only when the area does not fit in one context or an independent second read is worth its cost; then hand it VOCABULARY.md, the fit verdict, the scenarios, the lens files that bear on that area, and the active profile's `PROFILE.md` (its *Source set* and *Lens hooks*) and `platform.md`:

| Lens | File | Looks for |
|---|---|---|
| Depth | [lenses/depth.md](lenses/depth.md) | shallow modules, pass-throughs, leaking seams |
| Domain | [lenses/domain.md](lenses/domain.md) | bounded contexts, ubiquitous language, persistence models in the domain, missing anti-corruption adapters |
| Dependencies | [lenses/dependencies.md](lenses/dependencies.md) | dependency direction, framework imports in the core |
| Platform | the profile's `platform.md` ([apple](profiles/apple/platform.md), [android](profiles/android/platform.md)) | isolation/threading as seams, persistence ownership, lifecycle, platform shells, second consumers, build modules as enforcement |
| Change | [lenses/change.md](lenses/change.md) | orthogonality, knowledge duplication, reversibility, broken windows |
| Granularity | [lenses/granularity.md](lenses/granularity.md) | modules to split or merge, data ownership |
| Quality attributes | [lenses/quality-attributes.md](lenses/quality-attributes.md) | scenarios the current structure cannot meet |
| Security | [lenses/security.md](lenses/security.md) | trust boundaries crossed unchecked, security policy spread over call sites, secrets and sensitive data without an owner (never copy a secret's value) |
| Code | [lenses/code.md](lenses/code.md) | naming and readability *inside* a candidate (never a candidate on its own) |

Each lens runs its generic probes plus the profile's hooks for that lens. Each candidate carries: the lens(es) that found it, evidence as `file:line`, the **deletion test** result, its **scale fit** (does the project's tier justify it?), and its **trade-off**: what gets better and what gets worse. A candidate with no cost listed is not finished.

The walk also surfaces **side findings**: bugs and risks met while reading (each with `file:line`), and doc drift, where `CLAUDE.md` / `AGENTS.md` / `docs/` / a code comment contradicts the code (each with the doc location and the code location).

Done when: every lens that bears on the scoped area was applied (a lens that plainly does not apply to this app is skipped, and the report says which and why) and each returned zero or more candidates with all fields filled, plus its side findings. Drop candidates whose scale fit is "no": record them in the report's "Considered, not worth it at this size" list so they are not re-suggested.

### 5. Report

A delegated read can be wrong: before rendering, verify by reading the code behind the claims of the top recommendation and every side finding. A claim still unverified is marked "unverified" in the report.

Render the candidates as an offline HTML report in the bundled docsite layout following [REPORT.md](REPORT.md), verify it with the bundled checker, open it, and give the user its absolute path. Do NOT propose interfaces yet. Ask: "Which of these would you like to explore?"

### 6. Grill the chosen candidate

Load the `grilling` skill if installed (otherwise interview the user one question at a time) and walk the decision tree: constraints, dependencies, the shape of the deepened module, which seam, which adapters sit behind it (prod + test is the usual pair), which tests survive, how the change migrates incrementally, and which **fitness function** will hold the decision.

Keep the domain model current as decisions crystallize (load `domain-modeling` if installed):

- New concept named → add it to the glossary (create the file lazily).
- Fuzzy term sharpened → update the glossary on the spot.
- Candidate rejected for a load-bearing reason → offer an ADR so future reviews do not re-suggest it.
- Alternative interfaces wanted → use `codebase-design`'s design-it-twice pattern.

Done when: a written **migration plan** exists: ordered steps, each small enough to keep the build green, plus the fitness rule(s) and the ADR title. Show it and wait for the user's approval.

### 7. Refactor

Execute the approved plan following [REFACTOR.md](REFACTOR.md): fitness function first, then expand → migrate → contract. Keep affected builds and focused tests green after each step; run the full suite at lock-in. Give a checkpoint after every step.

### 8. Lock in

Done when all hold, verified by command output, not assumed:

- The fitness function(s) from [FITNESS.md](FITNESS.md) exist in the test target and pass; any ratchet baseline is empty or its remaining entries are listed in the ADR.
- Build and the full test suite pass on every affected platform/destination.
- The ADR is written (`docs/adr/NNNN-<slug>.md`: context, decision, consequences, the fitness test that enforces it).
- The glossary reflects any new or sharpened term.

Report what was done, what was verified (with the commands), and anything skipped or left in the baseline.
