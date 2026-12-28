import Foundation

/// Everything the checks need to know about an iOS project.
/// `ProjectScanner` fills this in. All paths are relative to `rootPath`.
public struct ProjectInfo: Encodable, Sendable {
    public var rootPath: String
    /// The app target that was scanned, such as "SnapNote".
    public var appName: String
    /// Info.plist keys and values, merged from the Info.plist file and the
    /// INFOPLIST_KEY_ settings in the Xcode project. Look here first.
    public var settings: [String: SettingValue]
    /// Which file each setting came from. Use `source(of:)` to read it.
    public var settingSources: [String: String]
    /// The app target's Release build settings.
    public var buildSettings: [String: String]
    /// PrivacyInfo.xcprivacy files. Dependencies such as Pods are not included.
    public var privacyManifests: [String]
    /// AppIcon.appiconset and AppIcon.icon folders.
    public var appIcons: [String]
    /// Swift and Objective-C files, without tests and dependencies.
    public var sourceFiles: [String]
    /// Things the scanner could not read. They are shown in the report.
    public var notes: [String]

    public init(
        rootPath: String, appName: String = "App",
        settings: [String: SettingValue] = [:], settingSources: [String: String] = [:],
        buildSettings: [String: String] = [:], privacyManifests: [String] = [],
        appIcons: [String] = [], sourceFiles: [String] = [], notes: [String] = []
    ) {
        self.rootPath = rootPath
        self.appName = appName
        self.settings = settings
        self.settingSources = settingSources
        self.buildSettings = buildSettings
        self.privacyManifests = privacyManifests
        self.appIcons = appIcons
        self.sourceFiles = sourceFiles
        self.notes = notes
    }

    /// The file to point at when reporting a problem with a setting.
    public func source(of key: String) -> String {
        settingSources[key] ?? "Info.plist"
    }

    public func data(of path: String) -> Data? {
        FileManager.default.contents(atPath: rootPath + "/" + path)
    }

    public func text(of path: String) -> String? {
        data(of: path).map { String(decoding: $0, as: UTF8.self) }
    }

    /// Finds the first line of app code that contains any of `words`, skipping `//` comment lines.
    /// Returns a location such as "Views/Camera.swift:12".
    public func firstUse(of words: [String]) -> String? {
        for path in sourceFiles {
            guard let text = text(of: path) else { continue }
            for (index, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                if line.drop(while: \.isWhitespace).hasPrefix("//") { continue }
                if words.contains(where: { line.contains($0) }) { return "\(path):\(index + 1)" }
            }
        }
        return nil
    }
}
