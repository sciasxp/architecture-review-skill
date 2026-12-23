# architecture-review

[![CI](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml/badge.svg)](https://github.com/sciasxp/architecture-review-skill/actions/workflows/ci.yml)

**English** · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md)

An agent skill that reviews your codebase's architecture, proposes refactors sized to the project, and carries out the one you pick.

Based on Matt Pocock's [`improve-codebase-architecture`](https://github.com/mattpocock/skills) skill.

<p align="center"><img src="docs/how-it-works.svg" alt="One command: profile, scope, fit, map and lenses, and a page with the roadmap read the code; grill, refactor and lock in change it with your approval. Closing an item updates the page, and running the command again resumes the open items." width="100%"></p>

## Quick start

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh
```

Restart your agent and ask for the skill by name. In Claude Code:

```text
/architecture-review
```

One command does what the project needs: it draws the current architecture, finds what to improve in architecture and security, and orders it into waves on one page. Pick an item and it carries it out, with your approval. Run it again to resume the open items.

Ask in any language: the page comes out in the conversation's language.

<details>
<summary>Narrow the run</summary>

| Ask for | You get |
|---|---|
| an area or a pain point | the same page, for that scope only |
| `map` | only the architecture as it is today |
| `plan` | only the candidates and the roadmap |
| `review` | candidates and roadmap for the most-changed code only: the cheapest analysis |

Pages are kept in `~/.architecture-review/`, outside your repo. They may name security findings, so check before sharing one.

</details>

## What makes it different

- **It fits the project to its size.** It names the style you already use and sizes the target: a five-screen app keeps its framework's pattern, and a layer stays only if it earns its place.
- **It shows before it asks.** You get one offline HTML page: the current architecture, before/after diagrams, the cost of each change and a prompt per item for a clean session.
- **It changes nothing on its own.** You pick a candidate, answer its questions and approve the plan. The refactor then runs in small steps, each with a green build.
- **It locks the decision in.** Each refactor ends with a fitness test in your own suite and an ADR, so the architecture cannot drift back unnoticed.

## Stacks

| Profile | Detected by | Covers |
|---|---|---|
| `apple` | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml`, `Project.swift` | Swift on iOS, iPadOS, macOS, watchOS, visionOS |
| `android` | `settings.gradle(.kts)` + an Android plugin | Kotlin and Java, Compose and Views, Gradle modules, KMP |
| `generic` | anything else | any repo, with the stack-neutral lenses |

To add a stack, add a folder under `skills/architecture-review/profiles/`. The contract is in [PROFILES.md](skills/architecture-review/PROFILES.md). Add cases for its probes to `tests/fixture/` and `tests/run.sh`, which CI runs on Linux and you run on macOS.

## Install

The quick start installs into every supported agent it finds. `./install.sh --list` shows what it sees.

<details>
<summary>Other ways to install</summary>

Into chosen agents only:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --agent claude,codex
```

From a clone; `--link` symlinks the skill, so `git pull` updates every agent:

```sh
git clone https://github.com/sciasxp/architecture-review-skill.git
cd architecture-review-skill
./install.sh --link
```

With [skillshare](https://github.com/runkids/skillshare):

```sh
skillshare install sciasxp/architecture-review-skill
```

</details>

<details>
<summary>Supported agents</summary>

| Agent | `--agent` | Skills folder |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, else `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, else `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` (turn on its experimental Agent Skills setting) |
| Hermes | `hermes` | `~/.hermes/skills` |
| shared | `agents` | `~/.agents/skills`, the Codex folder, for other agents that read it (never picked automatically) |
| anything else | `--dir PATH` | `PATH/architecture-review` |

An agent counts as found when its config folder exists (`$CODEX_HOME`, else `~/.codex`, for Codex) or its command is on `PATH`. Hermes counts by its folder only.

</details>

<details>
<summary>Options and uninstall</summary>

| Option | Effect |
|---|---|
| `-a, --agent LIST` | Comma-separated agents (see the table above). |
| `--all` | Every agent except `agents`. |
| `-d, --dir PATH` | Also install into `PATH/architecture-review`. Repeatable. |
| `--link` | Symlink to the checkout instead of copying. |
| `--auto-update` | With `--link`: pull the checkout daily. Removed by `--uninstall`. |
| `-f, --force` | Replace an `architecture-review` folder this installer did not create. |
| `--uninstall` | Remove the skill from the selected agents. |
| `-n, --dry-run` | Show what would happen. |
| `--ref REF` | Branch or tag to download (one-line form). |

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --uninstall
```

The installer only replaces what it created. It recognises a copy by a marker file and a link by the target it recorded beside it. Anything else, such as a link from a skill manager, is left alone unless you pass `--force`. Selecting `codex` also removes a copy that older versions left in `~/.codex/skills`.

It needs a POSIX `sh`. The one-line form also needs `curl` and `tar`. On Windows, run it from WSL or Git Bash.

The skill sets `disable-model-invocation: true`, so agents that honour it run the skill only when you ask for it.

</details>

## Update

| Installed with | To update |
|---|---|
| the one-liner (a copy) | run the one-liner again |
| `--link` (a clone) | `git pull` in the clone |
| `--link --auto-update` | nothing: the clone pulls daily at 09:00 (launchd on macOS, cron elsewhere) |

```sh
./install.sh --link --auto-update   # from the clone; --list shows it, --uninstall turns it off
```

Restart the agent afterwards: skills load at startup.

## Inside the skill

```
skills/architecture-review/
  SKILL.md        entry point: the steps, from resume to lock-in
  MAP.md          how the current architecture is recorded
  PLAN.md         how the items are ordered into waves
  REPORT.md       the page, its prompts and how items are closed
  PROFILES.md     how stacks are detected, and the profile contract
  profiles/       apple, android: probes, styles, platform lens, fitness test templates
  lenses/         stack-neutral lenses: depth, domain, dependencies, change, security, ...
  assets/ scripts/ references/   report template, page checker, component catalogue
```

The skill's instructions are in English because the agent reads them. Pages come out in the conversation's language.

## Development

```sh
tests/run.sh          # probes on tests/fixture, then the installer in a throwaway HOME
tests/check-pages.sh  # report checker; run from a folder where the playwright package resolves
PROBE_SHELL=zsh tests/run.sh   # the probes under zsh, the default shell on macOS
tests/swift-templates.sh       # unit tests of the Swift fitness templates
```

CI runs the first two on Linux, plus `shellcheck` and the Kotlin fitness templates' unit tests (JUnit). On macOS, run all four by hand before a push: the Swift templates and the BSD tools are tested only there.

## Credits

This skill starts from Matt Pocock's [`improve-codebase-architecture`](https://github.com/mattpocock/skills): deep modules, the deletion test, grilling the chosen candidate and the HTML report all come from there. On top of that it adds stack profiles, sizing the architecture to the project, a map of the current architecture, a roadmap in waves, and locking each decision in with fitness functions.

When they are installed, it also loads his `codebase-design`, `grilling`, `domain-modeling` and `tdd` skills. The vocabulary it borrows from architecture books, and how it settles their conflicts, is in [VOCABULARY.md](skills/architecture-review/VOCABULARY.md).

## License

[MIT](LICENSE)
