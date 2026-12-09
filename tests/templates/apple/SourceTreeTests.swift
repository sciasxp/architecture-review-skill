import Foundation
import Testing

// Unit tests for the apple profile's SourceTree template. CI copies this file next to the
// template into a throwaway package (a git repo) and runs `swift test --filter SourceTreeTests`.
struct SourceTreeTests {
    @Test func importsReadAttributesAccessLevelsAndKinds() {
        let file = SourceTree.File(path: "A.swift", text: """
            @testable import Foo
            public import Bar
            import struct Baz.Qux
            @preconcurrency import Sendy
            // import Commented
            let important = 1
            """)
        #expect(file.imports == ["Foo", "Bar", "Baz", "Sendy"])
    }

    @Test func exportedDeclarationsSkipAttributesAndModifiers() {
        let file = SourceTree.File(path: "A.swift", text: """
            @MainActor public final class A {}
            final public struct B {}
            @available(iOS 17, *) public func c() {}
            nonisolated public var d = 1
            public private(set) var e = 0
            package enum F {}
            public import Foundation
            internal struct G {}
            func h() {}
            """)
        #expect(file.exportedDeclarationCount == 6)
    }

    @Test(arguments: ["#if os(iOS)", "#if !os(macOS)", "#if DEBUG && os(iOS)", "  #elseif canImport(UIKit)", "#if targetEnvironment(simulator)"])
    func platformConditionals(line: String) {
        #expect(SourceTree.File(path: "A.swift", text: "\(line)\n#endif").hasPlatformConditional)
    }

    @Test func otherConditionalsAreNotPlatform() {
        #expect(!SourceTree.File(path: "A.swift", text: "#if DEBUG\nlet os = 1 // os(\n#endif").hasPlatformConditional)
    }

    @Test func filesFromTheRepoRootAndMissingFoldersFail() throws {
        #expect(SourceTree.isAvailable)
        let paths = try SourceTree.files(under: "Tests").map(\.path)
        #expect(paths.contains("Tests/FitnessTests/SourceTree.swift"))
        #expect(paths == paths.sorted())
        #expect(throws: SourceTree.MissingDirectory.self) { try SourceTree.files(under: "NoSuchFolder") }
    }

    /// CI runs this once more with SOURCE_TREE_ROOT set to a folder the #filePath walk would not find.
    @Test func rootComesFromTheEnvironmentWhenSet() {
        guard let path = ProcessInfo.processInfo.environment["SOURCE_TREE_ROOT"] else { return }
        #expect(SourceTree.root == URL(filePath: path, directoryHint: .isDirectory).resolvingSymlinksInPath())
    }

    @Test func hiddenFoldersAreSkipped() throws {
        let root = try #require(SourceTree.root)
        let hidden = root.appending(path: "Tests/.build/checkouts/Dep")
        try FileManager.default.createDirectory(at: hidden, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root.appending(path: "Tests/.build")) }
        try "public struct Dep {}".write(to: hidden.appending(path: "Dep.swift"), atomically: true, encoding: .utf8)
        #expect(try SourceTree.files(under: "Tests").allSatisfy { !$0.path.contains("/.build/") })
    }
}
