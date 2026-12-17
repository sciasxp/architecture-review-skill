# Plan mode

Plan the refactors the whole app needs, in architecture and in security, as an ordered **roadmap in waves**. Read-only: no code, ADR or glossary change. The output is one docsite page; every item on it carries a prompt the user can paste into a clean session, and a chosen item can be handed to `review` mode.

It sits between the other two modes. Like `map`, it covers the whole scoped app; like `review`, every item is a full **candidate** (deletion test, scale fit, trade-off), not a seed. What it adds is the order: which change unblocks which, what goes first because it is a risk, and what each wave leaves green.

Same vocabulary ([VOCABULARY.md](VOCABULARY.md)), same sizing rule: nothing goes on the roadmap whose scale fit is "no". A roadmap is not a target architecture to reach; it is the shortest sequence of changes that moves the scenarios and closes the risks.

## Process

### 1. Ground

Review steps 1–3, unchanged: the project's own rules and ADRs, scope (the whole app by default; a named area if the user gave one), 2–3 quality-attribute scenarios, the fit per [ARCHITECTURE-FIT.md](ARCHITECTURE-FIT.md). Run the hot-spot probe of review step 2: here it ranks, it does not narrow the scope.

Done when: the profile line, the scoped paths, the scenarios and the fit verdict are stated.

### 2. Explore

Review step 4 over the whole scope, with **every** lens that bears on it, the [security lens](lenses/security.md) included (its *Secrets are never copied* rule holds for the whole run). Each candidate carries the fields of review step 4, plus four that the order needs:

| Field | Meaning |
|---|---|
| **Effort** | S (one module, a day or less), M (a few modules, under a week), L (more) |
| **Risk** | what could break, and how the steps contain it |
| **Depends on** | the items whose seam or module it uses, or whose files it rewrites |
| **Fitness rule** | the rule shape from [FITNESS.md](FITNESS.md) that will hold it, in one line |

Security findings split in two: a structural cause (policy spread, a boundary with no validating adapter, sensitive data with no owner) is a candidate; a point fix (a committed key, a cleartext flag, an exported component) is a **fix** item with its own `file:line`, done-when and no trade-off.

Done when: every bearing lens ran (a skipped one is named with its reason), every candidate has all fields, and every `high` security finding is a fix item or part of a candidate.

### 3. Sequence

Order the items into **waves**. Each wave is a set of items that can land in any order once the earlier waves are done, and each leaves the app shippable: build green, suite green, fitness rules green or ratchets no larger than before.

1. **Wave 0, the risks**: every fix item marked `high`. Rotation comes before removal for any exposed secret. Wave 0 never waits for a refactor.
2. **Build the dependency graph** from *Depends on*. Two items that rewrite the same files are serialised even with no dependency. A cycle means the items are one item: merge them.
3. **Enablers first**: an item that creates a seam others use goes in the earliest wave its own dependencies allow.
4. **Rank inside a wave** by value over effort: value is the scenarios it moves plus the `high` findings it resolves; effort S < M < L. Ties go to the hotter area.
5. **Size each wave** to what a team reviews in one pass: at most three M items, or one L item. A wave with an L item holds nothing else that touches its area.
6. **Fitness first**: each wave's rules go in at its start, red or as ratchets with today's baseline, exactly as [REFACTOR.md](REFACTOR.md) step 1 does for one candidate.

Write each wave's **done when** as the commands from the project's rules (build per destination, the suite, the fitness tests) and the result each must give.

Done when: every item sits in one wave, no item precedes one it depends on, and every wave has its done-when. A short roadmap is a result, not a failure: when the fit verdict is *Keep* and the ADRs already hold the big decisions, one wave of two items is the honest plan, and *not-worth-it* records what was weighed.

### 4. Verify

Review step 5's rule, applied to every item in waves 0 and 1 and to every `high` finding: read the code behind the claim. Later waves may carry `<span class="pill gap">unverified</span>`; their action prompt then opens with the step that verifies it.

### 5. Render and hand off

