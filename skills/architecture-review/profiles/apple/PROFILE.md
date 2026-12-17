# Profile: apple

Swift on iOS, iPadOS, macOS, watchOS and visionOS: SwiftUI/UIKit/AppKit, SwiftData/Core Data, SPM, Xcode, XcodeGen or Tuist.

## Detect

`*.xcodeproj`, `*.xcworkspace`, `Package.swift`, `project.yml` (XcodeGen) or `Project.swift` (Tuist), with `.swift` sources. A server-side Swift package (Vapor, Hummingbird) matches too: the platform lens's UI, extension and persistence signals then do not apply; isolation and SPM still do. In a Kotlin Multiplatform repo, this profile takes `iosApp/` only.

## Source set

```bash
EXT='swift'
INC=(--include='*.swift')
SKIP='(^|/)(\.build|DerivedData|Pods|Carthage|SourcePackages)/'
PATHSPEC=('*.swift')
TESTX=(':(exclude)*Tests*')
```

## Project rules

- **Generator**: plain `.xcodeproj`, XcodeGen (`project.yml`), Tuist (`Project.swift`) or SPM only. With a generator, the `.xcodeproj` is output: edit the spec and regenerate.
- **Commands**: from `CLAUDE.md` / `AGENTS.md`; otherwise `xcodebuild -list` for schemes and `xcodebuild test -scheme <S> -destination '<D>'` per destination, or `swift test` for packages.
- **Module manifest**: `Package.swift` targets and their `dependencies:`; local packages referenced by the Xcode project (`XCLocalSwiftPackageReference` in `project.pbxproj`). Build settings that shape the architecture: `SWIFT_STRICT_CONCURRENCY`, `-default-isolation MainActor` in `OTHER_SWIFT_FLAGS`, deployment targets.

## Styles

Real apps are often mixed (an MVC core with newer SwiftUI MVVM features); record styles per area. A type named `*ViewModel` that only forwards to a model is not MVVM in practice: confirm by reading.

```bash
git ls-files -- "${PATHSPEC[@]}" | grep -vE "$SKIP" | tr '\n' '\0' | xargs -0 cat | wc -l
find . -name 'Package.swift' -not -path '*/.build/*'
find . -maxdepth 1 \( -name '*.xcodeproj' -o -name project.yml -o -name Project.swift \)
for p in 'UIViewController' 'NSViewController' 'UIHostingController' 'struct .*: View' \
         'ViewModel\b' 'ObservableObject' '@Observable' 'Coordinator\b' \
         'import ComposableArchitecture' 'Reducer\b' 'Interactor\b' 'Presenter\b' 'Router\b' \
         'UseCase\b' 'Repository\b' '@Model\b' 'NSManagedObject' '@Query\b' 'ModelContext' \
         'Container\.shared|Resolver|Swinject|@Injected|@Dependency\b'; do
  printf '%-45s %s\n' "$p" "$(grep -rlE "$p" "${INC[@]}" . | grep -vE "$SKIP" | wc -l)"
done
```

| Style | Family | Recognised by | Typical friction when outgrown |
|---|---|---|---|
| **MVC (UIKit/AppKit)** | MVC | View controllers own logic, networking and persistence; storyboards/xibs | Massive view controllers; logic untestable without UI |
| **MV, SwiftUI-native** | framework-native | Views own `@State`/`@Query`; `@Observable` models injected through `.environment`; no per-screen VM | Business rules inside `body` or view extensions; rules duplicated across views |
| **MVVM** | MVVM | One `*ViewModel` per screen (`@Observable` or `ObservableObject`) | Pass-through VMs (shallow); VMs grown into god objects holding domain rules |
| **MVVM-C / Coordinators** | MVVM | `*Coordinator` types own navigation | Coordinators duplicating `NavigationStack` state; navigation spread over two systems |
| **TCA** | unidirectional | `import ComposableArchitecture`, `Reducer`, `Store`, `@Dependency` | Reducer sprawl; effects reaching into persistence directly |
| **VIPER / RIBs** | layered per screen | Interactor + Presenter + Router (+ Builder) per screen | Five files per screen with shallow pass-throughs; changes touch every file |
| **Clean / hexagonal** | layered | `Domain`/`Data`/`Presentation` folders or targets, `UseCase`s, `Repository` protocols, a DI container | Single-adapter protocols everywhere; use cases that forward one call |
| **Modular SPM** | modular | Local `Package.swift` with feature/core targets | "Shared" dumping grounds; `public` everywhere |

