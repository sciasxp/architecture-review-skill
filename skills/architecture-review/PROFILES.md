# Profiles

The process (SKILL.md, MAP.md, PLAN.md), the lenses and the vocabulary hold for any stack. Everything that depends on the language, the build system or the platform lives in a **profile**: one folder under `profiles/` per stack. A run detects its profile(s) in step 1 and reads only those.

## Registry

| Profile | Folder | Matches when the repo holds |
|---|---|---|
| `apple` | [profiles/apple/](profiles/apple/PROFILE.md) | `*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml` (XcodeGen) or `Project.swift` (Tuist), with `.swift` sources |
| `android` | [profiles/android/](profiles/android/PROFILE.md) | `settings.gradle(.kts)` plus `AndroidManifest.xml` or a module applying `com.android.application` / `com.android.library`; also the Kotlin side of a Kotlin Multiplatform repo |

## Detect

Run from the repo root:

```bash
find . -maxdepth 4 \( -name .git -o -name node_modules -o -name build -o -name .build -o -name DerivedData -o -name Pods -o -name .gradle \) -prune -o \
  \( -name '*.xcodeproj' -o -name '*.xcworkspace' -o -name Package.swift -o -name project.yml -o -name Project.swift \
     -o -name 'settings.gradle*' -o -name 'build.gradle*' -o -name AndroidManifest.xml \
     -o -name pubspec.yaml -o -name package.json -o -name pyproject.toml -o -name go.mod -o -name Cargo.toml \) -print
git ls-files | grep -vE '(^|/)(vendor|third_party|node_modules|Pods|Carthage|build|\.build|DerivedData|\.gradle)/' | sed -n 's/.*\.\([A-Za-z0-9]*\)$/\1/p' | sort | uniq -c | sort -rn | head -8
grep -rlE 'com\.android\.(application|library)|kotlin\("multiplatform"\)|org\.jetbrains\.kotlin\.multiplatform' --include='build.gradle*' . 2>/dev/null | head
```

Then:

1. Every profile whose **Matches when** holds is active, except in a cross-platform app (see [Generic fallback](#generic-fallback)). Read its `PROFILE.md` in full.
2. Assign each top-level source area to exactly one active profile, by path (`iosApp/` → `apple`, `androidApp/` and a KMP `shared/` → `android`). One repo with two apps runs both profiles, each on its own areas; the page shows both, one band per profile's styles.
3. State the result in one line before going on: `Profile: apple` or `Profiles: apple (iosApp/), android (androidApp/, shared/)`. It goes in the page's `.eyebrow` too.

Done when: every top-level source area names its profile, or `generic`.

## Generic fallback

No profile matches (web, backend, a JVM server without Android), or the app is cross-platform (`pubspec.yaml` with a `flutter` dependency, `package.json` with `react-native`): run anyway, as `generic`, and say so in the first line of the reply and in the page's lede. A cross-platform app's `ios/` and `android/` folders hold native shells: they match `apple` and `android`, but those profiles apply only to those folders, and only when the scope reaches them.

- **Source set**: take the dominant extensions from the `git ls-files` count and write the source-set block (below) yourself; skip directories the build tool generates.
- **Styles**: the cross-stack families in [ARCHITECTURE-FIT.md](ARCHITECTURE-FIT.md); confirm each by reading.
- **Lenses**: all of them except platform, with their generic probes only.
- **Fitness**: write the rule shapes of [FITNESS.md](FITNESS.md) by hand in the project's own test framework, reading files from the repo root the way the existing profiles' `SourceTree` templates do.
- **Refactor**: the generic guards in [REFACTOR.md](REFACTOR.md); find the build and test commands in the project's manifest (`package.json` scripts, `Makefile`, `pyproject.toml`).

At the end, offer to write the missing profile from what the run learned.

## The profile contract

A `PROFILE.md` carries these sections, under these headings, so every step knows where to look:

| Section | Holds | Read by |
|---|---|---|
| `## Detect` | marker files, variants (e.g. KMP), what is out of scope | this file |
| `## Source set` | one bash block defining `EXT`, `INC`, `SKIP`, `PATHSPEC`, `TESTX` (below) | every probe |
| `## Project rules` | where build/test commands live, the project generator, the module manifest and how to read its graph | SKILL.md step 1, REFACTOR.md |
| `## Styles` | the style probe and the table: style, recognised by, friction when outgrown, family | ARCHITECTURE-FIT.md |
| `## Sizing` | per tier: the architecture that fits and the seams that earn their place, plus tier modifiers | ARCHITECTURE-FIT.md |
| `## Lens hooks` | per lens: stack-specific signals and probes. The platform lens is a separate `platform.md` in the profile folder | SKILL.md step 4, MAP.md |
| `## Applied solutions` | extra rows for MAP.md's solutions catalogue | MAP.md |
| `## Fitness` | templates in `templates/`, where they go, how they run, their limits | FITNESS.md |
| `## Refactor guards` | what breaks silently on this stack when code moves | REFACTOR.md |
| `## Scenarios` | two or three quality-attribute scenarios typical of the stack | lenses/quality-attributes.md |
| `## Migrations` | common old → new migrations on the stack, each with an ERE probe per side | MAP.md, *Measure the trajectory* |
| `## Patterns` | probes that find pattern candidates, the stack's pattern idioms, and the framework roles that do not count | MAP.md, *Name the design patterns* |

### Source set

Shell state does not persist between commands: prefix every probe with the active profile's block. Arrays keep the probes correct in both bash and zsh.

```bash
EXT='swift'                                  # extensions, space-separated (for reports)
INC=(--include='*.swift')                    # grep include flags
SKIP='(^|/)(\.build|DerivedData)/'          # paths to drop from grep and git ls-files output (ERE)
PATHSPEC=('*.swift')                         # git pathspecs for history probes
TESTX=(':(exclude)*Tests*')                  # git pathspecs that drop test code
```

Generic probes then read `grep -rnE '<pattern>' "${INC[@]}" . | grep -vE "^[^:]*$SKIP"` and `git log … -- "${PATHSPEC[@]}" "${TESTX[@]}"`. The `^[^:]*` keeps `SKIP` on the path of a `file:line:text` hit, never on the code itself.

## Adding a profile

1. Create `profiles/<name>/PROFILE.md` with every section of the contract, and `platform.md` with the platform lens (Signals, Probes, Scale caveat, Candidate shape, as in the existing ones).
2. Add `templates/` with a source-tree reader and a fitness test file in the stack's test framework, covering the four rule shapes of FITNESS.md.
3. Add a row to the [registry](#registry) and its marker files to the detect probe.
4. Run `map` on a real project of that stack. Done when the profile line names the new profile, every probe returns without error, and the fitness template compiles and runs in that project.