Render per the [page map](#page-map), verify with the checker (`scripts/verify.mjs`), open it, give the absolute path. Then ask: "Which item would you like to take to review?" A picked candidate continues in `review` at **step 6** (it already has every step-4 field; no rescan), and when that review finishes step 8, close the item here as [MAP.md](MAP.md#closing-an-item) describes, with the plan's path. A fix item is closed by whoever ran its prompt.

## Page map

Build it like the review report: [REPORT.md](REPORT.md) `Build` steps 1–5, its template, language rule, tone and *Report additions*, plus MAP.md's [map additions](MAP.md#map-additions) CSS. Written to `${TMPDIR:-/tmp}/architecture-plan-<timestamp>.html`. Item IDs are `P1…` in roadmap order, wave 0 first.

| `id` | `h2` | Component |
|---|---|---|
| — | header | As REPORT.md, with `.toolbar` mark `<repo> / refactor plan`, `.eyebrow` `Refactor plan · <profile(s)> · <scope> · <scale tier>`, `.lede` the fit verdict and the number of waves in one sentence, `.meta` with **Base**, branch, date and `<b>Resolved:</b> 0 of N`. `nav` to every `id` below, then the [map legend](MAP.md#legend) |
| `today` | What is there today? | As REPORT.md |
| `matters` | What matters for this app? | As REPORT.md |
| `urgent` | What cannot wait? | Wave 0: `.callout.risk`, one line per fix item, linked to its `act-` block. Omit with its `nav` link when wave 0 is empty |
| `boundaries` | Where does untrusted input enter? | One `figure.wide`: the areas as `rect.box`, each untrusted source (another app, the network, the user's files, a WebView) as `rect.box.ext` outside them, and one edge per crossing: `path.dash` through a validating adapter, `.leak` where input reaches rules or storage unchecked, with its `A`-style pin. Caption: how many crossings are unchecked. Below it, a `.scroll` > `table` of its pins: ID, `file:line`, what, severity or `applied` pill, the `act-` link of the item that resolves it. Omit when the security lens found no crossing, and say so in the lede |
| `roadmap` | In what order? | One `figure.wide`: one `rect.band` column per wave, labelled `Wave W` in `text.m`; one `rect.box` per item inside its band, ID and title in `text.t`, effort and lens in `text.tag`; dependency arrows as `path.ln` between items. Below it, a `.scroll` > `table`: wave, items, what the wave leaves true, its done-when |
| `item-N` | one per candidate, titled by the deepening | REPORT.md's [candidate section](REPORT.md#candidate-section), plus a `.label` row `Wave W · effort M · depends on P2` and a **Risk** line in the gate grid |
| `not-worth-it` | What was considered and left out? | As REPORT.md |
| `findings` | What else turned up while reading? | As REPORT.md, for the side findings that are not fix items |
| `actions` | What can be handed off? | One `figure` of `.act` blocks in roadmap order, then `details.reference#close-out`; see [Action prompts](#action-prompts) |
| `next` | Where do we start? | `.callout`: the first unresolved item of the earliest wave, linked to its `act-` block, and the sentence that picking it continues in `review` or, for its prompt, in a clean session |

Every item's ID in the `roadmap` table links to its `act-` block; a candidate's ID also links to its `item-N` section.

## Action prompts

Exactly as MAP.md's [action prompts](MAP.md#action-prompts): self-contained, anchored, bounded, verifiable, plain text, with the same seven fields. Field 7 is **Plan** instead of **Map**: the plan file's absolute path and the item's ID. Two additions:

- **Context** names the item's wave and the items it depends on, as titles (the IDs mean nothing in a clean session), and tells the session to stop if those are not done yet.
- A **candidate's** steps are: (1) re-read the evidence and confirm the deletion test still holds; (2) write the plan with the interface, the adapters, the migration steps and the fitness rule, and **stop for approval**; (3) after approval, fitness rule first, then expand → migrate → contract, affected builds and focused tests green after each step, the full suite at the end. A **fix item** uses MAP.md's `A` shape, and a secret's steps start with rotation.

Pills: candidate → `.pill.same` "candidate"; fix item `high` → `.pill.gap`; fix item `friction` → `.pill.spec`. Close-out is MAP.md's [closing an item](MAP.md#closing-an-item), with these targets: the `.act` block, the item's row in the `roadmap` table, its box in the roadmap figure (class `faded`, plus a `✓` after its ID), the `urgent` line or the `item-N` pills, and the `.meta` and `next` callout (name the next unresolved item; when a wave is fully resolved, say so in the `roadmap` table).
