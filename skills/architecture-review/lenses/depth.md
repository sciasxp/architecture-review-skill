# Lens: depth

The core lens. Every other lens's candidate is ultimately phrased as a deepening: a shallow module made deep, a leaking seam closed, a pass-through deleted.

## Signals

- **Bouncing**: understanding one concept means opening many small files (a VIPER screen, a use case → repository → data source chain where each forwards one call).
- **Shallow modules**: interface nearly as large as the implementation. An interface (`protocol`, `interface`) with one implementation and the same method list; a view model whose methods each forward to a service.
- **Extracted-for-testability helpers** whose bugs actually live in how callers sequence them (no **locality**).
- **Leaking seams**: callers must know an implementation detail to use a module correctly: call `prepare()` before `run()`, pass a persistence context in, catch a specific HTTP-client error, switch to the main thread first.
- **Untestable through the interface**: tests reach past the interface (test-only access to internals, test-only initialisers, mocking three collaborators to test one decision).

## Probes

The profile's *Lens hooks* for depth: interfaces with exactly one implementation (hypothetical seams).

Treat probe output as leads; confirm by reading. A one-implementation interface used by a test fake is a real seam (two adapters).

## Apply the deletion test

For each suspect: delete it in your head. If its callers would each have to absorb the same complexity, it earns its keep. If the complexity just moves up one call, it is a pass-through: merge it into its caller or its callee, whichever owns the concept.

## Candidate shape

"Collapse X into one deep module behind interface Y; tests cross Y only." Name the files that disappear and the tests that get replaced (not layered on top).
