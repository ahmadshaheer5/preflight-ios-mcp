/// The shared result format. Every check returns a list of these.
/// Agree with the whole team before changing it.
public struct Finding: Codable, Equatable, Sendable {
    public enum Severity: String, Codable, Sendable {
        /// Likely to cause a rejection or a failed upload.
        case error
        /// Worth fixing, but unlikely to block a release by itself.
        case warning
    }

    public var severity: Severity
    /// Which check found it, such as "privacy_manifest".
    public var check: String
    /// Path inside the project, with a line number when known ("Views/Camera.swift:12").
    public var file: String
    public var problem: String
    public var fix: String

    public init(severity: Severity, check: String, file: String, problem: String, fix: String) {
        self.severity = severity
        self.check = check
        self.file = file
        self.problem = problem
        self.fix = fix
    }
}
