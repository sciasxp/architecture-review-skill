# Lens: code (Clean Code)

Applies only *inside* the modules other lenses already named as candidates. It never produces a candidate on its own and never splits a deep module to make it smaller.

## What to note, per candidate

- **Names**: types and functions named in the ubiquitous language; mechanics-names (`Manager`, `Helper`, `Util`, `Data`, `Info`) replaced by domain words where one exists.
- **One level of abstraction per function**: a function mixing policy and byte-level detail is a hint where an internal seam belongs.
- **Command/query separation**: functions that both return a value and mutate state make the module harder to test through its interface.
- **Error handling as interface**: typed errors or clear `throws` contracts instead of `try?` swallowing failures or `fatalError` in recoverable paths.
- **Comments that explain why**, kept; comments narrating what the code does, a sign the names can improve.

## How it shows up in the report

As a short "while we are here" list inside the candidate's card, applied during the refactor's contract step. Never as its own card.
