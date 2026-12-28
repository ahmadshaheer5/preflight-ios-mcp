import Foundation

@testable import PreflightCore

/// Path to the sample app with planted mistakes.
let sampleAppPath = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("SampleApp").path

/// Writes `files` to a new temporary folder and returns its path.
func makeFolder(_ files: [String: String]) throws -> String {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("preflight-\(UUID().uuidString)")
    for (path, text) in files {
        let url = root.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }
    return root.standardizedFileURL.path
}

/// Makes a small project for testing one rule, without needing Xcode files.
/// Files ending in .swift, .xcprivacy or inside AppIcon.appiconset are listed automatically.
func makeProject(settings: [String: SettingValue] = [:], files: [String: String] = [:]) throws -> ProjectInfo {
    let paths = files.keys.sorted()
    return ProjectInfo(
        rootPath: try makeFolder(files),
        settings: settings,
        privacyManifests: paths.filter { $0.hasSuffix(".xcprivacy") },
        appIcons: paths.filter { $0.hasSuffix("AppIcon.appiconset/Contents.json") }
            .map { ($0 as NSString).deletingLastPathComponent },
        sourceFiles: paths.filter { $0.hasSuffix(".swift") })
}

extension [Finding] {
    /// True when any problem mentions `text`, ignoring upper and lower case.
    func mention(_ text: String) -> Bool {
        contains { ($0.problem + $0.fix).lowercased().contains(text.lowercased()) }
    }
}
