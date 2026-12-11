# Lens: granularity (Software Architecture: The Hard Parts)

Decides whether a module should be split or merged, by weighing forces rather than following a rule. Applies at every scale: a type, a feature folder, a build module.

## Disintegrators (argue for splitting)

- **Scope and function**: the module does two unrelated jobs with different vocabularies.
- **Volatility**: one part changes weekly, the rest yearly (from churn).
- **Fault and isolation needs**: one part must run in an extension or second app, on a background thread or actor, or without UI frameworks.
- **Build time**: a hot spot's edits recompile a large target.
- **Different consumers**: phone, desktop, widget or watch each need a different subset.

## Integrators (argue for merging)

- **Shared transaction**: the parts must update together or not at all (one database transaction).
- **Shared data**: both parts read and write the same models; splitting forces chatty calls or duplicated caches.
- **Chatty workflow**: a single user action crosses the split many times.
- **Shared invariant**: a rule spans both parts.

## Data ownership

Every persistent entity gets exactly one owning module that writes it; others read through its interface. Signals of trouble: several modules saving the same entity, background and main contexts both mutating the same records, caches of the same data in two places.

## Probes

The profile's *Lens hooks* for granularity: which files write each persisted type; read hits to confirm the owner.

## Candidate shape

State the forces found on each side and the verdict: "Split X: volatility + extension consumer outweigh the shared-data integrator, handled by giving Y ownership of model M." A split with no named disintegrator, or a merge with no named integrator, is not a candidate, unless the walk states the force that overrides it (then name that force in the candidate).
