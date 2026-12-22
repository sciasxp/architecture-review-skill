# The page

Every run renders **one page**, a **docsite**, built on this skill's own [assets/template.html](assets/template.html), the component catalogue in [references/components.md](references/components.md) and the checker [scripts/verify.mjs](scripts/verify.mjs). Nothing outside this skill is needed; do not fall back to another layout.

One offline HTML file (CSS, SVG and JS inline; no CDN, no web fonts, no Mermaid), written outside the repo to `$PAGES/<YYYYMMDD-HHMMSS>-<slice>.html` (`$PAGES` is set in [SKILL.md](SKILL.md#0-resume); `<slice>` is `full`, `map`, `plan` or `review`), opened (`open <path>` on macOS, `xdg-open <path>` on Linux), its absolute path given to the user. Prose in the user's language (set `<html lang>` and translate the toolbar buttons, their `aria-label`s, the `noscript` note and the footer to match); the VOCABULARY.md terms stay in English.

Two altitudes (the **penthouse** and the **engine room**): the top of the page lets someone who never opens the IDE make the call; the sections below carry the code-level evidence. The docsite rule holds: **figure first**, the prose only sets up and captions the figure.

## Build

1. Copy `assets/template.html` from this skill. Keep its `<style>` and `<script>` as they are; append the [style additions](#style-additions) at the end of the `<style>`.
2. Fill the sections in the [page map](#page-map), each as `section.read` (an `h2` and at most two short paragraphs) followed by its `figure` or structured component.
3. Draw every diagram as inline `svg.dia` with the [diagram conventions](#diagram-conventions). No hex outside `:root`.
4. Review all prose, captions, SVG text and `aria-label`, in the report's language: if the `humanizer` skill is installed, run it over them; either way, reread the page for generated-text tells (one-line closers, forced triads, "not X, but Y" contrasts, excess dashes, inflated adjectives) and fix each. Text changed here goes back through the review.
5. Verify with `node <this skill dir>/scripts/verify.mjs <page.html> <scratch dir>/page-shots`, run from a folder where the `playwright` package resolves (when it does not: `npm i playwright && npx playwright install chromium` in a scratch folder, and run from there; a global `npm i -g` is not found). Done when it exits 0 and the light, dark and 375 px captures are legible; look at each figure in light and dark, since pin labels and box text overflow is the usual defect. If Playwright is not available, say so in the reply; do not claim the page was verified.

## Page map

The page adapts to the project: a section with nothing to show is omitted with its `nav` link, and the lede says so when the absence is news ("no attention points found"). A small app gets a short page; never pad one. **Slice** names the slices that show the section.

| `id` | Slice | `h2` (question the reader brings) | Component |
|---|---|---|---|
| — | all | header | `.toolbar` mark `<repo> / architecture`; `.eyebrow` `Architecture · <profile(s)> · <scope> · <scale tier>`, plus the slice when it is not `full`; `h1` the repo name; `.lede` the architecture as it is, the fit verdict and the number of waves, in one or two sentences; `.meta` with `data-fontes` = the scoped paths (a space inside a path as `%20`), **Base** = `git rev-parse --short HEAD`, branch, date and `<b>Resolved:</b> 0 of N` (N = the `.act` blocks); `nav` to every `id` present; then the [legend](#legend) |
| `today` | all | What is there today? | `.compare-row` per top-level area: area + path, style and consistency, fit verdict pill (`Keep` / `Evolve` / `Migrate`). Then `.stats.row` with the scale-tier numbers |
| `matters` | not `map` | What matters for this app? | `.gate-grid` (`.g3` when there are 3), one column per quality-attribute scenario |
| `top` | not `map` | What to tackle first? | `.gate-grid.g3` for the first unresolved item of the earliest wave: **Effort** S/M/L, **Risk** (what could break, how it is contained), **Option value** (what becomes cheap, how reversible). `.callout` naming the item, with links to its section and its `act-` block, and the sentence that picking it continues here or, for its prompt, in a clean session |
| `urgent` | not `map` | What cannot wait? | Wave 0: `.callout.risk`, one line per fix, linked to its `act-` block. Omit with its `nav` link when wave 0 is empty |
| `map` | `full`, `map` | What does it look like? | One overview `figure` (see below). Add one `figure` `area-N` per area with three or more pins in the tables (not only those drawn on the overview), titled by the area, drawn with the same conventions at type or module level |
| `hotspots` | `full`, `map` | Where does change meet risk? | One `figure` with an `svg.dia` bar chart, one row per area sorted by file changes: a `rect.bar` whose length is the file-change count, the count at its end, the test ratio in a `text.tag` to the right, and the area's `A` pin IDs after it. Rows of the three *hot* areas use `rect.bar.hot`. Caption: the area where most changes, a low test ratio and `A` pins coincide |
| `migrations` | `full`, `map` | Where is it heading? | One `figure` with an `svg.dia`, one row per migration: a 100%-wide `rect.track`, the new side's share as `rect.bar` inside it, the share at the window's start as a `path.dash` tick, the old → new names on the left, `share then → now` on the right, and the trend pill (`advancing` → `.pill.same`, `stalled` → `.pill.adapt`, `reverting` → `.pill.gap`) in the table below it: migration, old/new probes, counts per snapshot, trend |
| `rules` | `full`, `map` | Does the code follow the written rules? | `.scroll` > `table`: rule (short), `source:line`, status pill (`held` → `.same`, `partial` → `.adapt`, `broken` → `.gap`, `unchecked` → `.spec`), evidence in one line, linked `S`/`A` |
| `patterns` | `full`, `map` | Which design patterns does the code use? | One `figure.wide` holding a `.patterns` grid of cards. Each card is a `div.card`: `h3` with the pattern name and its status pill (`applied` → `.pill.same`, `partial` → `.pill.adapt`, `misapplied` → `.pill.gap`, `duplicated` → `.pill.adapt`), an `svg.dia` of about 560 × 240 units drawing the pattern's roles as boxes (role in `text.tag`, project type in `text.t`, `file:line` in `text.s`) joined by `path.ln`, and one line saying what the pattern buys here or how it fails, with its `S`/`A` link. Below the grid, a `.scroll` > `table` of the remaining patterns: pattern, where, status |
| `attention` | all | Where does it hurt? | `.scroll` > `table`: ID, `file:line`, one-line description, kind (friction, bug, security, doc drift), lens, severity pill (`high` → `.pill.gap`, `friction` → `.pill.spec`), the item that resolves it (linked), "standalone" (`map` slice) or "left out" (linked to `not-worth-it`). A doc drift gives the doc's claim and its location (`CLAUDE.md:42`), then what the code does and its location (`Foo.swift:17`) |
| `solutions` | `full`, `map` | What is already solved? | `.scroll` > `table`: ID, solution, where (`file:line`), reference file, the "counts when" evidence in one line |
| `boundaries` | not `map` | Where does untrusted input enter? | One `figure.wide`: the areas as `rect.box`, each untrusted source (another app, the network, the user's files, a WebView) as `rect.box.ext` outside them, and one edge per crossing: `path.dash` through a validating adapter, `.leak` where input reaches rules or storage unchecked, with its `A`-style pin. Caption: how many crossings are unchecked. Below it, a `.scroll` > `table` of its pins: ID, `file:line`, what, severity or `applied` pill, the `act-` link of the item that resolves it. Omit when the security lens found no crossing, and say so in the lede |
| `roadmap` | not `map` | In what order? | One `figure.wide`: one `rect.band` column per wave, labelled `Wave W` in `text.m`; one `rect.box` per item inside its band, ID and title in `text.t`, effort and lens in `text.tag`; dependency arrows as `path.ln` between items. Below it, a `.scroll` > `table`: wave, items, what the wave leaves true, its done-when |
| `item-N` | not `map` | one per candidate, titled by the deepening ("Collapse the review pipeline into one module") | see [Candidate section](#candidate-section) |
| `not-worth-it` | not `map` | What was considered and left out? | `.scroll` > `table`: candidate, lens that raised it, why the scale tier does not justify it ("one adapter only; app is single-platform"). It keeps future reviews from re-suggesting them |
| `opportunities` | `map` | What could be refactored? | `.scroll` > `table`: ID, the note, lens, effort S/M/L, the `A` it resolves or the scenario it moves. Intro line: "Seeds, not candidates: no deletion test or trade-off yet." |
| `actions` | all | What can be handed off? | One `figure` of `.act` blocks in roadmap order (`map` slice: `high` `A`, then `R` in the order of `next`, then `friction` `A`), each with a copyable prompt for a clean session, then the `details.reference#close-out` block; see [Action prompts](#action-prompts) and [Closing an item](#closing-an-item). The one section that is copy material, not a figure |
| `next` | `map` | Where would a review start? | `.callout` naming the top one to three `R` (most `high` points resolved, cheapest first) with links to their rows, and the sentence that picking one continues here at step 4 or, for a prompt, in a clean session (link to its `act-` block) |

Omit `migrations` with no migration in progress, `rules` with no written rule, `patterns` with no confirmed pattern, `hotspots` with fewer than three areas, `roadmap`'s figure (keep its table) with fewer than three items, and `actions` when there is nothing to hand off. Zoom figures (`area-N`) get a `nav` link each.

IDs link up: in `attention`, `opportunities` and `roadmap` the ID cell links to its `act-` block when it has one; a candidate's ID also links to its `item-N` section. A claim not verified by reading the code carries `<span class="pill gap">unverified</span>` in its row, and its action prompt opens with the step that verifies it.

### The overview figure

One `svg.dia` in a `figure.wide`, about 1240 units wide, as tall as needed, readable at a glance. Give the layout air: at least 40 units between boxes, 40 between a band edge and its boxes, 40 between bands, and box height about 100. The same spacing and `figure.wide` apply to every `area-N` figure.

- **Bands**: one `rect.band` per architectural style, grouping the areas that follow it, its style name and consistency in a `text.m` at the band's top-left. Each box carries its own style tag, `<style> · <consistency>`, in a `text.tag` on its last line; at 11 px mono a tag needs about 8 units per character plus 24, so size the box to its tag. A mixed or drifting app shows two bands; that is the point of the figure.
- **Boxes**: nodes from the inventory, at most about 15. More than that: merge the leaves into their parent and zoom in an `area-N` figure.
- **Edges**: depends-on arrows; leaks in `.leak`. Draw the main ones only and say so in the section text.
- **External dependencies** (packages, system frameworks) sit outside the bands as `rect.box.ext`.
- **Pins**: on the box (or edge midpoint) they belong to. At most about 12 on the overview, ranked by severity then leverage; the tables hold all of them. Pin text is its ID.
- **Notes**: an opportunity (a candidate `P`; an `R` in the `map` slice) is drawn as a `rect.note` next to the area, at most two `text.s` lines and 12 words, joined to its box by a short `path.dash`. Draw the top three only; the others live in the table.
- **Hot boxes**: the three *hot* areas get `rect.box.hot` on the overview, so change pressure reads before any table.
- Each SVG carries `<title>` and `<desc>`; the `desc` states the architecture in words (areas, styles, the dependency direction, the pins that matter) so the figure reads without seeing it.

## Candidate section

One `section.read` + one `figure` per candidate, in roadmap order. One sentence per field.

```html
<section class="read" id="item-1">
 <h2>Collapse the review pipeline into one module</h2>
 <div class="pills"><span class="pill same">Strong</span><span class="pill adapt">Evolve</span><span class="label">depth · change</span><span class="label">scale fit: yes</span></div>
 <p class="label">P1 · Wave 1 · effort M · depends on: none</p>
 <p><b>Problem.</b> What hurts, in core terms.</p>
 <p><b>Solution.</b> What changes, in plain words; no interface design yet.</p>
</section>
<figure>
 <div class="fig-title">Before → after: five pass-through hops become one deep module</div>
 <div class="scroll"><svg class="dia" viewBox="0 0 916 320" role="img" aria-labelledby="c1-t c1-d">…</svg></div>
 <figcaption>What to look at, in one sentence.</figcaption>
 <div class="gate-grid">
  <div><b>Wins</b><span>locality: rules in one module · tests cross one interface</span></div>
  <div><b>Costs</b><span>indirection added, migration steps, build-time hit, learning cost</span></div>
  <div><b>Risk</b><span>what could break, and how the steps contain it</span></div>
  <div><b>Scenario moved</b><span>scenario name: before → after</span></div>
  <div><b>Fitness function</b><span>rule shape: "Domain imports Foundation only"</span></div>
 </div>
 <p class="callout warn"><b>Contradicts ADR-NNNN.</b> Worth reopening because…</p>
 <details class="reference"><summary>Evidence (N files)</summary><div class="body"><pre>Sources/Review/Pipeline.swift:42 …</pre></div></details>
 <details class="reference"><summary>While we are here</summary><div class="body">code-lens notes</div></details>
</figure>
```

- **Pills**: strength `Strong` → `.pill.same`, `Worth exploring` → `.pill.gap`, `Speculative` → `.pill.spec`; verdict `Keep` → `.same`, `Evolve` → `.adapt`, `Migrate` → `.gap`. Lens tags and scale fit as `.label`.
- **Before / After**: one SVG, before on the left half, after on the right, a thin `.dash` divider and the words "Before" / "After" as `.label`-styled `text.m` at the top. About 320 units tall.
- **Wins**: items of ≤6 words in core terms, joined by `·`.
- **ADR callout** only when the candidate contradicts an ADR; **While we are here** only when the code lens left notes.

## Diagram conventions

Same shapes in every figure, so the legend is learned once:

| Meaning | SVG |
|---|---|
| module | `rect.box` |
| deep module | `rect.box.deep` (thick, filled) |
| seam | `path.dash` |
| call / import | `path.ln` with `marker-end="url(#arrow)"` |
| leak / wrong-direction dependency | `path.ln.leak` with `marker-end="url(#arrow-leak)"` |
| faded internals (after a collapse) | any shape inside `g.faded` |

Maps add these:

| Meaning | SVG | Colour |
|---|---|---|
| attention point `A` | triangle pin on the box corner | `--inv` (friction), `--danger` (`.hi`, high) |
| applied solution `S` | circle pin | `--w2` |
| opportunity `P` (`R` in the `map` slice) | `rect.note` with a diamond pin | `--w3` |
| style band | `rect.band` | `--line`, dotted |
| external dependency | `rect.box.ext` | `--muted`, dashed |

The shape alone tells the kind (triangle, circle, diamond), so the figure survives greyscale and colour-blind reading. The legend shows the three pins and the band once, in the header.

Pin markup, translated to the box's top-right corner (`transform="translate(x y)"`):

```html
<g class="pin pin-a"><path d="M0,-17 L17,13 L-17,13Z"/><text y="9">A1</text></g>
<g class="pin pin-s"><circle r="13"/><text y="4">S1</text></g>
<g class="pin pin-r"><path d="M0,-15 L15,0 L0,15 L-15,0Z"/><text y="4">R1</text></g>
```

Smaller shapes do not hold a two-character label. Two pins on one corner sit 30 units apart.

For a candidate, pick the pattern that shows the point; vary them across candidates:

- **Call flow**: boxes and arrows, the leaking edges in `.leak`, the deep module in `.deep`.
- **Sequence**: vertical lifelines (`path.dash`) with horizontal `path.ln` messages; "before: 5 hops; after: 1".
- **Mass diagram**: per module, an interface rectangle above an implementation rectangle. Shallow: similar heights. Deep: short interface, tall implementation.
- **Cross-section**: horizontal bands for the modules a call passes through; before many thin pass-through bands, after one thick band (good for over-architected Clean/VIPER stacks collapsing).
- **Call-graph collapse**: nested boxes before, one `.deep` box with a `g.faded` interior after.
- **Dependency arrows**: targets/folders as boxes, arrows for imports, wrong-direction arrows in `.leak` (dependency lens).

Each SVG carries `<title>` and `<desc>` (the `desc` states the before → after in words, so the figure reads without seeing it). Define `#arrow-leak` next to the template's `#arrow` in the first SVG that needs it.

### Legend

One `.legend` in the header, after `nav`, holding the keys the page uses, so no figure repeats it: the module, seam, call and leak shapes, and on a page with a map the pins, band and external box. Each key is a small inline `svg.dia` drawing the real shape:

```html
<span><svg class="dia" viewBox="-18 -18 36 36" aria-hidden="true"><g class="pin pin-a"><path d="M0,-17 L17,13 L-17,13Z"/></g></svg>Attention point (A)</span>
```

Repeat for the circle, the diamond, a `rect.band` and a `rect.box.ext` (those two with `viewBox="0 0 28 28"`).

## Style additions

Append to the template's `<style>`; tokens only:

```css
.pill.spec{color:var(--muted)}
.read .pills{margin-bottom:12px}header .legend{margin:18px 0 0}
figcaption+.gate-grid{margin-top:18px}
.stats.row{grid-template-columns:repeat(auto-fit,minmax(110px,1fr));margin-top:18px}
@media(min-width:721px){.gate-grid.g3{grid-template-columns:repeat(3,1fr)}}
.callout.warn b{color:var(--inv)}.callout.risk b{color:var(--danger)}
.dia .deep{fill:var(--code-bg);stroke:var(--fg);stroke-width:3}
.dia .leak{stroke:var(--danger)}.dia .ah-leak{fill:var(--danger)}
.dia .faded{opacity:.35}
.dia .band{fill:none;stroke:var(--line);stroke-width:1.5;stroke-dasharray:2 6}
.dia .pin text{fill:var(--surface);font:800 10.5px var(--ui);text-anchor:middle}
.dia .pin-a path{fill:var(--inv)}.dia .pin-a.hi path{fill:var(--danger)}
.dia .pin-s circle{fill:var(--w2)}.dia .pin-r path{fill:var(--w3)}
.dia .note{fill:var(--surface);stroke:var(--w3);stroke-width:1.5;stroke-dasharray:4 3}
.dia .ext{stroke-dasharray:6 4;stroke:var(--muted)}
.dia .tag{fill:var(--muted);font:11px var(--mono)}
.dia .hot{stroke:var(--inv);stroke-width:3}
.dia .bar{fill:var(--w2)}.dia .bar.hot{fill:var(--inv)}
.dia .track{fill:none;stroke:var(--line);stroke-width:1.5}
.patterns{display:grid;gap:18px}@media(min-width:900px){.patterns{grid-template-columns:1fr 1fr}}
.patterns .card{border:1px solid var(--line);border-radius:12px;padding:14px 16px}.patterns h3{margin:0 0 8px;display:flex;gap:10px;align-items:center}
.wide .patterns svg.dia{min-width:0}
.act{padding:18px 0;border-top:1px solid var(--line)}.act:first-child{padding-top:0;border-top:0}.act:last-child{padding-bottom:0}
.act h3{margin:0 0 8px;display:flex;gap:10px;align-items:center;flex-wrap:wrap}.act p{margin:0 0 8px}
.act.done h3{color:var(--muted)}.act.done .command{opacity:.55}tr.done td{color:var(--muted)}tr.done td:first-child a{text-decoration:line-through}
.legend svg.dia{min-width:0;width:20px;height:20px;display:inline-block;vertical-align:-5px;margin-right:6px}
figure.wide{--wide:min(1320px,calc(100vw - 36px));width:var(--wide);margin-inline:calc((100% - var(--wide))/2)}
.wide svg.dia{min-width:1040px}
@media print{figure.wide{width:auto;margin-inline:0}.wide svg.dia{min-width:0}}
```

```html
<marker id="arrow-leak" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path class="ah-leak" d="M0,0 L10,5 L0,10Z"/></marker>
```

`figure.wide` breaks out of the 960 px reading column on wide screens and falls back to the column width on narrow ones; the SVG scrolls inside `.scroll` below 1040 px.

## Tone

Plain, short, core terms without ceremony. Name gains as locality, leverage or a scenario measure. A sentence that could be a bullet becomes a bullet. A diagram that needs a paragraph gets redrawn.

## Action prompts

One block per **actionable item**: every `P`. In the `map` slice, every `R`, and every `A` that no `R` resolves ("standalone"). An `A` that an item resolves is not repeated: it goes into that item's prompt as evidence. `S` pins are not actionable.

The prompt is pasted into a session that has none of this conversation, this page or the skill. So it must stand alone:

- **Self-contained.** No "see the page", no pin IDs as references (`A3` means nothing there; the one exception is the Page field, where the ID is the key into the file), no "as discussed". Say the thing in core terms and give `file:line` for the evidence.
- **Anchored.** It names the repo, the profile, the base commit and branch from the page's `.meta`, and tells the session to re-read the evidence first: the code may have moved since the base commit, and if the evidence no longer holds, to stop and say so.
- **Bounded.** It names what is out of scope, so the session does not widen the change.
- **Verifiable.** The done-when line names the real commands from the project's rules (build, the test target or filter, the grep or fitness test that proves the problem is gone), never "tests pass". It asks the session to report what ran and what was skipped.
- **Plain text.** No markdown fence inside the block, no hex, no HTML; it lands in `pre` as it is, in the page's language (field labels translated, identifiers untouched).

Fields, in this order, one short paragraph or list each (the first six stand alone; the seventh only closes the item on the page):

1. **Context**: repo, profile, scale tier, base commit and branch; read `CLAUDE.md` / `AGENTS.md` and the ADRs first, they win over the prompt. For a roadmap item, also its wave and the items it depends on, as titles, and the instruction to stop if those are not done yet.
2. **Problem**: what hurts, in core terms, with the evidence `file:line`s (for a candidate or an `R`, the `A` evidence it resolves).
3. **Goal**: the observable end state, one sentence.
4. **Steps**: two to five, ordered, each small enough to keep the build green.
5. **Out of scope**: what not to touch.
6. **Done when**: the commands and the result each must give.
7. **Page**: the absolute path of the page and the item's ID: "When Done when has passed, open `<path>`, read its `#close-out` section and apply it to item `<ID>`. If the file is gone, say so and skip this step; do not recreate it."

Three shapes:

- **Fix (a `P` fix, or a standalone `A`):** the steps are reproduce or pin the problem with a failing test or probe, fix it, rerun. A secret's steps start with rotation. A doc drift fixes the side that is wrong and says which. Unverified: step 1 verifies the claim, and "if it is false, stop and report".
- **Candidate:** (1) re-read the evidence and confirm the deletion test still holds; (2) write the plan with the interface, the adapters, the migration steps and the fitness rule, and **stop for approval**; (3) after approval, fitness rule first, then expand → migrate → contract, affected builds and focused tests green after each step, the full suite at the end, commits by the project's rules. If the `architecture-review` skill is installed it may be used from step 1; the prompt does not depend on it.
- **`R` (a seed):** it has no deletion test or trade-off yet, so the prompt does not ask for the change straight away. Steps: (1) re-read the evidence and run the deletion test on the candidate shape; (2) write the plan, with what gets better, what gets worse and the fitness rule that would hold it, and **stop for approval**; (3) after approval, expand → migrate → contract, green build and tests after each step, one commit per step following the project's commit rules. If the `architecture-review` skill is installed it may be used from step 1; the prompt does not depend on it.

Markup, one per item inside a single `figure`; `id` is `act-` plus the item's ID; the button ships `hidden` and the template script shows it (without JavaScript the prompt stays selectable):

```html
<figure>
 <div class="act" id="act-P1">
  <h3>P1 · Collapse the review pipeline into one module <span class="pill same">candidate</span> <span class="label">effort M</span></h3>
  <p>One line: why this item, the `A` it resolves and the scenario it moves.</p>
  <div class="command">
   <div class="command-top"><span class="label">Prompt for a clean session</span><button class="copy" hidden data-done="Copied">Copy</button></div>
   <pre>Context: …
Problem: …
Goal: …
Steps: …
Out of scope: …
Done when: …
Page: /Users/…/.architecture-review/…-full.html, item P1: …</pre>
  </div>
 </div>
 <details class="reference" id="close-out"><summary>How to close an item in this page</summary><div class="body">…the list from Closing an item…</div></details>
</figure>
```

Pills: candidate → `.pill.same` "candidate"; `R` → `.pill.same` "seed"; fix or `A`, `high` → `.pill.gap`, `friction` → `.pill.spec`. An open block is exactly `class="act"` and a closed one `class="act done"`: resuming a page counts them. Translate the button, its `data-done` and the label to the page's language.

## Closing an item

An item is **resolved** when its *Done when* commands ran and passed, shown by their output. Partial work is not resolved: say what is left. Whoever resolves it updates the page, whether that is a clean session following an action prompt or this skill at the end of step 8. Closing never recomputes anything: it edits the page in place and keeps every ID, so no pin is renumbered.

Write this list into the page as the `#close-out` block (in the page's language, class names untouched), because the session that closes the item has not read this file:

1. **The item block** (`#act-<ID>`): add class `done` to the `.act`, replace its pill with `<span class="pill same">resolved</span>`, and add one line `Resolved <date> at <short sha>: <what changed in one sentence>`. Keep the prompt; it is dimmed, not deleted.
2. **Every other mention of the ID**: its line in `urgent`, its pills in `item-N`, and its table rows (`roadmap`, `attention`, `opportunities`, `rules`): class `done` on the `tr` and the resolved pill in the ID cell. An `A` that an item resolves closes together with that item. When a wave is fully resolved, say so in its `roadmap` row. A `rules` row that was `broken` and the change makes true becomes `held`, linked to its `S`.
3. **Every diagram**: in the roadmap figure, give the item's box the class `faded` and a `✓` after its ID. In the overview, `boundaries` and each `area-N`, remove the item's pin (also the pins of the `A`s it resolves, its `rect.note` and the `path.dash` joining it). Then redraw what the change altered: a `.leak` edge that no longer exists is deleted; boxes that merged become one box; a new seam, adapter or `.deep` box is drawn by the diagram conventions, only where the code now supports it. When the change meets the "counts when" of an applied-solution row, add its `S` pin, its row in `solutions` and its `file:line`. Update the `title` and `desc` of each SVG that changed.
4. **Measured numbers** (hot spots, migrations, scale tier, stats) stay as they were; add "measured at <base commit>" to their captions the first time an item is closed.
5. **Summary**: update `.meta` (**Resolved**: n of N, **Updated**: date and the new short sha), make `top` (`next` in the `map` slice) describe the next unresolved item, and say in the lede when none is left.
6. **Verify**: run the checker (`scripts/verify.mjs` of the skill, or any Playwright check that loads the page in light, dark and 375 px) when available; otherwise say the page was not verified. Read the diagrams after editing: a removed pin must leave no orphan `path.dash` and no empty gap in a band.
