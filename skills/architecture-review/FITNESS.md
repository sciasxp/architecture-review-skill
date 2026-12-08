# Fitness functions

Every accepted decision ends as an executable check in the project's test suite, so the architecture cannot drift back silently. The checks are plain tests over the source tree: no new tools, they run wherever the suite runs.

## Files

The active profile's *Fitness* section names its two templates (in the profile's `templates/`) and where they go:

- a **source-tree reader**, copied unchanged: it finds the repo root by walking up to `.git`, lists source files under a directory, and parses imports, identifiers and the exported declaration count. A rule pointing at a missing directory throws, so a renamed folder fails loudly instead of passing with zero files.
- a **fitness test file** with the rule shapes below. Keep the shapes the decision needs, rewrite the paths, allowlists and ADR numbers, delete the rest.

If the suite already has a fitness folder, add the new rule to it instead of a second copy. The `generic` profile has no templates: write the reader and the rules in the project's test framework following the same contract.

## Rule shapes

| Shape | Holds | Example decision |
|---|---|---|
| **Import allowlist** | A module imports only listed modules or packages | Domain imports the standard library only; the core never imports the UI framework |
| **Symbol confinement** | An identifier appears only under one path | The persistence context only in the persistence module; the HTTP client only in network adapters |
| **Ratchet** | Known violations may only shrink | Existing platform conditionals or global scopes are listed; new ones fail; fixed ones must leave the baseline |
| **Interface budget** | A module's exported declaration count stays under a number | Core's exported surface stays ≤ N (a depth guard) |

Prefer the build tool where it already enforces the rule: a module that does not declare a dependency cannot import it, and most build systems reject cycles (the profile says which). Write the fitness test for what the module graph cannot express (a folder inside one module, a symbol, a count, a ratchet).

## Writing a rule

1. Name the ADR in the test's doc comment; the ADR names the test back.
2. Write it **before** the refactor. It must go red on the current code, or, in brownfield, be a ratchet whose baseline lists exactly the current violations.
3. The failure message lists every violation as the file path followed by the detail, so the fix is obvious from test output alone.
4. Each refactor step that removes a violation removes its baseline entry in the same step; the ratchet's second expectation enforces that.
5. When the baseline is empty, convert the ratchet into a plain rule.

## Where it runs

Wherever the sources are readable from the test process: the profile's *Fitness* section lists the runs that can and the ones that cannot (devices, sandboxed hosts), and what the suite does there (skips with a visible reason, or stays in a source set those runs never load). Confirm on first use that the rules show as run, not skipped.
