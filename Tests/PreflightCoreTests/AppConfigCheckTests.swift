import Testing

@testable import PreflightCore

/// Owner: Member 2. Delete `.disabled(...)` from a test when you start on its rule.
@Suite struct AppConfigCheckTests {
    /// Runs the check on a correct app, after `settings` and `files` replace parts of it.
    func check(settings: [String: SettingValue] = [:], files: [String: String] = [:]) throws -> [Finding] {
        let goodSettings: [String: SettingValue] = [
            "ITSAppUsesNonExemptEncryption": .bool(false),
            "CFBundleShortVersionString": .string("1.2.0"),
            "CFBundleVersion": .string("7"),
            "CFBundleIdentifier": .string("com.acme.notes"),
        ]
        let goodFiles = ["AppIcon.appiconset/Contents.json": #"{"images":[{"filename":"icon.png","size":"1024x1024"}]}"#]
        return AppConfigCheck.run(on: try makeProject(
            settings: goodSettings.merging(settings) { $1 }, files: goodFiles.merging(files) { $1 }))
    }

    @Test func acceptsCorrectApp() throws {
        #expect(try check(files: ["A.swift": "// TODO: tidy up\nText(\"Hello\")"]).isEmpty)
    }

    @Test func reportsMissingEncryptionSetting() throws {
        #expect(AppConfigCheck.run(on: try makeProject()).mention("encryption"))
    }

    @Test(.disabled("TODO: version and build number"), arguments: ["", "1.0-beta", "1.2.3.4"])
    func reportsBadVersion(version: String) throws {
        #expect(try check(settings: ["CFBundleShortVersionString": .string(version)]).map(\.severity) == [.error])
    }

    @Test(.disabled("TODO: placeholder bundle ID"))
    func reportsPlaceholderBundleID() throws {
        #expect(try check(settings: ["CFBundleIdentifier": .string("com.example.app")]).mention("bundle ID"))
    }

    @Test(.disabled("TODO: app icon"))
    func reportsMissingIconImage() throws {
        #expect(try check(files: ["AppIcon.appiconset/Contents.json": #"{"images":[{"size":"1024x1024"}]}"#]).mention("icon"))
    }

    @Test(.disabled("TODO: network security"))
    func reportsInsecureConnections() throws {
        let findings = try check(settings: ["NSAppTransportSecurity": .dictionary(["NSAllowsArbitraryLoads": .bool(true)])])
        #expect(findings.map(\.severity) == [.warning])
    }

    @Test(.disabled("TODO: leftover text"))
    func reportsLeftoverText() throws {
        #expect(try check(files: ["A.swift": "Text(\"Lorem ipsum dolor\")"]).map(\.file) == ["A.swift:1"])
    }
}
