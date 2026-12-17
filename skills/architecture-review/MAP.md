# Map mode

Draw the architecture **as it is today**, annotated with what the references already know: where it hurts, which of their solutions are already applied, which style each area follows, and small notes on refactor opportunities. Read-only: no code, ADR or glossary change. The output is one docsite page; every actionable item on it carries a prompt the user can paste into a clean session, and a chosen opportunity can also be handed to `review` mode.

Same vocabulary as the review ([VOCABULARY.md](VOCABULARY.md)): **module**, **seam**, **adapter**, **bounded context**. The map shows what exists, so it never invents a seam; a protocol with one adapter is drawn as a module edge plus an annotation, not as a seam.

## Process

### 1. Ground

Review steps 1–3, unchanged: the project's own rules and ADRs, scope (the whole app by default; a named area if the user gave one), 2–3 quality-attribute scenarios (they set the severity of attention points), and the fit per [ARCHITECTURE-FIT.md](ARCHITECTURE-FIT.md): style and consistency per top-level area, scale tier with its numbers. Skip the hot-spot ranking unless the scope is too wide to draw; then use it to choose the areas that get a zoom.

Done when: every top-level area has a style and consistency label, and the tier is stated.

### 2. Inventory the structure

Build the model the figure draws, in the scratchpad (not the repo):

