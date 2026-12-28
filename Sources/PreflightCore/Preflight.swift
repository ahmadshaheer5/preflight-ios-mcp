/// What every check looks like. Each team member fills in one of these.
public protocol PreflightCheck: Sendable {
    /// Short name used in `Finding.check`.
    static var name: String { get }
    /// Rules still to be written. They are listed in the report, so a half-built
    /// check never looks like a clean result. Delete a line when its rule works.
    static var notCheckedYet: [String] { get }
    static func run(on project: ProjectInfo) -> [Finding]
}

public struct Report: Codable, Equatable, Sendable {
    public var app: String
    public var summary: String
    /// Errors first, then warnings.
    public var findings: [Finding]
    /// Rules that did not run, because they are not written yet.
    public var notCheckedYet: [String]
    /// Parts of the project that could not be read.
    public var notes: [String]
}

/// Owner: Lead. Runs checks and combines their results into one report.
public enum Preflight {
    public static let allChecks: [any PreflightCheck.Type] = [
        PrivacyManifestCheck.self,
        AppConfigCheck.self,
        PermissionsCheck.self,
    ]

    public static func report(on project: ProjectInfo, checks: [any PreflightCheck.Type] = allChecks) -> Report {
        let findings = checks.flatMap { $0.run(on: project) }
        let errors = findings.filter { $0.severity == .error }
        let warnings = findings.filter { $0.severity == .warning }
        return Report(
            app: project.appName,
            summary: findings.isEmpty
                ? "No likely problems found by the rules that ran. This does not guarantee App Store approval."
                : "Likely problems found: \(errors.count) error(s), \(warnings.count) warning(s).",
            findings: errors + warnings,
            notCheckedYet: checks.flatMap { check in check.notCheckedYet.map { "\(check.name): \($0)" } },
            notes: project.notes
        )
    }
}
