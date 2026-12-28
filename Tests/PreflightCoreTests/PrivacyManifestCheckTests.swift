import Testing

@testable import PreflightCore

/// Owner: Member 1. Delete `.disabled(...)` from a test when you start on its rule.
@Suite struct PrivacyManifestCheckTests {
    let manifest = """
        <plist version="1.0"><dict><key>NSPrivacyAccessedAPITypes</key><array><dict>
        <key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
        <key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array>
        </dict></array></dict></plist>
        """

    @Test func reportsMissingManifest() throws {
        #expect(PrivacyManifestCheck.run(on: try makeProject()).mention("no privacy manifest"))
    }

    @Test func acceptsDeclaredAPI() throws {
        let project = try makeProject(files: [
            "PrivacyInfo.xcprivacy": manifest, "A.swift": "UserDefaults.standard.set(1, forKey: \"a\")",
        ])
        #expect(PrivacyManifestCheck.run(on: project).isEmpty)
    }

    @Test(.disabled("TODO: unreadable manifest"))
    func reportsUnreadableManifest() throws {
        let findings = PrivacyManifestCheck.run(on: try makeProject(files: ["PrivacyInfo.xcprivacy": "not a plist"]))
        #expect(findings.map(\.severity) == [.error])
    }

    @Test(.disabled("TODO: restricted API not declared"))
    func reportsUndeclaredAPI() throws {
        let project = try makeProject(files: [
            "PrivacyInfo.xcprivacy": manifest, "A.swift": "let t = ProcessInfo.processInfo.systemUptime",
        ])
        let findings = PrivacyManifestCheck.run(on: project)
        #expect(findings.map(\.severity) == [.error])
        #expect(findings.first?.file == "A.swift:1")
    }
}
