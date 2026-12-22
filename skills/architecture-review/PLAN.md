# Roadmap: the order of the work

How step 5 of [SKILL.md](SKILL.md) turns what step 4 found into an ordered **roadmap in waves**: which change unblocks which, what goes first because it is a risk, and what each wave leaves green. Read-only.

Nothing goes on the roadmap whose scale fit is "no". A roadmap is not a target architecture to reach; it is the shortest sequence of changes that moves the scenarios and closes the risks.

## Items

Every item has an ID, `P1…` in roadmap order, wave 0 first, and is one of two kinds:

- **Candidate**: a structural change with every step-4 field. A security finding with a structural cause (policy spread, a boundary with no validating adapter, sensitive data with no owner) is a candidate.
- **Fix**: a point fix with its own `file:line`, severity (`high` or `friction`), effort and done-when, and no trade-off. Every actionable `A` that no candidate resolves becomes one: a bug, a doc drift, a committed key, a cleartext flag, an exported component.

Candidates carry four more fields, which the order needs:

| Field | Meaning |
|---|---|
| **Effort** | S (one module, a day or less), M (a few modules, under a week), L (more) |
| **Risk** | what could break, and how the steps contain it |
| **Depends on** | the items whose seam or module it uses, or whose files it rewrites |
| **Fitness rule** | the rule shape from [FITNESS.md](FITNESS.md) that will hold it, in one line |

Done when: every candidate has all fields, and every `high` finding is a fix or part of a candidate.

## Sequence

Order the items into **waves**. Each wave is a set of items that can land in any order once the earlier waves are done, and each leaves the app shippable: build green, suite green, fitness rules green or ratchets no larger than before.

1. **Wave 0, the risks**: every fix marked `high`. Rotation comes before removal for any exposed secret. Wave 0 never waits for a refactor.
2. **Build the dependency graph** from *Depends on*. Two items that rewrite the same files are serialised even with no dependency. A cycle means the items are one item: merge them.
3. **Enablers first**: an item that creates a seam others use goes in the earliest wave its own dependencies allow.
4. **Rank inside a wave** by value over effort: value is the scenarios it moves plus the `high` findings it resolves; effort S < M < L. Ties go to the hotter area.
5. **Size each wave** to what a team reviews in one pass: at most three M items, or one L item. A wave with an L item holds nothing else that touches its area.
6. **Fitness first**: each wave's rules go in at its start, red or as ratchets with today's baseline, exactly as [REFACTOR.md](REFACTOR.md) step 1 does for one candidate.

Write each wave's **done when** as the commands from the project's rules (build per destination, the suite, the fitness tests) and the result each must give.

Done when: every item sits in one wave, no item precedes one it depends on, and every wave has its done-when. A short roadmap is a result, not a failure: when the fit verdict is *Keep* and the ADRs already hold the big decisions, one wave of two items is the honest plan, and *not-worth-it* records what was weighed.
