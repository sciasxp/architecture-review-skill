# Lens: dependencies (Clean Architecture)

Finds dependencies pointing the wrong way: policy depending on detail.

## Signals

- **Framework imports in the core**: files holding domain rules import the UI framework, the persistence framework or a networking SDK.
- **Concrete construction inside policy**: a rule creates its own HTTP client, database, preferences store, keychain wrapper or engine client instead of receiving it. ("Accept dependencies, don't create them.")
- **Global reach**: singletons or service locators read from deep inside rules, hiding the dependency from the interface.
- **Cycles**: feature A reaches into feature B and B back into A; in a module graph this surfaces as a "Shared"/"Common" module that everything depends on and that keeps growing.
- **Direction by accident**: a domain type gaining a UI-framework conformance or a persistence annotation because it was convenient.

The profile's *Lens hooks* name these per stack.

## Probes

The profile's *Lens hooks* for dependencies: imports per folder or module, and singleton reads.

## Scale caveat

The dependency rule pays when the core has a second consumer or must be tested without the framework. In a small framework-native app, views reaching the persistence framework is the architecture, not a violation. Apply this lens to the module where the rules live, and only demand inversion where the two-adapter rule is met.

## Candidate shape

"Invert dependency D: module M declares the interface it needs; the framework adapter lives in the shell." Name the fitness function: an import allowlist for M (see FITNESS.md).
