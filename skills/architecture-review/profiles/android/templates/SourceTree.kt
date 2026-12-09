package fitness

import java.io.File

/**
 * Read-only access to the repository's Kotlin and Java sources from a JVM unit test, for
 * architecture fitness functions. Runs under `./gradlew test` (Gradle sets the working
 * directory to the module); instrumented tests on a device have no sources to read.
 */
object SourceTree {
    /** [path] is relative to the repository root, e.g. "core/domain/src/main/kotlin/Order.kt". */
    data class SourceFile(val path: String, val text: String)

    class MissingDirectory(path: String) :
        IllegalStateException("fitness rule points at a directory that does not exist: $path")

    /** Repository root: the nearest ancestor of the working directory that holds `.git`. */
    val root: File? by lazy {
        generateSequence(File(System.getProperty("user.dir")).canonicalFile) { it.parentFile }
            .firstOrNull { File(it, ".git").exists() }
    }

    /**
     * Every file with one of [extensions] under [directory] (relative to the root; "" for the
     * whole repo), sorted by path. `build/` and dot folders are skipped. Throws when the
     * directory is missing, so a renamed folder fails the rule loudly instead of passing it
     * with zero files.
     */
    fun files(directory: String, extensions: Set<String> = setOf("kt", "java")): List<SourceFile> {
        val root = checkNotNull(root) { "no .git above ${System.getProperty("user.dir")}" }
        val base = File(root, directory)
        if (!base.isDirectory) throw MissingDirectory(directory)
        return base.walkTopDown()
            .onEnter { it == base || (it.name != "build" && !it.name.startsWith(".")) }
            .filter { it.isFile && it.extension in extensions }
            .map { SourceFile(it.relativeTo(root).invariantSeparatorsPath, it.readText()) }
            .sortedBy { it.path }
            .toList()
    }
}

private val importLine = Regex("""^\s*import\s+(?:static\s+)?([\w.`]+)""", RegexOption.MULTILINE)
private val identifierToken = Regex("""[A-Za-z_][A-Za-z0-9_]*""")
private val exportedTopLevel = Regex(
    """^(?:(?:public|open|abstract|sealed|data|enum|annotation|inline|value|const|suspend|final|fun|operator|infix|tailrec|external|expect|actual|lateinit)\s+)*""" +
        """(?:class|interface|object|fun|val|var|typealias|record)\b""",
    RegexOption.MULTILINE,
)

/** Fully qualified imports: `androidx.room.Entity`; a star import `java.util.*` becomes `java.util`. */
val SourceTree.SourceFile.imports: Set<String>
    get() = importLine.findAll(text).map { it.groupValues[1].replace("`", "").trimEnd('.') }.toSet()

/** Every identifier-like token, comments and strings included (an over-approximation: a rule fails rather than misses). */
val SourceTree.SourceFile.identifiers: Set<String>
    get() = identifierToken.findAll(text).map { it.value }.toSet()

/**
 * Top-level declarations visible outside the module: unindented declarations not marked
 * `private` or `internal`. Kotlin is public by default, so this counts what the module exports
 * unless it narrows it. Members, declarations annotated on the same line and Java package-private
 * classes are not told apart: use it as a budget, not a census.
 */
val SourceTree.SourceFile.exportedDeclarationCount: Int
    get() = exportedTopLevel.findAll(text).count()