- **Nodes**: top-level source areas, build modules (from the profile's module manifest), app extensions, platform targets and variants that compile different code. Mark a node *deep* only when the depth lens supports it.
- **Edges** (depends on, source → dependency): the module manifest's dependencies (profile *Project rules*), plus the import and type-reference probes of the profile's dependencies hooks. An edge that points from policy to detail, or closes a cycle, is a *leak*.
- **Seams and their adapters**: for every interface or protocol, function-typed dependency or injected client, count the adapters in the tree, tests included.
- **Owners**: what the profile's `platform.md` names: who creates the persistence stack, which types carry isolation or threading contracts, where platform conditionals sit.

Walk the scoped area yourself, or delegate one sub-agent per area when the scope does not fit in one context. Hand it VOCABULARY.md, the fit result, the scenarios, the lens files that bear on that area, the active profile's `PROFILE.md` and `platform.md`, and this file's [annotation catalogue](#annotation-catalogue); it returns nodes, edges and annotations, each with `file:line`.

### 3. Annotate

Four kinds of annotation, each from a fixed source, so nothing is made up:

| Kind | ID | Comes from | Rule |
|---|---|---|---|
| **Attention point** | `A1…` | the *Signals* in the lens files, plus bugs and doc drift met while reading | One line: what and where. Severity `high` only for data loss, security, money or a correctness bug; everything else is `friction` |
| **Applied solution** | `S1…` | the [solutions catalogue](#applied-solutions) | Counts only when the "counts when" condition holds in the code; otherwise it is not a solution and gets no `S` pin (a single-adapter protocol is a hypothetical seam: an `A` pin only when it is ceremony for the tier) |
| **Style** | none | ARCHITECTURE-FIT.md styles table | A tag under each area's title, `<style> · <consistency>`, never an ID |
| **Refactor opportunity** | `R1…` | the *Candidate shape* line of the lens that raised it | ≤ 12 words, the shape only, no interface design; its **scale fit** must be "yes" for the tier, else drop it (nothing over-architected is suggested). Link it to the `A` pins it would resolve |

An opportunity is a **seed**, not a candidate: it has no deletion test or trade-off yet. Say so in the report; `review` mode finishes the fields for the one the user picks.

Done when: every annotation has `file:line` evidence and a kind, and every `R` links to at least one `A` or names the scenario it moves.

### 3b. Measure the trajectory

Three readings that turn the snapshot into a situation. Same rule as the pins: every number comes from a command, kept in the scratchpad with its output.

- **Hot spots**: per area, file changes in the scope's window (the churn count of review step 2: one changed file in one commit counts once; tests excluded; label it as file changes, not commits) and the **test ratio**, test LOC over main LOC (tests mapped to the area by module or package path). Mark the three areas with most file changes as *hot*. A pin belongs to an area only when its evidence file sits there.
- **Migrations**: one row per migration in progress. Take the pairs from the profile's *Migrations* table that the probe finds on both sides, plus any migration the project's own rules declare ("Room in the future, ORMLite today"). For each, count files on the old and the new side at the last commit and at four earlier snapshots spread over the window:

  ```bash
  for d in <dates>; do sha=$(git rev-list -1 --before="$d" HEAD)
    [ -n "$sha" ] || { printf '%s old=0 new=0\n' "$d"; continue; }   # before the first commit
    printf '%s old=%s new=%s\n' "$d" "$(git grep -lP '<old>' $sha -- "${PATHSPEC[@]}" "${TESTX[@]}" | sed 's/^[^:]*://' | grep -vE "$SKIP" | wc -l)" "$(git grep -lP '<new>' $sha -- "${PATHSPEC[@]}" "${TESTX[@]}" | sed 's/^[^:]*://' | grep -vE "$SKIP" | wc -l)"; done
  ```

  `-P` because `git grep -E` drops `\b` silently on macOS (0 hits, no error); without PCRE, write the probes without `\b`. Share of new = new / (old + new). Trend over the window: *advancing* (share up by 5 points or more), *stalled* (within 5), *reverting* (down by 5 or more). A file counted on both sides counts on both.
- **Written rules vs code**: one row per rule in the project's own architecture rules (ADRs, `CLAUDE.md` / `AGENTS.md`, architecture docs), with its `source:line`. Status: *held* (code agrees; usually an `S`), *partial* (agrees in some areas; name them), *broken* (code contradicts it; an `A`, doc drift or a real violation), *unchecked* (no probe could settle it; say why). Each *held* or *broken* row links its `S` or `A`.

Done when: every area has its two numbers, every migration has five snapshots and a trend, and every written rule has a status.

### 3c. Name the design patterns

Find the design patterns the project's own code applies, with the [pattern catalogue](#design-patterns) and the profile's *Patterns* probes and idioms. A pattern counts only when every role in its row is filled by project code: a name (`*Factory`, `*Strategy`) is a lead, never evidence, and a role filled only by a library (Room's builder, RecyclerView's adapter) does not count. Read the code behind every role and record its `file:line`.

Give each pattern a status: *applied* (roles filled and used as intended; links its `S` when one exists), *misapplied* (the pattern's promise is broken, e.g. a singleton with a second instance; links its `A`), *partial* (applied in some areas only; name the share), *duplicated* (two implementations of the same role, e.g. two base classes). Pick the patterns that carry the architecture (the ones the overview's areas rely on, or that hold a pin) for cards, at most eight; the rest go to the table under the cards.

Done when: every card's roles have `file:line` read in the code, and every pattern has a status.

### 4. Verify

Same rule as review step 5: read the code behind every `A` marked `high`, every `S`, and the top three `R`. A claim still unverified carries `<span class="pill gap">unverified</span>` in its table row, and its action prompt opens with the step that verifies it; an `S` cannot be unverified (an unverified solution is dropped).

### 5. Render and hand off

Render per [Page map](#page-map), verify with the checker (`scripts/verify.mjs`), open it, give the absolute path. The checker needs the `playwright` package and its Chromium: when they are missing, `npm i playwright && npx playwright install chromium` in a scratch folder and run the checker from there. Look at each figure's light and dark capture before handing it over: pin labels and box text overflow is the usual defect. Then ask: "Which opportunity would you like to take to review?" On a pick, continue the review at step 4 for that seed alone (no rescan of the area), then step 6 onward. The user can instead copy the item's prompt from the `actions` section into a clean session.

## Annotation catalogue

### Applied solutions

Each row is a solution from the references that the project may already use; the active profile's *Applied solutions* adds the stack's own rows (isolation, persistence ownership, platform shells, visibility). Detect with the probe, confirm by reading.

| Solution | Reference | Probe | Counts when |
|---|---|---|---|
| **Real seam** | VOCABULARY.md, two-adapter rule | interfaces / injected functions with their implementations and fakes | at least two adapters (prod + test, or two platforms) |
| **Anti-corruption adapter** | [lenses/domain.md](lenses/domain.md) | DTO / scraped / engine types and the mapper into the domain type | foreign types never reach the context's rules |
| **Dependency rule held by the build** | [lenses/dependencies.md](lenses/dependencies.md), the profile's `platform.md` | module manifest graph, framework imports of the core | the core module declares no UI or persistence dependency and imports none |
| **Fitness function / ratchet** | [FITNESS.md](FITNESS.md) | a fitness folder, the profile's `SourceTree` reader, Konsist/ArchUnit rules | the tests exist, are named in an ADR and run (not skipped) |
| **Dependencies injected, not reached** | [lenses/dependencies.md](lenses/dependencies.md) | environment, DI-graph and constructor injection against singleton reads in rules | rules receive what they use |
| **Settled decision** | step 1 ADRs | `docs/adr/` entries | the ADR is still true in the code; draw its ID on the area it governs |

### Design patterns

| Pattern | Roles | Counts when |
|---|---|---|
| **Command** | command base, two or more concrete commands, an invoker | the invoker runs commands through the base only (queues, undo, jobs) |
| **Template Method** | base with a fixed algorithm calling hooks, two or more subclasses | subclasses override hooks, not the algorithm |
| **Strategy** | interface, two or more implementations, a context that picks one | the choice happens at runtime or by configuration |
| **Observer** | a subject that emits, two or more independent observers | observers subscribe without the subject knowing their types (streams, listeners) |
| **State / Reducer** | one state type, events or intents, a transition function | state changes only through the transition function |
| **Singleton** | one instance of a resource per process | *misapplied* when a second instance of the same resource exists |
| **Repository** | collection-like interface over storage, its implementations | at least two implementations (prod + fake) or a real swap |
| **Adapter** | an interface the module owns, an implementation translating a foreign one | callers never see the foreign type |
| **Facade** | one entry point over a subsystem of three or more types | callers use the entry point instead of the subsystem |
| **Factory / Builder** | a project-defined creator that picks or assembles the concrete type | callers depend on the creator, not on the concrete types |
| **Decorator / Chain** | wrappers or handlers sharing one interface | at least one wrapper or handler runs in production (interceptors, middleware) |

The profile's *Patterns* section adds the stack's idioms (DI containers, coordinators, actors) and the probes that find candidates.

### Attention points

Take them from every *Signals* list in [lenses/](lenses/), unchanged: shallow pass-throughs, wrong-direction imports and cycles, the profile's `platform.md` signals (isolation and threading, lifecycle), several persistence owners, scattered platform conditionals, duplicated knowledge, a module that should split or merge, a scenario the structure cannot meet, an unchecked trust boundary or a secret in the tree (the [security lens](lenses/security.md); never copy a secret's value). Side findings (bugs, doc drift) join as `A` points, with `high` where the rule above says so.

## Page map

Build it exactly like the review report: [REPORT.md](REPORT.md) `Build` steps 1–5, its docsite template, language rule, tone and "Report additions" CSS, plus the [map additions](#map-additions). Written to `${TMPDIR:-/tmp}/architecture-map-<timestamp>.html`. Figure first: each section is an `h2`, at most two short paragraphs, then its figure or table.

| `id` | `h2` | Component |
|---|---|---|
| — | header | As REPORT.md, with `.toolbar` mark `<repo> / architecture map`, `.eyebrow` `Architecture map · <profile(s)> · <scope> · <scale tier>`, `.lede` one sentence describing the architecture as it is, and the [map legend](#legend) after `nav`. In `data-fontes`, write a space inside a path as `%20`. In `.meta` add `<b>Resolved:</b> 0 of N` (N = the actionable items) beside **Base**. Links: `today`, `map`, each `area-N`, `hotspots`, `migrations`, `rules`, `patterns`, `attention`, `solutions`, `opportunities`, `actions`, `next` |
| `today` | What is there today? | `.compare-row` per top-level area: area + path, style and consistency, fit verdict pill (`Keep` / `Evolve` / `Migrate`). Then `.stats.row` with the scale-tier numbers |
| `map` | What does it look like? | One overview `figure` (see below). Add one `figure` `area-N` per area with three or more pins in the tables (not only those drawn on the overview), titled by the area, drawn with the same conventions at type or module level |
| `hotspots` | Where does change meet risk? | One `figure` with an `svg.dia` bar chart, one row per area sorted by file changes: a `rect.bar` whose length is the file-change count, the count at its end, the test ratio in a `text.tag` to the right, and the area's `A` pin IDs after it. Rows of the three *hot* areas use `rect.bar.hot`. Caption: the area where most changes, a low test ratio and `A` pins coincide |
| `migrations` | Where is it heading? | One `figure` with an `svg.dia`, one row per migration: a 100%-wide `rect.track`, the new side's share as `rect.bar` inside it, the share at the window's start as a `path.dash` tick, the old → new names on the left, `share then → now` on the right, and the trend pill (`advancing` → `.pill.same`, `stalled` → `.pill.adapt`, `reverting` → `.pill.gap`) in the table below it: migration, old/new probes, counts per snapshot, trend |
| `rules` | Does the code follow the written rules? | `.scroll` > `table`: rule (short), `source:line`, status pill (`held` → `.same`, `partial` → `.adapt`, `broken` → `.gap`, `unchecked` → `.spec`), evidence in one line, linked `S`/`A` |
| `patterns` | Which design patterns does the code use? | One `figure.wide` holding a `.patterns` grid of cards. Each card is a `div.card`: `h3` with the pattern name and its status pill (`applied` → `.pill.same`, `partial` → `.pill.adapt`, `misapplied` → `.pill.gap`, `duplicated` → `.pill.adapt`), an `svg.dia` of about 560 × 240 units drawing the pattern's roles as boxes (role in `text.tag`, project type in `text.t`, `file:line` in `text.s`) joined by `path.ln`, and one line saying what the pattern buys here or how it fails, with its `S`/`A` link. Below the grid, a `.scroll` > `table` of the remaining patterns: pattern, where, status |
| `attention` | Where does it hurt? | `.scroll` > `table`: ID, `file:line`, one-line description, lens, severity pill (`high` → `.pill.gap`, `friction` → `.pill.spec`), "resolved by R*n*" or "standalone" |
| `solutions` | What is already solved? | `.scroll` > `table`: ID, solution, where (`file:line`), reference file, the "counts when" evidence in one line |
| `opportunities` | What could be refactored? | `.scroll` > `table`: ID, the note, lens, effort S/M/L, the `A` it resolves or the scenario it moves. Intro line: "Seeds, not candidates: no deletion test or trade-off yet." |
| `actions` | What can be handed off? | One `figure` of `.act` blocks, each with a copyable prompt for a clean session, then the `details.reference#close-out` block; see [Action prompts](#action-prompts) and [Closing an item](#closing-an-item). The one section that is copy material, not a figure |
| `next` | Where would a review start? | `.callout` naming the top one to three `R` (most `high` points resolved, cheapest first) with links to their rows, and the sentence that picking one continues in `review` mode or, for a prompt, in a clean session (link to its `act-` block) |

In the `attention` and `opportunities` tables the ID cell links to its `act-` block. Omit `attention`, `solutions` or `opportunities` and its `nav` link when its list is empty; say so in the lede (for example "no attention points found"). Omit `actions` and its link when there is nothing to hand off (no `R` and no standalone `A`).

### The overview figure

One `svg.dia` in a `figure.wide`, about 1240 units wide, as tall as needed, readable at a glance. Give the layout air: at least 40 units between boxes, 40 between a band edge and its boxes, 40 between bands, and box height about 100. The same spacing and `figure.wide` apply to every `area-N` figure.

- **Bands**: one `rect.band` per architectural style, grouping the areas that follow it, its style name and consistency in a `text.m` at the band's top-left. Each box carries its own style tag, `<style> · <consistency>`, in a `text.tag` on its last line; at 11 px mono a tag needs about 8 units per character plus 24, so size the box to its tag. A mixed or drifting app shows two bands; that is the point of the figure.
- **Boxes**: nodes from the inventory, at most about 15. More than that: merge the leaves into their parent and zoom in an `area-N` figure.
- **Edges**: depends-on arrows; leaks in `.leak`. Draw the main ones only and say so in the section text.
- **External dependencies** (packages, system frameworks) sit outside the bands as `rect.box.ext`.
- **Pins**: on the box (or edge midpoint) they belong to. At most about 12 on the overview, ranked by severity then leverage; the tables hold all of them. Pin text is its ID.
- **Notes**: an `R` is drawn as a `rect.note` next to the area, at most two `text.s` lines and 12 words, joined to its box by a short `path.dash`. Draw the top three only; the others live in the table.
- **Hot boxes**: the three *hot* areas get `rect.box.hot` on the overview, so change pressure reads before any table.
- Each SVG carries `<title>` and `<desc>`; the `desc` states the architecture in words (areas, styles, the dependency direction, the pins that matter) so the figure reads without seeing it.

## Action prompts

One block per **actionable item**: every `R`, and every `A` that no `R` resolves ("standalone"). An `A` that an `R` resolves is not repeated: it goes into that `R`'s prompt as evidence. `S` pins are not actionable. Order: `high` `A`, then `R` in the order of `next`, then `friction` `A`.

The prompt is pasted into a session that has none of this conversation, this page or the skill. So it must stand alone:

- **Self-contained.** No "see the map", no pin IDs as references (`A3` means nothing there; the one exception is the Map field, where the ID is the key into the file), no "as discussed". Say the thing in core terms and give `file:line` for the evidence.
- **Anchored.** It names the repo, the profile, the base commit and branch from the page's `.meta`, and tells the session to re-read the evidence first: the code may have moved since the base commit, and if the evidence no longer holds, to stop and say so.
- **Bounded.** It names what is out of scope, so the session does not widen the change.
- **Verifiable.** The done-when line names the real commands from the project's rules (build, the test target or filter, the grep or fitness test that proves the problem is gone), never "tests pass". It asks the session to report what ran and what was skipped.
- **Plain text.** No markdown fence inside the block, no hex, no HTML; it lands in `pre` as it is, in the page's language (field labels translated, identifiers untouched).

Fields, in this order, one short paragraph or list each (the first six stand alone; the seventh only closes the item in the map):

1. **Context**: repo, profile, scale tier, base commit and branch; read `CLAUDE.md` / `AGENTS.md` and the ADRs first, they win over the prompt.
2. **Problem**: what hurts, in core terms, with the evidence `file:line`s (for an `R`, the `A` evidence it resolves).
3. **Goal**: the observable end state, one sentence.
4. **Steps**: two to five, ordered, each small enough to keep the build green.
5. **Out of scope**: what not to touch.
6. **Done when**: the commands and the result each must give.
7. **Map**: the absolute path of the map file and the item's ID: "When Done when has passed, open `<path>`, read its `#close-out` section and apply it to item `<ID>`. If the file is gone, say so and skip this step; do not recreate it."

Two shapes:

- **`A` (a bug, drift or friction with a known fix):** the steps are reproduce or pin the problem with a failing test or probe, fix it, rerun. A doc-drift `A` fixes the side that is wrong and says which. Unverified: step 1 verifies the claim, and "if it is false, stop and report".
- **`R` (a seed):** it has no deletion test or trade-off yet, so the prompt does not ask for the change straight away. Steps: (1) re-read the evidence and run the deletion test on the candidate shape; (2) write the plan, with what gets better, what gets worse and the fitness rule that would hold it, and **stop for approval**; (3) after approval, expand → migrate → contract, green build and tests after each step, one commit per step following the project's commit rules. If the `architecture-review` skill is installed it may be used from step 1; the prompt does not depend on it.

Markup, one per item inside a single `figure`; `id` is `act-` plus the item's ID; the button ships `hidden` and the template script shows it (without JavaScript the prompt stays selectable):

```html
<figure>
 <div class="act" id="act-R1">
  <h3>R1 · Collapse the review pipeline into one module <span class="pill same">seed</span> <span class="label">effort M</span></h3>
  <p>One line: why this item, the `A` it resolves and the scenario it moves.</p>
  <div class="command">
   <div class="command-top"><span class="label">Prompt for a clean session</span><button class="copy" hidden data-done="Copied">Copy</button></div>
   <pre>Context: …
Problem: …
Goal: …
Steps: …
Out of scope: …
Done when: …
Map: /tmp/architecture-map-….html, item R1: …</pre>
  </div>
 </div>
 <details class="reference" id="close-out"><summary>How to close an item in this page</summary><div class="body">…the list from Closing an item…</div></details>
</figure>
```

Pills: `R` → `.pill.same` "seed"; `A` high → `.pill.gap`; `A` friction → `.pill.spec`. Translate the button, its `data-done` and the label to the page's language.

## Closing an item

An item is **resolved** when its *Done when* commands ran and passed, shown by their output. Partial work is not resolved: say what is left. Whoever resolves it updates the map file, whether that is a clean session following an action prompt or this skill finishing a `review` that started from a seed (the map's path is then the one given in step 5). Closing never recomputes anything: it edits the page in place and keeps every ID, so no pin is renumbered.

Write this list into the page as the `#close-out` block (in the page's language, class names untouched), because the session that closes the item has not read this file:

1. **The item block** (`#act-<ID>`): add class `done` to the `.act`, replace its pill with `<span class="pill same">resolved</span>`, and add one line `Resolved <date> at <short sha>: <what changed in one sentence>`. Keep the prompt; it is dimmed, not deleted.
2. **Every table row of the ID** (`attention`, `opportunities`, `rules`): class `done` on the `tr` and the resolved pill in the ID cell. An `A` that an `R` resolves closes together with that `R`. A `rules` row that was `broken` and the change makes true becomes `held`, linked to its `S`.
3. **Every diagram** (the overview and each `area-N`): remove the item's pin (for an `R`, also the pins of the `A`s it resolves, its `rect.note` and the `path.dash` joining it). Then redraw what the change altered: a `.leak` edge that no longer exists is deleted; boxes that merged become one box; a new seam, adapter or `.deep` box is drawn by the diagram conventions, only where the code now supports it. When the change meets the "counts when" of an applied-solution row, add its `S` pin, its row in `solutions` and its `file:line`. Update the `title` and `desc` of each SVG that changed.
4. **Measured numbers** (hot spots, migrations, scale tier, stats) stay as they were; add "measured at <base commit>" to their captions the first time an item is closed.
5. **Summary**: update `.meta` (**Resolved**: n of N, **Updated**: date and the new short sha), drop resolved items from the `next` callout and name the next unresolved one, and say in the lede when none is left.
6. **Verify**: run the checker (`scripts/verify.mjs` of the skill, or any Playwright check that loads the page in light, dark and 375 px) when available; otherwise say the page was not verified. Read the diagrams after editing: a removed pin must leave no orphan `path.dash` and no empty gap in a band.

## Diagram conventions

Reuse the shapes of REPORT.md (`rect.box`, `.deep`, `path.dash` seam, `path.ln` call/import, `.leak`) and add:

| Meaning | SVG | Colour |
|---|---|---|
| attention point `A` | triangle pin on the box corner | `--inv` (friction), `--danger` (`.hi`, high) |
| applied solution `S` | circle pin | `--w2` |
| refactor opportunity `R` | `rect.note` with a diamond pin | `--w3` |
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

### Legend

One `.legend` in the header, each key a small inline `svg.dia` drawing the real shape:

```html
<span><svg class="dia" viewBox="-18 -18 36 36" aria-hidden="true"><g class="pin pin-a"><path d="M0,-17 L17,13 L-17,13Z"/></g></svg>Attention point (A)</span>
```

Repeat for the circle, the diamond, a `rect.band` and a `rect.box.ext` (those two with `viewBox="0 0 28 28"`).

## Map additions

Append after REPORT.md's additions; tokens only:

```css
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

`figure.wide` breaks out of the 960 px reading column on wide screens and falls back to the column width on narrow ones; the SVG scrolls inside `.scroll` below 1040 px.