## Sizing

| Tier | Architecture that fits | Seams that earn their place |
|---|---|---|
| **Small** | SwiftUI-native MV: views + a handful of `@Observable` models/services; `@Query` in views is fine | Only at volatile I/O (network, AI engines, scrapers), justified by a test adapter |
| **Medium** | Feature folders; MV or MVVM per team habit; a pure-Swift domain module where the rules live; platform shells for iOS/macOS | I/O seams + a domain module free of SwiftUI/SwiftData; 2–5 local SPM targets when compile times or reuse across targets demand it |
| **Large** | Modular SPM by bounded context; dependency rule enforced by the target graph; Clean/hexagonal where the domain is rich | Every seam the bounded contexts need, each guarded by a fitness function in CI |

Modifiers: one tier up for iOS + macOS or app extensions sharing logic.

## Lens hooks

The platform lens is [platform.md](platform.md).

| Lens | Signals | Probe |
|---|---|---|
| depth | a `protocol` with one conforming type and the same method list; a `UseCase` → `Repository` → `DataSource` chain forwarding one call; leaking seams such as "pass a `ModelContext` in" or "hop to `@MainActor` first"; tests using `@testable` to reach internals | protocols with one conformer, below |
| domain | rules written against `@Model` / `NSManagedObject` types, so they cannot run without a container, cross actors (non-`Sendable`) or be tested without SwiftData; a `Sendable` value type for the rule's input is often the fix | where persistence types reach, below |
| dependencies | `SwiftUI`, `UIKit`, `AppKit`, `SwiftData`, `CoreData` or a networking SDK imported where rules live; rules creating `URLSession`, `ModelContainer`, `UserDefaults.standard`; domain types gaining a `Color`/`View` conformance or `@Model` | imports per folder and `.shared` reads, below |
| granularity | several modules saving the same `@Model` type; main and background contexts mutating the same records; shared transaction = one `ModelContext.save()` | files that write models, below |
| change | force unwraps, `// swiftlint:disable`, disabled tests in a hot spot | generic TODO probe |
| security | external entry points (`onOpenURL`, `application(_:open:options:)`, `continue userActivity`, `WKScriptMessageHandler`, `NSXPCConnection`) parsed in several places; tokens in `UserDefaults` or `@AppStorage`; `SecItem*` calls spread over features instead of one keychain owner; ATS exceptions (`NSAllowsArbitraryLoads`, `NSExceptionAllowsInsecureHTTPLoads`); sensitive files written without `.completeFileProtection`; required-reason APIs with no `PrivacyInfo.xcprivacy` | security probes, below |

