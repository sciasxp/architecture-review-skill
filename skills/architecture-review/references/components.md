# Docsite components

## Visual ladder

For each section, use the first step that shows the idea:

1. **Diagram** (`figure` + `svg.dia`): flow, architecture, lifecycle, "from X to Y".
2. **Chart** (`svg.plot` + `.stats`): a quantity that changes over time or with a parameter.
3. **Structured grid**: `.lanes` (two modes side by side per step), `.timeline` (phases), `.gate-grid` (criteria), `.roadmap` (proposals with gate and dependency), `.compare-row` + `.pill same|adapt|gap` (source × implementation).
4. **Anatomy** (`.split` with `.file` + `.anatomy`): the structure of a record or file, field by field.
5. **Table** (`.scroll` > `table`): data to look up.
6. **Prose**: only what no step above shows.

## Colours by role

| Token | Role |
|---|---|
| `--w1` | main flow, links, focus, highlight |
| `--w2` | success, reinforcement, "same" |
| `--w3` | control, alternative, second axis |
| `--inv` | attention, gap |
| `--danger` | limit, error |

Use `.legend` with `.key` whenever a figure uses more than one colour.

## Supporting pieces

- `.callout` with `<b>` for a figure's conclusion.
- `details.reference` for reference material that would interrupt the reading.
- `.command` with `.cmd-tabs` tabs and a copy button for commands.
- `.tree` for directory structures.
- `figure.editorial` for a frameless diagram that sits in the text.
