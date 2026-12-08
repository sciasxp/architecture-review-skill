package fitness

import org.junit.Assert.assertTrue
import org.junit.Test

/** Architecture fitness functions. Each test enforces one ADR; its KDoc names it. */
class ArchitectureFitnessTest {

    /** ADR-0001: the domain module imports only Kotlin, coroutines, javax.inject and itself (no android.*, androidx.*, Room, Retrofit). */
    @Test
    fun domainImportsOnlyAllowedPackages() {
        val allowed = listOf("kotlin.", "kotlinx.coroutines.", "javax.inject.", "com.example.domain.")
        val violations = SourceTree.files("core/domain/src/main").flatMap { file ->
            file.imports
                .filter { imp -> allowed.none { prefix -> imp.startsWith(prefix) } }
                .sorted()
                .map { imp -> "${file.path}: import $imp" }
        }
        assertTrue("imports outside the allowlist:\n${violations.joinToString("\n")}", violations.isEmpty())
    }

    /** ADR-0002: only the database module names RoomDatabase. */
    @Test
    fun roomDatabaseConfinedToDatabaseModule() {
        val violations = SourceTree.files("")
            .filter { !it.path.startsWith("core/database/") && "/src/test/" !in it.path && "RoomDatabase" in it.identifiers }
            .map { it.path }
        assertTrue("RoomDatabase outside core/database:\n${violations.joinToString("\n")}", violations.isEmpty())
    }

    /** ADR-0003 (ratchet): no GlobalScope. The baseline lists known violations and may only shrink. */
    @Test
    fun globalScopeRatchet() {
        val baseline = setOf(
            "app/src/main/kotlin/com/example/legacy/OldSync.kt",
        )
        val current = SourceTree.files("").filter { "GlobalScope" in it.identifiers && "/src/test/" !in it.path }.map { it.path }.toSet()
        assertTrue("new violations: ${(current - baseline).sorted()}", (current - baseline).isEmpty())
        assertTrue("fixed, remove from baseline: ${(baseline - current).sorted()}", (baseline - current).isEmpty())
    }

    /** ADR-0004: the domain module's interface stays small (depth guard). */
    @Test
    fun domainInterfaceBudget() {
        val budget = 12
        val count = SourceTree.files("core/domain/src/main").sumOf { it.exportedDeclarationCount }
        assertTrue("core/domain exports $count top-level declarations; budget is $budget", count <= budget)
    }

    /** ADR-0005: feature modules never depend on each other; they meet in :app. */
    @Test
    fun featuresDoNotDependOnFeatures() {
        val featureDependency = Regex("""project\((?:path:\s*)?['"]:features?:|projects\.features?\.""")
        val violations = SourceTree.files("feature", setOf("kts", "gradle"))
            .filter { it.path.endsWith("build.gradle.kts") || it.path.endsWith("build.gradle") }
            .filter { featureDependency.containsMatchIn(it.text) }
            .map { it.path }
        assertTrue("feature modules depending on features:\n${violations.joinToString("\n")}", violations.isEmpty())
    }
}