```bash
# Protocols with one conformer or none (hypothetical seams); a conformer that is a test fake makes it real. None: unused, or conformed outside the scan.
# A conformer is a type or extension declaring P after its name; a property typed P does not count.
grep -rnoE 'protocol [A-Z][A-Za-z0-9]*' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk '{print $NF}' | sort -u | while read p; do
  n=$(grep -rnE "(class|struct|enum|actor|extension) [A-Za-z0-9_.]+(<[^>]*>)?[[:space:]]*:[^{]*\b$p\b" "${INC[@]}" . | cut -d: -f1 | grep -vE "$SKIP" | wc -l); [ "$n" -le 1 ] && echo "$p conformers=$n"; done
# Framework imports per top-level folder
find . -mindepth 1 -maxdepth 2 -type d -not -path '*/.*' -print0 | while IFS= read -r -d '' d; do
  printf '%s/\n' "$d" | grep -qE "$SKIP" && continue
  imp=$(grep -rhE '^\s*(@[A-Za-z]+ +)*import ' "${INC[@]}" "$d" 2>/dev/null | awk '{print $NF}' | sort | uniq -c | sort -rn | head -6 | tr '\n' ' ')
  [ -n "$imp" ] && echo "$d: $imp"; done
grep -rnE '\.shared\b|UserDefaults\.standard|URLSession\.shared' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | head -40
# Where persistence types reach
grep -rlE '@Model\b|NSManagedObject|ModelContext|NSManagedObjectContext' "${INC[@]}" . | grep -vE "$SKIP"
# Files that write models (insert/delete/save); read hits to confirm the owner
grep -rnE '\.(insert|delete)\(|\.save\(\)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk -F: '{print $1}' | sort | uniq -c | sort -rn
```

Scale caveats: in a small SwiftUI-native app, views importing SwiftData is the architecture, and `@Model` types are the model; flag them only where real rules exist and a test or second consumer is blocked.

```bash
# Security: external entry points, keychain owners, tokens in defaults, ATS exceptions, privacy manifests (file:line only)
grep -rnE 'onOpenURL|onContinueUserActivity|open url: URL|continue userActivity|WKScriptMessageHandler|NSXPCConnection' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rlE 'SecItem(Add|Update|CopyMatching|Delete)|kSecClass' "${INC[@]}" . | grep -vE "$SKIP"
grep -rniE '(UserDefaults|@AppStorage)[^/]*(token|password|secret|api_?key|session)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rlE 'NSAllowsArbitraryLoads|NSExceptionAllowsInsecureHTTPLoads' --include='*.plist' --include='project.yml' --include='Project.swift' --include='project.pbxproj' . | grep -vE "$SKIP"
find . -name PrivacyInfo.xcprivacy -not -path '*/.build/*' -not -path '*/Pods/*' -not -path '*/DerivedData/*'
```

An ATS key is a lead: read its value and its domain. A keychain wrapper with one owner is the applied solution below, not a finding.

## Applied solutions

Rows added to MAP.md's catalogue:

| Solution | Reference | Probe | Counts when |
|---|---|---|---|
| **Isolation seam** | [platform.md](platform.md) | `actor`, `@ModelActor`, `Sendable` types at a boundary | work crosses the boundary through `Sendable` values, with no `nonisolated(unsafe)` on that path |
| **Single persistence owner** | [platform.md](platform.md) | `ModelContainer(` / `NSPersistentContainer` creation sites | one creation site; background work uses its own context |
| **Platform shell** | [platform.md](platform.md) | `#if os(` / `canImport(` distribution | shared core free of conditionals; the conditionals sit in thin per-platform shells |
| **Access control as interface** | [platform.md](platform.md), FITNESS.md interface budget | `package` / `private` use, exported declaration count | implementation is hidden; the exported surface is small against the module's size |
| **Single keychain owner** | [lenses/security.md](../../lenses/security.md) | `SecItem*` call sites | one module calls the keychain API; features ask it for what they need |
| **Validated entry point** | [lenses/security.md](../../lenses/security.md) | URL, user-activity and script-message handlers | each external entry point parses into a typed value (a route enum, a validated struct) before any rule sees it |

## Fitness

- **Files**: copy [templates/SourceTree.swift](templates/SourceTree.swift) unchanged and [templates/ArchitectureFitnessTests.swift](templates/ArchitectureFitnessTests.swift) into the unit-test target, in a `Fitness/` folder. `SourceTree` finds the repo root by walking up from its own `#filePath` to `.git` and parses `imports`, `identifiers`, `exportedDeclarationCount` and `hasPlatformConditional`. After adding files, regenerate (`xcodegen generate`, `tuist generate`) or add them to the target. XCTest-only suites translate the rules to `XCTAssert`; the reader is framework-free.
- **Compiler first**: an SPM target that does not declare a dependency cannot import it, and SPM rejects cycles.
- **Where it runs**: `swift test` and macOS runs always. iOS Simulator runs read the Mac's filesystem, so `#filePath` resolves; confirm on first use that the suite shows as run, not skipped. On physical devices the suite is disabled with a visible reason via `.enabled(if: SourceTree.isAvailable, …)`. With `-file-prefix-map` (reproducible builds) `#filePath` no longer points at the tree: set `SOURCE_TREE_ROOT` to the repo root in the test scheme's environment, and `SourceTree` uses it instead.

