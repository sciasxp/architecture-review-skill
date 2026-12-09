# HTML report

The report is a **docsite**, built on this skill's own [assets/template.html](assets/template.html), the component catalogue in [references/components.md](references/components.md) and the checker [scripts/verify.mjs](scripts/verify.mjs). Nothing outside this skill is needed; do not fall back to another layout.

One offline HTML file (CSS, SVG and JS inline; no CDN, no web fonts, no Mermaid), written outside the repo to `${TMPDIR:-/tmp}/architecture-review-<timestamp>.html`, opened (`open <path>` on macOS, `xdg-open <path>` on Linux), its absolute path given to the user. Prose in the user's language (set `<html lang>` and translate the toolbar buttons, their `aria-label`s, the `noscript` note and the footer to match); the VOCABULARY.md terms stay in English.

Two altitudes (the **penthouse** and the **engine room**): the top of the page lets someone who never opens the IDE make the call; the candidate sections below carry the code-level evidence. The docsite rule holds: **figure first**, the prose only sets up and captions the figure.

## Build

1. Copy `assets/template.html` from this skill. Keep its `<style>` and `<script>` as they are; append the [report additions](#report-additions) at the end of the `<style>`.
2. Fill the sections in the [page map](#page-map), each as `section.read` (an `h2` and at most two short paragraphs) followed by its `figure` or structured component.
3. Draw every diagram as inline `svg.dia` with the [diagram conventions](#diagram-conventions). No hex outside `:root`.
4. Review all prose, captions, SVG text and `aria-label`, in the report's language: if the `humanizer` skill is installed, run it over them; either way, reread the page for generated-text tells (one-line closers, forced triads, "not X, but Y" contrasts, excess dashes, inflated adjectives) and fix each. Text changed here goes back through the review.
5. Verify with `node <this skill dir>/scripts/verify.mjs <report.html> <scratch dir>/report-shots`, run from a folder where the `playwright` package resolves (when it does not: `npm i playwright && npx playwright install chromium` in a scratch folder, and run from there; a global `npm i -g` is not found). Done when it exits 0 and the light, dark and 375 px captures are legible. If Playwright is not available, say so in the reply; do not claim the report was verified.

## Page map

| `id` | `h2` (question the reader brings) | Component |
|---|---|---|
| — | header | `.toolbar` mark `<repo> / architecture review`; `.eyebrow` `Architecture review · <profile(s)> · <scope> · <scale tier>`; `h1` the repo name; `.lede` the fit verdict in one sentence; `.meta` with `data-fontes` = the scoped paths, **Base** = `git rev-parse --short HEAD`, branch, date; `nav` to every `id` below |
| `today` | What is there today? | `.compare-row` per top-level source area: area + path, style in use and its consistency, verdict pill. Then `.stats.row` with the scale-tier numbers |
| `matters` | What matters for this app? | `.gate-grid` (`.g3` when there are 3), one column per quality-attribute scenario |
| `top` | What to tackle first? | `.gate-grid.g3`: **Effort** S/M/L, **Risk** (what could break, how it is contained), **Option value** (what becomes cheap, how reversible). `.callout` naming the candidate with a link to its section |
| `urgent` | What cannot wait? | Only when a side finding involves money, data loss or security: `.callout.risk`, one line each, linked to its entry in `findings`. Omit the section and its `nav` link otherwise |
| `cand-N` | one per candidate, titled by the deepening ("Collapse the review pipeline into one module") | see [Candidate section](#candidate-section) |
| `not-worth-it` | What was considered and left out? | `.scroll` > `table`: candidate, lens that raised it, why the scale tier does not justify it ("one adapter only; app is single-platform"). It keeps future reviews from re-suggesting them |
| `findings` | What else turned up while reading? | see [Side findings](#side-findings) |

Put one `.legend` with the [diagram conventions](#diagram-conventions) keys in the header, after `nav`, so the candidate figures do not repeat it.

## Candidate section

One `section.read` + one `figure` per candidate, in ranking order. One sentence per field.

```html
<section class="read" id="cand-1">
 <h2>Collapse the review pipeline into one module</h2>
 <div class="pills"><span class="pill same">Strong</span><span class="pill adapt">Evolve</span><span class="label">depth · change</span><span class="label">scale fit: yes</span></div>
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

## Side findings

`figure` with two `h3` blocks, each a `.scroll` > `table`:

- **Bugs and risks**: `file:line`, one-line description, "fixed by #N" (link to `cand-N`) or "standalone".
- **Doc drift**: the doc's claim, its location (`CLAUDE.md:42`), what the code does, its location (`Foo.swift:17`).

Only findings verified by reading the code; one not yet verified carries `<span class="pill gap">unverified</span>`. Omit the section and its `nav` link when both lists are empty.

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

Pick the pattern that shows the point; vary them across candidates:

- **Call flow**: boxes and arrows, the leaking edges in `.leak`, the deep module in `.deep`.
- **Sequence**: vertical lifelines (`path.dash`) with horizontal `path.ln` messages; "before: 5 hops; after: 1".
- **Mass diagram**: per module, an interface rectangle above an implementation rectangle. Shallow: similar heights. Deep: short interface, tall implementation.
- **Cross-section**: horizontal bands for the modules a call passes through; before many thin pass-through bands, after one thick band (good for over-architected Clean/VIPER stacks collapsing).
- **Call-graph collapse**: nested boxes before, one `.deep` box with a `g.faded` interior after.
- **Dependency arrows**: targets/folders as boxes, arrows for imports, wrong-direction arrows in `.leak` (dependency lens).

Each SVG carries `<title>` and `<desc>` (the `desc` states the before → after in words, so the figure reads without seeing it). Define `#arrow-leak` next to the template's `#arrow` in the first SVG that needs it.

## Report additions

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
```

```html
<marker id="arrow-leak" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path class="ah-leak" d="M0,0 L10,5 L0,10Z"/></marker>
```

## Tone

Plain, short, core terms without ceremony. Name gains as locality, leverage or a scenario measure. A sentence that could be a bullet becomes a bullet. A diagram that needs a paragraph gets redrawn.
