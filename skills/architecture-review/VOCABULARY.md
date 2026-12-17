# Vocabulary

One language for every candidate, plan, report and ADR. The deep-module terms are the core; the other books contribute terms that name things the core does not. When a book's word collides with a core word, the core word wins.

## Core (deep modules)

- **Module**: anything with an interface and an implementation, at any scale: a function, a type, a feature folder, a build module (SPM target, Gradle module, package).
- **Interface**: everything a caller must know to use the module: signatures, invariants, ordering, error modes, isolation or threading (`@MainActor`, actor, `Sendable`; the dispatcher a suspend function needs), performance. Wider than the `protocol` / `interface` keyword.
- **Implementation**: the code inside.
- **Depth**: behaviour a caller or test can exercise per unit of interface learned. **Deep** = much behaviour, small interface. **Shallow** = interface nearly as complex as the implementation.
- **Seam**: the place where behaviour can change without editing that place; where a module's interface lives.
- **Adapter**: a concrete thing filling a seam (the database store, the in-memory fake, the HTTP client, the stub).
- **Leverage**: what callers gain from depth. **Locality**: what maintainers gain: change, bugs and verification concentrate in one place.
- **Deletion test**: imagine deleting the module. Complexity vanishes → it was a pass-through. Complexity reappears across callers → it earns its keep.
- **Two-adapter rule**: one adapter = a hypothetical seam; two adapters (usually prod + test, or two platforms) = a real one.

## Adopted from the books

| Term | Source | Meaning here |
|---|---|---|
| **Bounded context** | DDD | A region where one model and its language hold. Often maps to a feature folder or build module. Say "bounded context", never just "boundary". |
| **Ubiquitous language** | DDD | The domain words shared by users, glossary and type names. |
| **Aggregate** | DDD | A cluster changed as one unit with one entry point. Only where invariants span several objects. |
| **Anti-corruption adapter** | DDD | An adapter at a bounded context's seam that translates a foreign model (an API, a scraped site, a legacy store) into the context's own. |
| **Dependency rule** | Clean Architecture | Source dependencies point toward the policy (domain), never toward the detail (UI, persistence, network). |
| **Orthogonality** | Pragmatic Programmer | Changing one concern does not force edits in another. |
| **Knowledge duplication** | Pragmatic Programmer | The same *decision* encoded in two places (DRY is about knowledge, not identical lines). |
| **Reversibility** | Pragmatic Programmer | How cheaply a decision can be undone; prefer seams around the decisions most likely to change. |
| **Quality-attribute scenario** | Software Architecture in Practice | Source, stimulus, environment, response, measure: "a developer adds a third translation engine (stimulus) and touches one module, under a day (measure)". |
| **Disintegrator / integrator** | Software Architecture: The Hard Parts | Forces that argue for splitting a module (volatility, scope, fault isolation) vs merging it (shared transaction, shared data, chatty calls). |
| **Trade-off** | The Hard Parts | Every candidate lists what improves and what degrades. There are no best practices, only least-worst options in context. |
| **Fitness function** | Building Evolutionary Architectures | An executable check that an architectural characteristic still holds (here: a test in the project's own suite). |
| **Ratchet** | Building Evolutionary Architectures | A fitness function with a baseline of known violations that may only shrink. |
| **Trust boundary** | OWASP | Where data crosses from a source the app does not control (user, network, another app, a file) into code that trusts it. The seam where validation belongs. |
| **Attack surface** | OWASP | The sum of a module's trust boundaries: every entry point untrusted input can reach. Shrinking it is a depth gain. |
| **Sensitive data** | OWASP MASVS | Credentials, tokens, keys and personal data. Each kind has one owning module that decides where and how it is stored. |
| **Penthouse / engine room** | The Software Architect Elevator | The report's two altitudes: the decision summary (cost, risk, options) and the code-level evidence. |

## Rulings where the books conflict

| Conflict | Ruling |
|---|---|
| Small functions (Clean Code) vs deep modules | Clean Code governs readability *inside* an implementation. The interface follows depth. Never split a deep module to make it "small". |
| Concentric layers (Clean Architecture) vs project scale | A layer is a seam and pays the two-adapter rule. A layer with one adapter and no dependency-direction need is ceremony: in a small app, merge it. |
| DRY (Pragmatic) vs separate models per bounded context (DDD) | DRY targets knowledge duplication. Two contexts with similar-looking types that change for different reasons are not duplication: keep them apart. |
| Repository per entity / use case per action vs depth | Each must pass the deletion test. A repository that forwards to the persistence context (`ModelContext`, a Room DAO) one call at a time is shallow; a use case wrapping a single call is a pass-through. |
| Consistency with the existing style vs a "better" style | Consistency has value (one way to do a thing). Deepen within the existing style unless the fit verdict is *Migrate*. |

## Words to use and words to translate

Use the core words exactly. When the project's own architecture names something differently, translate on first mention and continue with the core word:

- "component", "service", "unit" → **module**
- "API", "signature" → **interface**
- "boundary" → **seam** (code-level) or **bounded context** (domain-level); pick the one meant. **Trust boundary** is the one exception, kept whole
- "layer" → keep only when naming a style's own part in the fit section ("Clean's data layer"); elsewhere say **module** or **seam**
- "easier to maintain", "cleaner" → name the actual gain: **locality**, **leverage**, a scenario's measure