## Refactor guards

- **Project files**: after adding, moving or removing a Swift file, regenerate (`xcodegen generate`, `tuist generate`) or update target membership before building.
- **Persistence schema**: keep `@Model` / Core Data entity names, property names and types stable unless the plan includes a schema migration. Moving a model type between modules or renaming it can orphan the user's store; new stored properties need defaults for lightweight migration.
- **Concurrency**: the build stays clean under the project's strict-concurrency setting. A step that only compiles with new `@unchecked Sendable`, `nonisolated(unsafe)` or `MainActor.assumeIsolated` is a seam in the wrong place: stop and revisit the plan.
- **Access control**: `private`/`fileprivate` inside, `package` across local SPM targets, `public` only for real cross-package interfaces.
- **Previews and extensions**: SwiftUI previews and every extension target still compile; build them.

## Scenarios

- *Performance*: the user cold-launches the app → first screen interactive · under 400 ms on the oldest supported device; no SwiftData fetch on the main thread at launch.
- *Portability*: the team ships the macOS target → shares all non-UI code · zero `#if os` in the core.

## Migrations

| Migration | Old side (ERE) | New side (ERE) |
|---|---|---|
| UIKit/AppKit → SwiftUI | `UIViewController\|NSViewController\|UIView\b` | `: View\b` |
| ObservableObject → @Observable | `ObservableObject\|@Published` | `@Observable\b` |
| Core Data → SwiftData | `NSManagedObject\|NSPersistentContainer` | `@Model\b\|ModelContainer` |
| Completion handlers / Combine → async/await | `completion: @escaping\|import Combine` | `async \|await ` |
| XCTest → Swift Testing | `import XCTest` | `import Testing` |

The probes count test files for the last row only: drop `"${TESTX[@]}"` there.

In these cells `\|` is a plain `|` escaped for the table: drop the backslash in the probe.

## Patterns

Idioms that fill MAP.md's pattern roles on Apple platforms:

- **Observer**: `@Observable` / `ObservableObject` models observed by views, `AsyncSequence`, Combine publishers, `NotificationCenter`.
- **State / Reducer**: TCA reducers, or an enum state mutated only through one `send(_:)` / `apply(_:)`.
- **Coordinator**: `*Coordinator` types owning a navigation path; counts only when views stop pushing on their own.
- **DI container**: `.environment` injection, `@Dependency`, initialiser injection. Record it as an idiom unless it carries the point.
- **Monitor**: an `actor` guarding shared mutable state.
- Framework roles that do not count alone: `UIViewControllerRepresentable` (a framework adapter), delegate protocols the SDK defines, `URLSession` configuration builders.

```bash
# Protocols with two or more conformers and classes with two or more subclasses (Strategy, Template Method leads); counts declarations, not files
grep -rnoE '(protocol|class) [A-Z][A-Za-z0-9]*' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk '{print $NF}' | sort -u | while read b; do
  n=$(grep -rnE "(class|struct|enum|actor|extension) [A-Za-z0-9_.]+(<[^>]*>)?[[:space:]]*:[^{]*\b$b\b" "${INC[@]}" . | cut -d: -f1 | grep -vE "$SKIP" | wc -l); [ "$n" -ge 2 ] && echo "$b conformers=$n"; done | sort -t '=' -k2 -rn | head -20
grep -rnE 'static (let|var) shared\b' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | wc -l
```
