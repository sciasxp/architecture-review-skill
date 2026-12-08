# architecture-review

An agent skill that reviews a codebase's architecture, or draws it as it is today. It works on any stack through **profiles** detected from the repo.

| Mode | What it does |
|---|---|
| `review` (default) | Identifies the architectural styles already in use, sizes the target to the project, reports deepening candidates as a visual HTML report, grills the one you pick, runs the refactor and locks it in with fitness tests. |
| `map` | Read-only. Draws the current architecture as an annotated HTML diagram: attention points, solutions already applied, migrations in progress, written rules vs code, hot spots, design patterns. |

| Profile | Detected by | Covers |
|---|---|---|
| `apple` | `*.xcodeproj`, `Package.swift`, `project.yml` | Swift on iOS, iPadOS, macOS, watchOS, visionOS |
| `android` | `settings.gradle(.kts)` + an Android plugin | Kotlin and Java, Compose and Views, Gradle modules, KMP |
| `generic` | fallback | any other repo, with the stack-neutral lenses only |

Adding a stack means adding `skills/architecture-review/profiles/<name>/`; the contract is in [PROFILES.md](skills/architecture-review/PROFILES.md).

## Install

Into every supported agent found on the machine:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh
```

Into chosen agents only:

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --agent claude,codex
```

From a clone (`--link` symlinks the skill, so `git pull` updates every agent):

```sh
git clone https://github.com/sciasxp/architecture-review-skill.git
cd architecture-review-skill
./install.sh --link
```

With [skillshare](https://github.com/runkids/skillshare), which syncs one skill to all your agents:

```sh
skillshare install sciasxp/architecture-review-skill
```

Restart the agent afterwards, then ask for the skill by name (`/architecture-review` in Claude Code). The skill sets `disable-model-invocation: true`, so agents that honour it run it only when you ask.

### Supported agents

| Agent | `--agent` | Skills folder |
|---|---|---|
| Claude Code | `claude` | `$CLAUDE_CONFIG_DIR/skills`, else `~/.claude/skills` |
| Codex CLI | `codex` | `~/.agents/skills` |
| pi | `pi` | `~/.pi/agent/skills` |
| OpenCode | `opencode` | `$XDG_CONFIG_HOME/opencode/skills`, else `~/.config/opencode/skills` |
| Gemini CLI | `gemini` | `~/.gemini/skills` |
| Hermes | `hermes` | `~/.hermes/skills` |
| shared | `agents` | `~/.agents/skills`, the Codex folder, for other agents that read it (never picked automatically) |
| anything else | `--dir PATH` | `PATH/architecture-review` |

An agent counts as found when its config folder exists (`$CODEX_HOME`, else `~/.codex`, for Codex) or its command is on `PATH`; Hermes counts by its folder only. `./install.sh --list` shows what it sees.

Gemini CLI loads skills only with its experimental Agent Skills setting turned on.

### Options

| Option | Effect |
|---|---|
| `-a, --agent LIST` | Comma-separated agents (see table). |
| `--all` | Every agent except `agents`. |
| `-d, --dir PATH` | Also install into `PATH/architecture-review`. Repeatable. |
| `--link` | Symlink to the checkout instead of copying. |
| `-f, --force` | Replace an `architecture-review` folder this installer did not create. |
| `--uninstall` | Remove it from the selected agents. |
| `-n, --dry-run` | Show what would happen. |
| `--ref REF` | Branch or tag to download (one-line form). |

The installer replaces only what it created, found by a marker file in a copy, or for a link by the target it recorded beside it (`.architecture-review.installer-link`). A folder or link it did not create is left alone and the run exits with an error, unless you pass `--force`. That keeps a skill managed by another tool, such as a symlink from a skill manager, from being overwritten.

It needs a POSIX `sh`; the one-line form also needs `curl` and `tar`. On Windows, run it from WSL or Git Bash.

### Update and uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh   # update copies
curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh -s -- --uninstall
```

Selecting `codex` also removes a copy an older version of this installer left in `~/.codex/skills`, which Codex no longer reads.

## Layout

```
install.sh
skills/architecture-review/
  SKILL.md          entry point: modes and the review process
  MAP.md            the map mode
  PROFILES.md       profile detection and contract
  profiles/
    apple/          probes, styles, platform lens, Swift fitness templates
    android/        probes, styles, platform lens, Kotlin fitness templates
  assets/ scripts/ references/   bundled docsite template, checker, component catalogue
  lenses/           stack-neutral lenses (depth, dependencies, domain, change, ...)
  *.md              report, refactor, fitness, vocabulary and fit guides
```

## License

[MIT](LICENSE)
