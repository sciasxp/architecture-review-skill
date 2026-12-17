# Profile: android

Kotlin and Java on Android: Jetpack Compose or Views, ViewModel, coroutines/Flow, Room/DataStore, Hilt/Dagger/Koin, Gradle modules. Also the Kotlin side of Kotlin Multiplatform (`shared/`, `commonMain`).

## Detect

`settings.gradle` or `settings.gradle.kts`, plus `AndroidManifest.xml` or a build file applying `com.android.application` / `com.android.library` (often through a version-catalog alias such as `alias(libs.plugins.android.application)` or a convention plugin in `build-logic/`). KMP: a module applying `kotlin("multiplatform")`; its `iosMain` and the `iosApp/` folder are read with the `apple` profile in mind, but `iosApp/` itself belongs to `apple`. A JVM server (Spring, Ktor) without Android is out of scope: run `generic`.

## Source set

```bash
EXT='kt java'
INC=(--include='*.kt' --include='*.java')
SKIP='(^|/)(build|\.gradle|generated|\.idea)/'
PATHSPEC=('*.kt' '*.java')
TESTX=(':(exclude)*src/test/*' ':(exclude)*src/androidTest/*' ':(exclude)*src/*Test/*')
```

## Project rules

- **Commands**: from `CLAUDE.md` / `AGENTS.md`; otherwise the Gradle wrapper: `./gradlew assembleDebug`, `./gradlew testDebugUnitTest` (JVM unit tests), `./gradlew lint`, `./gradlew connectedDebugAndroidTest` (needs a device or emulator: say so when it was not run). `./gradlew tasks` lists what exists.
- **Module manifest**: `settings.gradle(.kts)` `include(":…")` lists the modules; each module's `build.gradle(.kts)` declares `implementation(project(":…"))`, the Groovy form `implementation(project(path: ':…'))`, `api(...)`, or typesafe `projects.core.data`. Read the graph with `find . -name 'build.gradle*' -not -path '*/build/*' -exec grep -oE "project\((path: *)?['\"]:[^'\"]+" {} +`. Dependencies and plugins come from `gradle/libs.versions.toml`; shared build logic from `build-logic/` convention plugins. `./gradlew :app:dependencies --configuration debugRuntimeClasspath` prints the resolved graph.
- **Variants**: build types and product flavors (`productFlavors`, `src/<flavor>/`) compile different code; every variant that compiles the touched code is a destination.

## Styles

A class extending `ViewModel` that only forwards to a repository is not MVVM in practice: confirm by reading.

```bash
git ls-files -- "${PATHSPEC[@]}" | grep -vE "$SKIP" | tr '\n' '\0' | xargs -0 cat | wc -l
find . -maxdepth 1 -name 'settings.gradle*' -exec grep -hE 'include\(|include ' {} +
for p in '(: |extends )(AppCompat|Component|Fragment)?Activity\b' '(: |extends )Fragment\b' '@Composable' \
         '(: |extends )(Android)?ViewModel\b' 'LiveData<' 'StateFlow<' 'Presenter\b' 'Contract\b' \
         'UiState\b' 'sealed (class|interface) \w*(Intent|Event|Action)\b' 'UseCase\b' 'Repository\b' \
         '@Entity\b' '@Dao\b' 'RoomDatabase' '@HiltAndroidApp|@AndroidEntryPoint' '@Module\b' \
         'org\.koin|by inject\(\)|koinViewModel' 'NavHost|findNavController' 'io\.reactivex' 'AsyncTask' 'com\.j256\.ormlite|SQLiteOpenHelper' 'expect (class|fun|val)|actual (class|fun|val)'; do
  printf '%-55s %s\n' "$p" "$(grep -rlE "$p" "${INC[@]}" . | grep -vE "$SKIP" | wc -l)"
done
```

| Style | Family | Recognised by | Typical friction when outgrown |
|---|---|---|---|
| **Activity/Fragment-centric** | MVC | Activities and Fragments own logic, networking and DB access; `AsyncTask`, callbacks | God activities; logic lost on rotation or process death; untestable without instrumentation |
| **MVP** | MVP | `*Contract` interfaces with `View`/`Presenter`, `*Presenter` classes | Presenter per screen forwarding to repositories; lifecycle attach/detach bugs |
| **MVVM (Jetpack)** | MVVM | `ViewModel` subclasses exposing `LiveData` or `StateFlow`; Data Binding or Compose | Pass-through VMs; VMs grown into god objects holding domain rules |
| **UDF / MVI** | unidirectional | one `StateFlow<UiState>` per screen, sealed `Intent`/`Event`/`Action`, reducers; Orbit, Mavericks, Circuit, Molecule | Event and state types per screen with shallow reducers; effects reaching into persistence directly |
| **Guide-to-app-architecture layers** | layered | `ui/`, `domain/` with `UseCase`s, `data/` with `Repository` interfaces and implementations | Single-implementation interfaces everywhere; use cases that forward one call |
| **Modular Gradle** | modular | `:core:*`, `:feature:*` modules, `build-logic/` convention plugins, sometimes `:api`/`:impl` pairs | `:core:common` dumping grounds; `api(...)` everywhere; feature-to-feature dependencies |
| **KMP shared core** | modular | `commonMain` with `expect`/`actual`, a `shared` module consumed by Android and iOS | Platform types leaking into `commonMain`; `expect` used where an interface + two adapters would do |

DI is not a style: record it per area (Hilt, Dagger, Koin, manual) because it decides where seams can sit.

## Sizing

| Tier | Architecture that fits | Seams that earn their place |
|---|---|---|
| **Small** | One `:app` module, packages by feature, Compose + one `ViewModel` per screen exposing `StateFlow<UiState>`; repositories only at I/O; manual DI or Hilt | Only at volatile I/O (network, AI engines, sensors), justified by a test adapter |
| **Medium** | Feature packages or a few modules (`:core:data`, `:core:model`, a pure-Kotlin `:core:domain` where rules live), Hilt, single activity + Navigation | I/O seams + a domain module with no `android.*`/`androidx.*` imports; 3–8 Gradle modules when build time or a second consumer demands it |
| **Large** | Modular by bounded context (`:feature:*`, `:core:*`, optional `:api`/`:impl` split), convention plugins, dependency rule enforced by the module graph | Every seam the bounded contexts need, each guarded by a fitness function in CI |

Modifiers: one tier up for form factors or consumers sharing logic (Wear OS, TV, Auto, Glance widgets, a KMP iOS app) and for several product flavors with diverging code.

## Lens hooks

The platform lens is [platform.md](platform.md).

| Lens | Signals | Probe |
|---|---|---|
| depth | an `interface` with one implementation and the same method list; `UseCase` with one `operator fun invoke` forwarding one repository call; `Repository` → `DataSource` → `Dao` chains; leaking seams such as "call `init()` first", "pass a `Context` in", "collect on `Dispatchers.Main`"; tests reaching internals via `@VisibleForTesting` | interfaces with one implementation, below |
| domain | Room `@Entity` classes or network DTOs (`@SerializedName`, `@Json`, `@Serializable`) used as the domain model, so rules need Room or a parser to run; domain types implementing `Parcelable` for convenience | where persistence and DTO types reach, below |
| dependencies | `android.*` / `androidx.*` imports where rules live; rules creating `Retrofit`, `Room.databaseBuilder`, `OkHttpClient`, `SharedPreferences`; Kotlin `object` singletons and `lateinit var instance` holders read from rules; Koin `get()` inside rules (service locator) | imports per module and singletons, below |
| granularity | several modules writing the same table or DataStore file; DAOs called from ViewModels and from workers with no single owner; shared transaction = one `@Transaction` / `withTransaction` | DAO writers, below |
| change | `!!`, `@Suppress`, `//noinspection`, `@Ignore`d tests, a growing `lint-baseline.xml` in a hot spot | generic TODO probe |
| security | exported components without `android:permission`; intent extras and `intent.data` read in several screens instead of one parser; `addJavascriptInterface` / `@JavascriptInterface`; tokens in `SharedPreferences` or DataStore unencrypted; `usesCleartextTraffic="true"` or `cleartextTrafficPermitted="true"`; `allowBackup="true"` beside sensitive stores; `debuggable="true"` in a manifest; `OkHttpClient` / `Retrofit` built in several modules | security probes, below |

```bash
# Interfaces with one implementation or none (hypothetical seams); a test fake or a @TestInstallIn replacement makes it real. None: unused, or implemented outside the scan.
# An implementation is a class or object naming I after its constructor (or on the `) :` line that closes a
# multi-line one; Kotlin style puts a space before that `:`, none before a function's return type), or Java
# `implements I`; a property or parameter typed I, or a function returning I, does not count.
grep -rnoE '(fun )?interface [A-Z][A-Za-z0-9]*' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk '{print $NF}' | sort -u | while read i; do
  n=$(grep -rnE "(\b(class|object)( [A-Za-z0-9_]+)?(<[^>]*>)?[^({:=]*(\([^)]*\))?|^[[:space:]]*\)[[:space:]]+)[[:space:]]*:[^{=]*\b$i\b|implements [^{]*\b$i\b" "${INC[@]}" . | cut -d: -f1 | grep -vE "$SKIP" | wc -l); [ "$n" -le 1 ] && echo "$i implementations=$n"; done
# Package imports per module (first two segments)
for m in $(grep -rlE 'android|kotlin|java' --include='build.gradle*' . | grep -vE "$SKIP" | xargs -n1 dirname | sort -u); do
  imp=$(grep -rhE '^import ' "${INC[@]}" "$m/src/main" 2>/dev/null | awk '{print $2}' | cut -d. -f1-2 | sort | uniq -c | sort -rn | head -6 | tr '\n' ' ')
  [ -n "$imp" ] && echo "$m: $imp"; done
grep -rnE '^\s*(internal |private )?object [A-Z]|lateinit var instance|GlobalContext|KoinJavaComponent' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | head -30
# Where persistence and DTO types reach
grep -rlE '@Entity\b|@Dao\b|RoomDatabase|@SerializedName|@Json\(|@Serializable' "${INC[@]}" . | grep -vE "$SKIP"
# DAO writers: who calls insert/update/delete/upsert; read hits to confirm the owner
grep -rnE '@(Insert|Update|Delete|Upsert)\b|@Query\("(INSERT|UPDATE|DELETE)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk -F: '{print $1}' | sort | uniq -c | sort -rn
```

Scale caveats: in a small single-module app, ViewModels calling a repository that wraps Room directly is the architecture; Room entities as the model are fine where the domain is CRUD.

```bash
# Security: manifest and network-config flags, external entry points, keystore owners, tokens in preferences, network clients (file:line only)
grep -rnE 'android:(exported|usesCleartextTraffic|allowBackup|debuggable)="true"|cleartextTrafficPermitted="true"' --include='*.xml' . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rnE 'addJavascriptInterface|@JavascriptInterface|get(String|Parcelable|Serializable)Extra|intent\.data\b|getQueryParameter' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rlE 'AndroidKeyStore|KeyGenParameterSpec|MasterKey|Cipher\.getInstance' "${INC[@]}" . | grep -vE "$SKIP"
grep -rniE '(putString|putStringSet|stringPreferencesKey)\([^)]*(token|password|secret|api_?key|session)' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | grep -vE '^[^:]*:[0-9]+:[[:space:]]*(//|/?\*|#)' | cut -d: -f1-2
grep -rlE 'OkHttpClient(\.Builder)?\(|Retrofit\.Builder\(' "${INC[@]}" . | grep -vE "$SKIP"
```

An exported launcher activity, or an exported component that checks its caller and parses its input in one place, is fine: read each hit before it becomes a finding.

## Applied solutions

Rows added to MAP.md's catalogue:

| Solution | Reference | Probe | Counts when |
|---|---|---|---|
| **Injected dispatchers** | [platform.md](platform.md) | `CoroutineDispatcher` constructor parameters, `@IoDispatcher`-style qualifiers | rules and repositories receive their dispatcher; tests pass a test dispatcher |
| **Single persistence owner** | [platform.md](platform.md) | `Room.databaseBuilder(` and `preferencesDataStore(` sites, DAO call sites | one builder per database; DAOs used only by the data module |
| **Process-death-safe state** | [platform.md](platform.md) | `SavedStateHandle`, `rememberSaveable` | screen state that must survive process death is restored from it |
| **DI replacement in tests** | [platform.md](platform.md), two-adapter rule | `@TestInstallIn`, `@UninstallModules`, Koin test modules | the seam's test adapter is swapped through the DI graph |
| **Module visibility as interface** | [platform.md](platform.md), FITNESS.md interface budget | `internal` use, `explicitApi()`, `api(` vs `implementation(` | implementation is `internal`; `api(` only where a dependency's types appear in the interface |
| **Single keystore owner** | [lenses/security.md](../../lenses/security.md) | `AndroidKeyStore`, `Cipher.getInstance` sites | one module creates keys and ciphers; features ask it |
| **One network client** | [lenses/security.md](../../lenses/security.md) | `OkHttpClient` / `Retrofit.Builder` sites, `network_security_config` | one builder, injected; TLS, pinning and timeouts set there |

## Fitness

- **Files**: copy [templates/SourceTree.kt](templates/SourceTree.kt) unchanged and [templates/ArchitectureFitnessTest.kt](templates/ArchitectureFitnessTest.kt) into one module's JVM unit-test source set, e.g. `app/src/test/kotlin/fitness/`. The rules read the whole repo, so one copy guards every module. `SourceTree` walks up from the test's working directory (Gradle sets it to the module) to `.git`, skips `build/` and dot folders, and parses `imports` (fully qualified), `identifiers` and `exportedDeclarationCount`.
- **Framework**: the templates use JUnit 4 (`junit:junit`, present in most Android modules). On JUnit 5 change the imports to `org.junit.jupiter.api.Test` and `org.junit.jupiter.api.Assertions.assertTrue`, whose arguments come in the other order: `assertTrue(condition, message)`. A project already using Konsist or ArchUnit writes the rules there instead.
- **Run**: `./gradlew :app:testDebugUnitTest --tests 'fitness.*'`, and as part of the normal unit-test task in CI. Instrumented tests (`src/androidTest`) cannot read the sources; keep the rules in `src/test`.
- **Build graph first**: a module that does not declare a dependency cannot import it, and Gradle rejects cycles between projects. Write a test for what the graph cannot express: a package inside one module, a symbol, a count, a ratchet, or a rule over the build files themselves (the template's `featuresDoNotDependOnFeatures`).

## Refactor guards

- **Gradle**: after adding or moving modules, update `settings.gradle(.kts)` and the build files, then run `./gradlew help` before building, so configuration errors surface alone.
- **Room schema**: keep table and column names stable unless the plan includes a `Migration` or `@AutoMigration` and the schema export (`room.schemaLocation`) is updated. Renaming an `@Entity` class renames its table when `tableName` is not set.
- **Names stored outside the code**: WorkManager persists worker class names (renaming or moving a `Worker` breaks enqueued work); `AndroidManifest.xml` names activities, services, receivers and providers by class; R8/ProGuard keep rules, Gson/Moshi reflective adapters, `Parcelable`/`Serializable` saved state and deep links name packages. Move these with their references updated, or keep their names.
- **DI**: a moved `@Module` / `@InstallIn` must still be on the app's classpath; update `@TestInstallIn` replacements with it.
- **Threading**: a step that only works with new `runBlocking`, `GlobalScope` or `allowMainThreadQueries()` is a seam in the wrong place: stop and revisit the plan.
- **Visibility**: the new module exposes only its interface: `internal` inside, `implementation(...)` by default, `api(...)` only when the dependency's types appear in the interface.
- **Variants and lint**: build every variant and flavor that compiles the touched code, run `lint` when the project has a lint baseline, and say which instrumented tests were not run.

## Scenarios

- *Availability*: Android kills the process while the user is mid-form → the form returns with its input · zero fields lost.
- *Performance*: the user cold-starts the app → first frame drawn · under 500 ms on the low-end reference device; no disk or network I/O on the main thread at startup (StrictMode clean).

## Migrations

| Migration | Old side (ERE) | New side (ERE) |
|---|---|---|
| Java → Kotlin | count `*.java` files | count `*.kt` files (`git ls-tree -r --name-only $sha`) |
| XML views → Compose | `setContentView\|inflate\(\|ViewBinding` | `@Composable` |
| LiveData → Flow | `LiveData<` | `StateFlow<\|SharedFlow<` |
| RxJava → coroutines | `io\.reactivex` | `suspend fun\|kotlinx\.coroutines` |
| AsyncTask / Executors → coroutines | `AsyncTask\|Executors\.new` | `viewModelScope\|lifecycleScope\|withContext` |
| ORMLite / SQLiteOpenHelper → Room | `com\.j256\.ormlite\|SQLiteOpenHelper` | `@Dao\b\|RoomDatabase` |
| Dagger / Koin / manual → Hilt | `@Component\b\|org\.koin` | `@HiltAndroidApp\|@AndroidEntryPoint\|@HiltViewModel` |

In these cells `\|` is a plain `|` escaped for the table: drop the backslash in the probe.

## Patterns

Idioms that fill MAP.md's pattern roles on Android:

- **State / Reducer**: `sealed interface UiState` or a data class state in a `StateFlow`, updated through `update { }` or a `reduce` function; MVI libraries (Orbit, Mavericks) fill the role too.
- **Observer**: `Flow` / `StateFlow` / `LiveData` collected by screens; count the project's subjects, not the library.
- **Command**: project job types run by a worker or queue; a `Worker` subclass alone is a framework role.
- **DI container**: Hilt `@Module` with `@Provides` (Factory) and `@Binds` (port to adapter). Record it as an idiom, not a pattern card, unless a module's providers carry the point.
- **Decorator / Chain**: OkHttp `Interceptor` implementations in the project.
- Framework roles that do not count alone: `RecyclerView.Adapter`, Retrofit interfaces (generated proxies), `Room.databaseBuilder`.

```bash
# Bases with two or more subclasses (Template Method, Command, Strategy leads); counts declarations, not files
grep -rnoE '(abstract|open|sealed) (class|interface) [A-Z][A-Za-z0-9]*' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | awk '{print $NF}' | sort -u | while read b; do
  n=$(grep -rnE "(\b(class|object)( [A-Za-z0-9_]+)?(<[^>]*>)?[^({:=]*(\([^)]*\))?|^[[:space:]]*\)[[:space:]]+)[[:space:]]*:[^{=]*\b$b\b|(extends|implements) [^{]*\b$b\b" "${INC[@]}" . | cut -d: -f1 | grep -vE "$SKIP" | grep -v '/src/test' | wc -l); [ "$n" -ge 2 ] && echo "$b subclasses=$n"; done | sort -t '=' -k2 -rn | head -20
grep -rlE 'Interceptor\b' "${INC[@]}" . | grep -vE "$SKIP" | head
grep -rnE '^\s*(internal |private )?object [A-Z]|fun getInstance\(|static \w+ getInstance\(' "${INC[@]}" . | grep -vE "^[^:]*$SKIP" | wc -l
```
