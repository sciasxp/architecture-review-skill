# Lens: change (The Pragmatic Programmer)

Reads the history, not just the tree: how the code behaves under change.

## Signals

- **Orthogonality broken**: commits that repeatedly touch the same unrelated set of files together. One concern is smeared across modules.
- **Knowledge duplication**: the same decision encoded in several places (a pricing table, a paragraph separator, a retry policy, a feature-flag check, a model id). Identical-looking code that changes for different reasons is not duplication.
- **Irreversible choices without a seam**: a vendor, engine, storage format or scraped source that has changed before (or is likely to) with its details spread across callers.
- **Broken windows**: a hot spot full of TODO/FIXME, disabled tests, warnings, lint suppressions or unsafe shortcuts (the profile's *Lens hooks* name the stack's). Decay invites more decay; a candidate here earns extra weight.

## Probes

```bash
# Files that change together (co-change pairs) over the last 300 commits, tests excluded
git log -300 --name-only --pretty=format:'--' -- "${PATHSPEC[@]}" "${TESTX[@]}" | grep -vE "$SKIP" | awk 'function pairs(){if(n>1)for(i in f)for(j in f)if(i<j)print i" | "j; delete f; n=0} /^--/{pairs(); next} NF{f[$0]=1;n++} END{pairs()}' | sort | uniq -c | sort -rn | head -20
grep -rnE 'TODO|FIXME|HACK|XXX' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk -F: '{print $1}' | sort | uniq -c | sort -rn | head
```

## Candidate shape

"Concentrate decision D in one module; the N call sites ask it." "Put a seam around volatile choice V so swapping it is one adapter." Measure the win in co-change: which pairs stop changing together.
