import Foundation

/// Read-only access to the repository's Swift sources from a test run, for architecture
/// fitness functions. Works under `swift test` and in iOS Simulator runs (the simulator
/// reads the Mac's filesystem); on a physical device the sources are absent and
/// `isAvailable` is false.
enum SourceTree {
    struct File: Sendable {
        let path: String   // relative to the repository root, e.g. "App/Domain/Order.swift"
        let text: String
    }

    struct MissingDirectory: Error, CustomStringConvertible {
        let path: String
        var description: String { "fitness rule points at a directory that does not exist: \(path)" }
    }

    /// Repository root: `SOURCE_TREE_ROOT` from the environment when set (needed when
    /// `-file-prefix-map` rewrites `#filePath`), else the nearest ancestor of this file that holds `.git`.
    static let root: URL? = {
        if let path = ProcessInfo.processInfo.environment["SOURCE_TREE_ROOT"], !path.isEmpty {
            return URL(filePath: path, directoryHint: .isDirectory).resolvingSymlinksInPath()
        }
        var dir = URL(filePath: #filePath).resolvingSymlinksInPath().deletingLastPathComponent()
        while dir.pathComponents.count > 1 {
            if FileManager.default.fileExists(atPath: dir.appending(path: ".git").path(percentEncoded: false)) {
                return dir
            }
            dir = dir.deletingLastPathComponent()
        }
        return nil
    }()

    static var isAvailable: Bool { root != nil }

    /// Every `.swift` file under `directory` (relative to the root), sorted by path. Hidden
    /// folders (`.build`, `.swiftpm`) are skipped: they hold dependency checkouts and generated code.
    /// Throws when the directory is missing, so a renamed folder fails the rule loudly
    /// instead of passing it with zero files.
    static func files(under directory: String) throws -> [File] {
        guard let root else { return [] }
        let base = root.appending(path: directory)
        guard FileManager.default.fileExists(atPath: base.path(percentEncoded: false)) else {
            throw MissingDirectory(path: directory)
        }
        let rootDepth = root.pathComponents.count
        var files: [File] = []
        let walker = FileManager.default.enumerator(at: base, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        while let url = walker?.nextObject() as? URL {
            guard url.pathExtension == "swift" else { continue }
            let resolved = url.resolvingSymlinksInPath()
            let path = resolved.pathComponents.dropFirst(rootDepth).joined(separator: "/")
            files.append(File(path: path, text: try String(contentsOf: resolved, encoding: .utf8)))
        }
        return files.sorted { $0.path < $1.path }
    }
}

extension SourceTree.File {
    /// Modules this file imports. Understands attributes (`@testable`, `@preconcurrency`),
    /// access-level imports (`public import`) and kind imports (`import struct Foo.Bar`).
    var imports: Set<String> {
        let modifiers: Set<Substring> = ["public", "package", "internal", "fileprivate", "private"]
        let kinds: Set<Substring> = ["struct", "class", "enum", "protocol", "typealias", "func", "let", "var", "actor"]
        var modules: Set<String> = []
        for line in text.split(whereSeparator: \.isNewline) {
            var tokens = line.split(whereSeparator: \.isWhitespace)[...]
            while let first = tokens.first, first.hasPrefix("@") || modifiers.contains(first) {
                tokens = tokens.dropFirst()
            }
            guard tokens.first == "import" else { continue }
            tokens = tokens.dropFirst()
            if let first = tokens.first, kinds.contains(first) { tokens = tokens.dropFirst() }
            if let module = tokens.first?.split(separator: ".").first { modules.insert(String(module)) }
        }
        return modules
    }

    /// Every identifier-like token in the file, comments and strings included
    /// (a deliberate over-approximation: a rule fails rather than misses).
    var identifiers: Set<Substring> {
        Set(text.split { !($0.isLetter || $0.isNumber || $0 == "_") })
    }

    /// Declarations that widen the module's interface beyond its own target: lines whose
    /// leading attributes (`@MainActor`, `@available(iOS 17, *)`) and modifiers include
    /// `public`, `open` or `package`, imports excepted.
    var exportedDeclarationCount: Int {
        let modifiers: Set<Substring> = [
            "public", "open", "package", "internal", "fileprivate", "private", "final", "nonisolated",
            "override", "static", "convenience", "required", "dynamic", "lazy", "mutating", "indirect", "distributed",
        ]
        let exported: Set<Substring> = ["public", "open", "package"]
        return text.split(whereSeparator: \.isNewline).count { line in
            var tokens = line.split(whereSeparator: \.isWhitespace)[...]
            var isExported = false
            var depth = 0   // open parentheses of an attribute's arguments
            while let token = tokens.first {
                if depth > 0 || token.hasPrefix("@") {
                    depth += token.count { $0 == "(" } - token.count { $0 == ")" }
                } else if modifiers.contains(token) {
                    isExported = isExported || exported.contains(token)
                } else {
                    break
                }
                tokens = tokens.dropFirst()
            }
            return isExported && tokens.first != "import"
        }
    }

    /// True when an `#if` or `#elseif` tests the platform: `os(`, `canImport(` or
    /// `targetEnvironment(`, negated or combined (`#if !os(macOS)`, `#if DEBUG && os(iOS)`).
    var hasPlatformConditional: Bool {
        text.split(whereSeparator: \.isNewline).contains { line in
            let trimmed = line.drop { $0.isWhitespace }
            guard trimmed.hasPrefix("#if ") || trimmed.hasPrefix("#elseif ") else { return false }
            return ["os(", "canImport(", "targetEnvironment("].contains { trimmed.contains($0) }
        }
    }
}
