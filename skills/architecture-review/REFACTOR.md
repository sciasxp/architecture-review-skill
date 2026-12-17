# Refactor execution

Executes the approved migration plan as a sequence of **tracer-bullet** steps: each one small, each one keeping affected builds and focused tests green, each one ending in a checkpoint. Run the full build and suite at lock-in after contract. Behaviour is preserved throughout; a refactor that changes what the app does is out of scope and goes back to the user.

## Before the first step

1. **Conventions**: branch naming, commit policy and test commands from `CLAUDE.md` / `AGENTS.md`. With no branch convention, use `refactor/<slug>`. Commit per step only if the conventions or the user say so; ask at plan approval when unclear.
2. **Commands**: the build and test commands for every affected destination: each platform, extension, variant or other target that compiles the touched code. With none documented, derive them as the profile's *Project rules* say and record them in the plan.
3. **Green baseline**: run the full build and suite and record the result. If anything is already red, stop and report it: a red baseline hides regressions.

## The loop

### Step 1: fitness function first

Add the rule from the plan using [FITNESS.md](FITNESS.md). Run it. It must be **red** on the current code, or a ratchet whose baseline is exactly today's violations. Confirm by test output.

### Step 2: expand

Build the new deep module beside the old code (parallel change): its interface, its implementation, its adapters (prod + test). Write tests at the new interface, test-first where the `tdd` skill is installed. Nothing calls it yet. Build + focused tests green.

### Step 3: migrate

Move callers to the new interface in small batches (one feature, one screen, one call site family per step). After each batch: build the affected destinations, run focused tests for the moved callers, and shrink the ratchet baseline. Project rules or the user can require a full suite sooner; otherwise reserve it for lock-in after contract. Green before the next batch.

### Step 4: contract

Delete the old path: the pass-throughs, the duplicated knowledge, and the tests that reached past the old interface (replace them with tests at the new interface; do not layer new tests on top of old ones). Apply the code-lens notes from the candidate card. Fix the report's doc-drift entries that touch the refactored area. The fitness rule goes green; an emptied ratchet becomes a plain rule. Run the full build and suite across every affected destination; this is the lock-in run.

### Checkpoint after every step

Three lines to the user: what changed, what was verified (the commands and their results), what is next. A step that cannot be described this way is not finished.

## Stack guards

Apply the active profile's *Refactor guards* at every step: they name what breaks silently on that stack when code moves (project files and generators, persistence schemas, names stored outside the code, threading, visibility, previews and variants). With the `generic` profile, check at least: the build manifest lists moved files, persisted schemas and serialized names stay stable, and the new module exposes only its interface.

## Stop conditions

Stop, leave the tree in the last green state, and report when:

- a step stays red after two focused attempts (revert only your own changes from that step);
- a test reveals a behaviour change;
- the work grows beyond the approved plan (re-plan with the user);
- the green baseline turns out to be flaky (report the flaky test by name; do not retry until green).

Never call the refactor complete while a ratchet baseline still holds entries that were planned for removal, a destination was not built, or tests were skipped. Report those plainly.
