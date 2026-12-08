# Architecture fit

Two questions, answered with evidence before any candidate is proposed: **what style is already here**, and **how much architecture does this project need**. Real apps are often mixed (an older controller-centric core with newer MVVM features); record styles per area, not one label for the whole repo. The stack-specific half of each section is in the active profile's `PROFILE.md`.

## 1. Detect the styles in use

Run the profile's *Styles* probe from the repo root (with its source-set block in front), read a representative file per hit, and confirm by reading: a type named like a pattern is not that pattern in practice until its code says so. Map each style onto the profile's table; the `generic` profile maps directly onto the families below.

| Family | Recognised by, on any stack | Typical friction when outgrown |
|---|---|---|
| **MVC / controller-centric** | screen controllers own logic, I/O and persistence | massive controllers; logic untestable without UI |
| **Framework-native** | the UI framework's own state and data bindings, no per-screen intermediary | business rules inside UI code, duplicated across screens |
| **MVP / MVVM** | one presenter or view model per screen | pass-through intermediaries (shallow); god objects holding domain rules |
| **Unidirectional (MVI, Redux, TCA)** | one state per screen, actions/intents, reducers | action and state sprawl; effects reaching into persistence directly |
| **Layered (Clean, hexagonal, VIPER)** | `domain`/`data`/`presentation` folders or modules, use cases, repository interfaces, a DI container | single-adapter interfaces everywhere; use cases forwarding one call |
| **Modular** | build modules or packages by feature and core | "shared/common" dumping grounds; everything exported |

Name the style per top-level area and its **consistency**: *consistent*, *mixed* (two styles, both deliberate), or *drifting* (a style started and abandoned partway).

## 2. Measure the scale

| Factor | How to read it |
|---|---|
| Size | LOC and type count of the profile's source set (its *Styles* probe prints LOC) |
| Change surface | Number of features/screens; hot-spot concentration from scope |
| People | Distinct authors in the last 6 months: `git shortlog -sn --since="6 months ago" HEAD \| wc -l` (`HEAD` is required outside a terminal, or shortlog reads stdin and reports 0) |
| Platforms and consumers | One platform, or several; extensions, widgets, form factors, variants, a second app sharing code |
| Integrations | External APIs, scraped sources, ML engines, sync backends: each is volatile |
| Domain complexity | Rules and invariants that span objects vs mostly CRUD over a store |
| Lifespan | Prototype, product, long-lived platform |

**Domain complexity and the number of volatile integrations outweigh raw size.** A 6k-LOC app with three swappable AI engines needs a real seam at the engines; a 40k-LOC CRUD app may not need a domain module at all.

## 3. Size the target

| Tier | Typical signals | Shape that fits (the profile's *Sizing* names it in the stack's terms) |
|---|---|---|
| **Small** | Solo or pair; up to ~10k LOC; one platform; few integrations; mostly CRUD | The framework's native pattern; a handful of services; seams only at volatile I/O, justified by a test adapter |
| **Medium** | ~10k–50k LOC, or several platforms/consumers, or real domain rules, or a small team | Feature folders; a domain module free of UI and persistence frameworks where the rules live; platform shells; a few build modules when build time or reuse demands them |
| **Large** | 50k+ LOC, several teams, many integrations, long lifespan | Modular by bounded context; dependency rule enforced by the build graph; every seam guarded by a fitness function in CI |

The thresholds are rough. Move one tier up for each of: several volatile integrations, a rich domain, several platforms or consumers sharing logic (plus the profile's modifiers). Move one tier down for a prototype or a short lifespan.

## 4. The verdict

Compare the detected style with the tier:

- Style matches tier → **Keep**. Candidates deepen modules within the style.
- Style matches most of the app; one area is under- or over-architected → **Evolve** that area in the existing idiom (e.g. add a domain module under an MVVM app; collapse a VIPER screen to one deep module).
- Style mismatches the tier across the hot spots → **Migrate**, toward the tier's architecture, in the direction of the mismatch. **Over-architected is as real as under-architected**: Clean layers or VIPER in a small app is a Migrate *down* (fewer layers, merged pass-throughs), not a reason to keep the ceremony.

State the verdict with its evidence (counts, `file:line`, hot-spot names) at the top of the report. In a repo with two profiles, give one verdict per profile's areas.
