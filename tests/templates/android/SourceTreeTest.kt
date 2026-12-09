package fitness

import java.io.File
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.JUnitCore
import org.junit.runner.Request

// Unit tests for the android profile's templates. CI compiles this file with them and runs
// `JUnitCore fitness.SourceTreeTest`; the template's own rules are not run (their folders are examples).
class SourceTreeTest {

    @Test
    fun importsReadStarStaticAndBacktickedImports() {
        val file = SourceTree.SourceFile("A.kt", """
            import androidx.room.Entity
            import java.util.*
            import static org.junit.Assert.assertTrue
            import foo.`fun`.Bar as Baz
            // import commented.Out is still read: a rule fails rather than misses
            val important = 1
        """.trimIndent())
        assertEquals(setOf("androidx.room.Entity", "java.util", "org.junit.Assert.assertTrue", "foo.fun.Bar"), file.imports)
    }

    @Test
    fun exportedDeclarationsCountTopLevelPublicOnly() {
        val file = SourceTree.SourceFile("A.kt", """
            class A
            private class B
            internal fun c() = 1
            data class D(val x: Int)
            fun interface E { fun f() }
            operator fun D.plus(o: D) = o
            expect class F
            lateinit var g: String
            sealed interface H
                fun member() {}
        """.trimIndent())
        assertEquals(7, file.exportedDeclarationCount)
    }

    /** Runs the template's feature rule on a throwaway repo; the only test here that reads files. */
    @Test
    fun featureRuleAllowsOwnApiImplPairAndFlagsOtherFeatures() {
        val repo = Files.createTempDirectory("fitness").toFile()
        File(repo, ".git").mkdir()
        fun gradle(path: String, text: String) = File(repo, path).apply { parentFile.mkdirs(); writeText(text) }
        gradle("feature/foo/api/build.gradle.kts", """dependencies { implementation(project(":feature:foo:impl")) }""")
        gradle("feature/foo-bar/build.gradle.kts", """dependencies { implementation(projects.feature.fooBar.api) }""")
        gradle("feature/bar/build.gradle.kts", """
            dependencies {
                implementation(projects.feature.foo.api)
                implementation(project(path: ":features:baz"))
            }
        """.trimIndent())
        System.setProperty("user.dir", repo.path)   // SourceTree.root is read once, here

        val result = JUnitCore().run(Request.method(ArchitectureFitnessTest::class.java, "featuresDoNotDependOnFeatures"))
        assertEquals(1, result.failureCount)
        val message = result.failures.single().message
        assertTrue(message, "feature/bar/build.gradle.kts: depends on feature foo" in message)
        assertTrue(message, "feature/bar/build.gradle.kts: depends on feature baz" in message)
        assertFalse(message, "feature/foo/" in message)
        assertFalse(message, "feature/foo-bar/" in message)
    }
}
