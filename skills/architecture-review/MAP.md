# Map: the architecture as it is

How step 4 of [SKILL.md](SKILL.md) records what exists: the structure, its annotations, its trajectory and its design patterns. Read-only. It feeds the map sections of the [page](REPORT.md#page-map).

Same vocabulary as the rest ([VOCABULARY.md](VOCABULARY.md)): **module**, **seam**, **adapter**, **bounded context**. The map shows what exists, so it never invents a seam; a protocol with one adapter is drawn as a module edge plus an annotation, not as a seam.

It is one walk with the lenses, not a second one: record nodes, edges and annotations while the lenses read the code.

## Inventory the structure

Build the model the figure draws, in the scratchpad (not the repo):

- **Nodes**: top-level source areas, build modules (from the profile's module manifest), app extensions, platform targets and variants that compile different code. Mark a node *deep* only when the depth lens supports it.
- **Edges** (depends on, source → dependency): the module manifest's dependencies (profile *Project rules*), plus the import and type-reference probes of the profile's dependencies hooks. An edge that points from policy to detail, or closes a cycle, is a *leak*.
- **Seams and their adapters**: for every interface or protocol, function-typed dependency or injected client, count the adapters in the tree, tests included.
- **Owners**: what the profile's `platform.md` names: who creates the persistence stack, which types carry isolation or threading contracts, where platform conditionals sit.

A delegated reader (step 4) also gets this file and returns nodes, edges and annotations, each with `file:line`.

## Annotate

Four kinds of annotation, each from a fixed source, so nothing is made up:

| Kind | ID | Comes from | Rule |
|---|---|---|---|
| **Attention point** | `A1…` | the *Signals* in the lens files, plus bugs and doc drift met while reading | One line: what and where. Severity `high` only for data loss, security, money or a correctness bug; everything else is `friction` |
| **Applied solution** | `S1…` | the [solutions catalogue](#applied-solutions) | Counts only when the "counts when" condition holds in the code; otherwise it is not a solution and gets no `S` pin (a single-adapter protocol is a hypothetical seam: an `A` pin only when it is ceremony for the tier) |
| **Style** | none | ARCHITECTURE-FIT.md styles table | A tag under each area's title, `<style> · <consistency>`, never an ID |
| **Refactor opportunity** | `R1…` (`map` slice only) | the *Candidate shape* line of the lens that raised it | ≤ 12 words, the shape only, no interface design; its **scale fit** must be "yes" for the tier, else drop it (nothing over-architected is suggested). Link it to the `A` pins it would resolve |

In every slice but `map` there is no `R`: the opportunity is carried through as a full candidate and gets a roadmap ID, `P1…` ([PLAN.md](PLAN.md)). In the `map` slice an opportunity is a **seed**: it has no deletion test or trade-off yet. Say so on the page; step 4 finishes the fields for the one the user picks.

Done when: every annotation has `file:line` evidence and a kind, and every `R` or `P` links to at least one `A` or names the scenario it moves.

## Measure the trajectory

Three readings that turn the snapshot into a situation. Same rule as the pins: every number comes from a command, kept in the scratchpad with its output.

- **Hot spots**: per area, file changes in the scope's window (the churn count of step 2: one changed file in one commit counts once; tests excluded; label it as file changes, not commits) and the **test ratio**, test LOC over main LOC (tests mapped to the area by module or package path). Mark the three areas with most file changes as *hot*. A pin belongs to an area only when its evidence file sits there.
- **Migrations**: one row per migration in progress. Take the pairs from the profile's *Migrations* table that the probe finds on both sides, plus any migration the project's own rules declare ("Room in the future, ORMLite today"). For each, count files on the old and the new side at the last commit and at four earlier snapshots spread over the window:

  ```bash
  for d in <dates>; do sha=$(git rev-list -1 --before="$d" HEAD)
    [ -n "$sha" ] || { printf '%s old=0 new=0\n' "$d"; continue; }   # before the first commit
    printf '%s old=%s new=%s\n' "$d" "$(git grep -lP '<old>' $sha -- "${PATHSPEC[@]}" "${TESTX[@]}" | sed 's/^[^:]*://' | grep -vE "$SKIP" | wc -l)" "$(git grep -lP '<new>' $sha -- "${PATHSPEC[@]}" "${TESTX[@]}" | sed 's/^[^:]*://' | grep -vE "$SKIP" | wc -l)"; done
  ```

  `-P` because `git grep -E` drops `\b` silently on macOS (0 hits, no error); without PCRE, write the probes without `\b`. Share of new = new / (old + new). Trend over the window: *advancing* (share up by 5 points or more), *stalled* (within 5), *reverting* (down by 5 or more). A file counted on both sides counts on both.
- **Written rules vs code**: one row per rule in the project's own architecture rules (ADRs, `CLAUDE.md` / `AGENTS.md`, architecture docs), with its `source:line`. Status: *held* (code agrees; usually an `S`), *partial* (agrees in some areas; name them), *broken* (code contradicts it; an `A`, doc drift or a real violation), *unchecked* (no probe could settle it; say why). Each *held* or *broken* row links its `S` or `A`.

Done when: every area has its two numbers, every migration has five snapshots and a trend, and every written rule has a status.

## Name the design patterns

Find the design patterns the project's own code applies, with the [pattern catalogue](#design-patterns) and the profile's *Patterns* probes and idioms. A pattern counts only when every role in its row is filled by project code: a name (`*Factory`, `*Strategy`) is a lead, never evidence, and a role filled only by a library (Room's builder, RecyclerView's adapter) does not count. Read the code behind every role and record its `file:line`.

Give each pattern a status: *applied* (roles filled and used as intended; links its `S` when one exists), *misapplied* (the pattern's promise is broken, e.g. a singleton with a second instance; links its `A`), *partial* (applied in some areas only; name the share), *duplicated* (two implementations of the same role, e.g. two base classes). Pick the patterns that carry the architecture (the ones the overview's areas rely on, or that hold a pin) for cards, at most eight; the rest go to the table under the cards.

Done when: every card's roles have `file:line` read in the code, and every pattern has a status.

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

Take them from every *Signals* list in [lenses/](lenses/), unchanged: shallow pass-throughs, wrong-direction imports and cycles, the profile's `platform.md` signals (isolation and threading, lifecycle), several persistence owners, scattered platform conditionals, duplicated knowledge, a module that should split or merge, a scenario the structure cannot meet, an unchecked trust boundary or a secret in the tree (the [security lens](lenses/security.md); never copy a secret's value). Side findings (bugs, doc drift: the doc location and the code location) join as `A` points, with `high` where the rule above says so.
