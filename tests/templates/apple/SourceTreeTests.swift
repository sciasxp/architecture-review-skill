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

    @Test func platformConditionals() {
        #expect(SourceTree.File(path: "A.swift", text: "#if os(iOS)\n#endif").hasPlatformConditional)
        #expect(!SourceTree.File(path: "A.swift", text: "let os = 1").hasPlatformConditional)
    }

    @Test func filesFromTheRepoRootAndMissingFoldersFail() throws {
        #expect(SourceTree.isAvailable)
        let paths = try SourceTree.files(under: "Tests").map(\.path)
        #expect(paths.contains("Tests/FitnessTests/SourceTree.swift"))
        #expect(paths == paths.sorted())
        #expect(throws: SourceTree.MissingDirectory.self) { try SourceTree.files(under: "NoSuchFolder") }
    }
}
