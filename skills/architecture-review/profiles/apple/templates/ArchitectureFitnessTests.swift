import Testing

/// Architecture fitness functions. Each test enforces one ADR; its doc comment names it.
@Suite("Architecture fitness", .enabled(if: SourceTree.isAvailable, "repository sources are not readable from this test host"))
struct ArchitectureFitnessTests {

    /// ADR-0001: Core depends on Foundation only (no UI, persistence or networking SDKs).
    @Test func coreImportsOnlyAllowedModules() throws {
        let allowed: Set<String> = ["Foundation"]
        let violations = try SourceTree.files(under: "Sources/Core").flatMap { file in
            file.imports.subtracting(allowed).sorted().map { "\(file.path): import \($0)" }
        }
        #expect(violations.isEmpty, "imports outside the allowlist:\n\(violations.joined(separator: "\n"))")
    }

    /// ADR-0002: only the persistence module names ModelContext.
    @Test func modelContextConfinedToPersistence() throws {
        let violations = try SourceTree.files(under: "Sources")
            .filter { !$0.path.hasPrefix("Sources/Persistence/") && $0.identifiers.contains("ModelContext") }
            .map(\.path)
        #expect(violations.isEmpty, "ModelContext outside Persistence:\n\(violations.joined(separator: "\n"))")
    }

    /// ADR-0003 (ratchet): no platform conditionals in shared code. The baseline lists
    /// known violations and may only shrink.
    @Test func platformConditionalsRatchet() throws {
        let baseline: Set<String> = [
            "Sources/Legacy/Old.swift",
        ]
        let current = Set(try SourceTree.files(under: "Sources").filter(\.hasPlatformConditional).map(\.path))
        #expect(current.subtracting(baseline).isEmpty, "new violations: \(current.subtracting(baseline).sorted())")
        #expect(baseline.subtracting(current).isEmpty, "fixed, remove from baseline: \(baseline.subtracting(current).sorted())")
    }

    /// ADR-0004: Core's interface stays small (depth guard).
    @Test func coreInterfaceBudget() throws {
        let budget = 5
        let count = try SourceTree.files(under: "Sources/Core").reduce(0) { $0 + $1.exportedDeclarationCount }
        #expect(count <= budget, "Core exports \(count) declarations; budget is \(budget)")
    }
}
