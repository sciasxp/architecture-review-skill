# Lens: quality attributes (Software Architecture in Practice)

Architecture exists to meet quality attributes; this lens ranks candidates by the attributes that matter for this app.

## Writing a scenario

One line each, with a measurable response:

> **Source** (who/what) · **stimulus** (event) · **environment** (when) → **response** · **measure**

Examples (the profile's *Scenarios* add the stack's own):

- *Modifiability*: a developer adds a fourth translation engine → touches one module and its tests · under one day, zero edits in views.
- *Testability*: a test exercises the review rules → runs without a simulator or emulator UI, network, or real keychain · under 1 s per test.
- *Availability*: the source website goes down → cached chapters still open · zero error screens for cached content.
- *Energy*: read-aloud runs for an hour → no background work beyond audio · no CPU wakeups from polling.

## Signals

For each scenario, trace the stimulus through the code. A candidate exists where the trace crosses more modules than the measure allows, or where the response depends on something the structure prevents (a rule that needs a simulator, a launch path that fetches eagerly).

## Candidate shape

"Scenario S fails today because of T (evidence). Deepening D makes the measure reachable." Report the scenario's measure before and after; a candidate that moves no scenario ranks below one that does.
