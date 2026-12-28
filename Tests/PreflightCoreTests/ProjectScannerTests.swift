import Testing

@testable import PreflightCore

/// Owner: Lead.
@Suite struct ProjectScannerTests {
    @Test func combinesInfoPlistAndProjectSettings() throws {
        let project = try ProjectScanner.scan(path: sampleAppPath)
        #expect(project.appName == "SnapNote")
        // From Info.plist, with its $(...) variable filled in.
        #expect(project.settings["CFBundleIdentifier"] == .string("com.example.SnapNote"))
        #expect(project.settings["CFBundleName"] == .string("SnapNote"))
        #expect(project.settings["NSAppTransportSecurity"] == .dictionary(["NSAllowsArbitraryLoads": .bool(true)]))
        // From project.pbxproj.
        #expect(project.settings["CFBundleShortVersionString"] == .string("1.0-beta"))
        #expect(project.settings["NSLocationWhenInUseUsageDescription"] == .string("We need this"))
        #expect(project.source(of: "NSLocationWhenInUseUsageDescription") == "SnapNote.xcodeproj/project.pbxproj")
        #expect(project.source(of: "CFBundleName") == "SnapNote/Info.plist")
        #expect(project.appIcons == ["SnapNote/Assets.xcassets/AppIcon.appiconset"])
        #expect(project.sourceFiles.count == 3)
        #expect(project.notes.isEmpty)
    }

    @Test func acceptsThePathOfTheXcodeProjectItself() throws {
        #expect(try ProjectScanner.scan(path: sampleAppPath + "/SnapNote.xcodeproj").appName == "SnapNote")
    }

    @Test func ignoresDependenciesAndTests() throws {
        let path = try makeFolder([
            "Info.plist": "<plist version=\"1.0\"><dict><key>A</key><true/><key>B</key><integer>1</integer></dict></plist>",
            "App.swift": "", "Pods/Lib/Lib.swift": "", "Pods/Lib/PrivacyInfo.xcprivacy": "", "AppTests/T.swift": "",
        ])
        let project = try ProjectScanner.scan(path: path)
        #expect(project.sourceFiles == ["App.swift"])
        #expect(project.privacyManifests.isEmpty)
        #expect(project.settings == ["A": .bool(true), "B": .number(1)])
        #expect(project.notes.count == 1)
    }

    @Test func explainsWhatIsWrongWithThePath() throws {
        #expect(throws: ScanError.folderNotFound("/no/such/folder")) {
            try ProjectScanner.scan(path: "/no/such/folder")
        }
        let path = try makeFolder(["readme.txt": "hello"])
        #expect(throws: ScanError.noAppProject(path)) { try ProjectScanner.scan(path: path) }
    }

    @Test func findsCodeButNotComments() throws {
        let project = try makeProject(files: ["A.swift": "// useCamera()\nlet x = 1\nuseCamera()\n"])
        #expect(project.firstUse(of: ["useCamera"]) == "A.swift:3")
        #expect(project.firstUse(of: ["useMicrophone"]) == nil)
    }

    @Test func reportPutsErrorsFirstAndListsUnfinishedRules() throws {
        let report = Preflight.report(on: try ProjectScanner.scan(path: sampleAppPath))
        #expect(report.findings.first?.severity == .error)
        #expect(report.findings.last?.severity == .warning)
        #expect(Set(report.findings.map(\.check)) == ["privacy_manifest", "app_config", "permissions"])
        let unfinished = PrivacyManifestCheck.notCheckedYet + AppConfigCheck.notCheckedYet + PermissionsCheck.notCheckedYet
        #expect(report.notCheckedYet.count == unfinished.count)
    }
}
