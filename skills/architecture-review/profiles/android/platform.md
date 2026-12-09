# Lens: Android platform

What generic architecture advice misses on Android. Read every candidate through the toolchain: the Gradle module graph, Kotlin's `internal` visibility and the DI graph enforce seams for free when they are placed on their lines.

## Signals

- **Lifecycle and process death.** Screen state held in Activity/Fragment fields or plain ViewModel properties that must survive process death but has no `SavedStateHandle` / `rememberSaveable`; work started in `viewModelScope` that must outlive the screen (belongs in WorkManager or an application-scoped component).
- **Threading as a seam.** Coroutine dispatchers are the isolation boundary. Smells: `Dispatchers.IO` hard-coded inside repositories (untestable timing; inject the dispatcher), suspend functions that are not main-safe, `GlobalScope`, `runBlocking` in production code, Flows collected without lifecycle awareness (`collectAsStateWithLifecycle`, `repeatOnLifecycle`).
- **Context reach.** An Activity `Context` held by a singleton or ViewModel (leak), `AndroidViewModel` used only to reach resources, rules that take a `Context` to read one string or preference.
- **Persistence ownership.** Who opens each database file and DataStore? Several `Room.databaseBuilder` calls for one file (a companion singleton plus a Hilt `@Provides` is the usual pair: each instance has its own invalidation tracker and migration list, and a Hilt singleton survives the account switch that clears the other), Room and a legacy ORM (ORMLite, `SQLiteOpenHelper`) on the same file, two `preferencesDataStore` delegates for the same file (DataStore throws when two instances are active for one file), DAOs called from ViewModels, workers and repositories alike.
- **DI graph as seams.** A Hilt `@Binds` with one implementation and no `@TestInstallIn` replacement is a hypothetical seam; scopes (`@Singleton`, `@ViewModelScoped`) wider than the state they hold; Koin `get()` inside rules hides dependencies from the interface.
- **Gradle modules as enforcement.** Modules make the dependency rule a build error and shrink incremental builds. Split signals: slow builds in a hot spot, a second consumer (Wear, TV, widget, KMP iOS), a core already free of `android.*` imports. Over-split signals: `api(...)` used by default, modules with one file, a `:core:common` everything depends on, feature modules depending on each other.
- **Visibility as interface.** Kotlin's default is `public`, so in a module without `internal` every type is in the interface. `internal`, `explicitApi()` mode and `implementation(...)` over `api(...)` mark what is implementation.
- **Second consumers and variants.** Wear OS, TV, Auto, Glance widgets, services, a KMP iOS app and product flavors (`src/<flavor>/`) compile the same rules under different constraints. Code copied between flavor source sets, or `if (BuildConfig.FLAVOR == …)` inside rules, signals a missing seam.
- **Compose boundaries.** Business rules inside composables; a `ViewModel` passed deep into the composable tree instead of state plus event lambdas; navigation logic spread between composables and ViewModels.

## Probes

```bash
grep -rnE 'GlobalScope|runBlocking|Dispatchers\.(IO|Default)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE 'src/(test|androidTest)/' | head -30
grep -rnE 'Room\.(databaseBuilder|inMemoryDatabaseBuilder)\(|SQLiteOpenHelper|preferencesDataStore\(|getSharedPreferences\(' "${INC[@]}" . | grep -vE "^[^:]*$SKIP"
grep -rnE 'AndroidViewModel|context: Context|: Context\b' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -viE 'activity|fragment|application|composable' | head -20
grep -rnE '^\s*api\(|explicitApi' --include='build.gradle*' . | grep -vE "^[^:]*$SKIP"
grep -rnE 'SavedStateHandle|rememberSaveable' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk -F: '{print $1}' | sort -u | head
```

## Scale caveat

A single-module, phone-only app does not need Gradle modules, flavors as seams or an `:api`/`:impl` split. Modules come when build time, a second consumer or dependency enforcement demands them. Threading and process-death smells matter at every size: they are correctness, not ceremony.

## Candidate shape

"Inject the dispatcher into repository R; tests pass a `StandardTestDispatcher`." "Extract a pure-Kotlin `:core:domain` with no `android.*` imports; the app and the Wear module adapt it." "One owner for the `RoomDatabase`; ViewModels reach data only through repositories." "Move screen state into `SavedStateHandle`; the ViewModel restores it on recreation."
