# Lens: Apple platform

What generic architecture advice misses on iOS/macOS. Read every candidate here through the toolchain: the compiler (Swift 6 strict concurrency, access control, SPM target graph) enforces seams for free when they are placed on its lines.

## Signals

- **Isolation as an architectural seam.** Actors and global actors are module seams the compiler checks. Smells: `@MainActor` spread over non-UI rules (they then cannot run in the background or in tests without hopping); `nonisolated(unsafe)` / `@unchecked Sendable` used to push a type across a seam it was not shaped for; non-`Sendable` `@Model` instances passed between actors.
- **Persistence ownership.** Who owns the `ModelContainer`/`ModelContext` (or Core Data stack)? Several modules creating contexts, background work using the main context, `@Query` in views and the same rules re-implemented in a service.
- **`@Observable` roles.** Is each observable a view's state (fine to be thin), a domain model (rules live here; keep it UI-framework-free), or an app-wide service (inject it via `.environment`, not singletons)? An observable playing all three roles is a candidate. Remember `@Observable` instruments stored properties only.
- **Platform shells.** `#if os(iOS)` / `#if os(macOS)` / `canImport(UIKit)` scattered through rules signals a missing seam: shared core + thin per-platform shell.
- **Second consumers.** Widgets, share/action extensions, App Intents, watch and macOS targets compile the same code under different constraints (memory, no UIApplication, different lifecycles). A second consumer turns a hypothetical seam into a real one, and code that drags `UIApplication.shared` or the whole app module into an extension is a candidate.
- **SPM as enforcement.** Local packages make the dependency rule a compile error and shrink incremental build times. Signals for a package split: slow incremental builds in a hot spot, an extension that must share logic, a clean core already free of UI imports. Over-split signals: `public` on most declarations, packages with one file, a `Shared` package everything imports.
- **Access control as interface.** `internal`-by-default in one big target means every type is in every module's interface. `package` (Swift 5.9+) and `private`/`fileprivate` mark what is implementation.

## Probes

```bash
grep -rnE '#(if|elseif)[[:space:]].*[^A-Za-z0-9_](os|canImport|targetEnvironment)\(' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk -F: '{print $1}' | sort | uniq -c | sort -rn | head
grep -rnE 'nonisolated\(unsafe\)|@unchecked Sendable|MainActor\.assumeIsolated' "${INC[@]}" . | grep -vE "^[^:]*$SKIP"
grep -rnE 'ModelContainer\(|ModelContext\(|NSPersistentContainer' "${INC[@]}" . | grep -vE "^[^:]*$SKIP"
grep -rlE '@MainActor' "${INC[@]}" . | grep -vE "$SKIP" | grep -vE '(View|ViewController|Scene|App)\.swift$' | head -20
```

## Scale caveat

A single-target, iOS-only app does not need packages or platform shells. Packages come when compile time, a second consumer, or dependency enforcement demands them. Isolation smells matter at every size: they are correctness, not ceremony.

## Candidate shape

"Move rule R off `@MainActor` into a `Sendable` module; the view model hops once at the seam." "Extract a `Core` package free of UIKit/AppKit; iOS and macOS shells adapt it." "One owner for the `ModelContainer`; background work gets its own `ModelActor`."
