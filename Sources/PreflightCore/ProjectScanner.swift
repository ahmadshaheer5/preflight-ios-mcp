import Foundation

public enum ScanError: LocalizedError, Equatable {
    case folderNotFound(String)
    case noAppProject(String)

    public var errorDescription: String? {
        switch self {
        case .folderNotFound(let path):
            "There is no folder at \(path). Pass the full path to the iOS project folder."
        case .noAppProject(let path):
            "No iOS app was found in \(path). Pass the folder that contains the .xcodeproj file."
        }
    }
}

/// Owner: Lead. Turns a project folder into a `ProjectInfo` for the checks.
public enum ProjectScanner {
    /// Folders that hold dependencies, build output or tests rather than the app's own code.
    static let skippedFolders: Set<String> = [
        "Pods", "Carthage", "DerivedData", "build", "node_modules", "SourcePackages", "vendor",
    ]

    public static func scan(path: String) throws -> ProjectInfo {
        var root = URL(fileURLWithPath: (path as NSString).expandingTildeInPath).standardizedFileURL
        if ["xcodeproj", "xcworkspace"].contains(root.pathExtension) { root.deleteLastPathComponent() }
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: root.path, isDirectory: &isFolder), isFolder.boolValue else {
            throw ScanError.folderNotFound(root.path)
        }

        let paths = listPaths(in: root.path)
        var info = ProjectInfo(rootPath: root.path)
        info.privacyManifests = paths.filter { $0.hasSuffix(".xcprivacy") }
        info.appIcons = paths.filter { $0.hasSuffix("AppIcon.appiconset") || $0.hasSuffix("AppIcon.icon") }
        info.sourceFiles = paths.filter { path in
            [".swift", ".m", ".mm"].contains { path.hasSuffix($0) } && !path.hasSuffix("Package.swift")
        }

        let projectFile = paths.first { $0.hasSuffix(".xcodeproj") }.map { $0 + "/project.pbxproj" }
        let project = projectFile.flatMap { info.data(of: $0) }.flatMap(XcodeProject.init(pbxproj:))
        if let projectFile, let project {
            info.appName = project.targetName
            info.buildSettings = project.buildSettings
            if !project.otherAppTargets.isEmpty {
                info.notes.append(
                    "Only the target \(project.targetName) was scanned. "
                        + "Other app targets: \(project.otherAppTargets.joined(separator: ", ")).")
            }
            if project.usesConfigFile {
                info.notes.append("Settings in .xcconfig files were not read, so some values may be reported as missing.")
            }
            addInfoPlist(at: infoPlistPath(project: project, projectFile: projectFile), to: &info)
            addGeneratedSettings(from: projectFile, to: &info)
        } else if let plist = paths.first(where: { $0 == "Info.plist" || $0.hasSuffix("/Info.plist") }) {
            info.appName = root.lastPathComponent
            info.notes.append("No readable Xcode project was found, so only \(plist) was used for settings.")
            addInfoPlist(at: plist, to: &info)
        } else {
            throw ScanError.noAppProject(root.path)
        }
        return info
    }

    /// Lists files and folders, nearest first, so the main project wins over nested ones.
    private static func listPaths(in root: String) -> [String] {
        var found: [String] = []
        guard let walker = FileManager.default.enumerator(atPath: root) else { return [] }
        while let path = walker.nextObject() as? String {
            let name = (path as NSString).lastPathComponent
            if name.hasPrefix(".") || skippedFolders.contains(name) || name.hasSuffix("Tests") {
                walker.skipDescendants()
                continue
            }
            found.append(path)
            if name.hasSuffix(".xcodeproj") || name.hasSuffix(".framework") || name.hasSuffix(".xcframework") {
                walker.skipDescendants()
            }
        }
        func depth(_ path: String) -> Int { path.count { $0 == "/" } }
        return found.sorted { (depth($0), $0) < (depth($1), $1) }
    }

    /// INFOPLIST_FILE is written relative to the folder that holds the .xcodeproj.
    private static func infoPlistPath(project: XcodeProject, projectFile: String) -> String? {
        guard let setting = project.buildSettings["INFOPLIST_FILE"], !setting.isEmpty else { return nil }
        var path = XcodeProject.resolve(setting, with: project.buildSettings)
        for prefix in ["$(SRCROOT)/", "$(PROJECT_DIR)/", "${SRCROOT}/"] where path.hasPrefix(prefix) {
            path.removeFirst(prefix.count)
        }
        let folder = projectFile.split(separator: "/").dropLast(2).joined(separator: "/")
        return folder.isEmpty ? path : folder + "/" + path
    }

    private static func addInfoPlist(at path: String?, to info: inout ProjectInfo) {
        guard let path else { return }
        guard
            let data = info.data(of: path),
            let values = try? PropertyListDecoder().decode([String: SettingValue].self, from: data)
        else {
            info.notes.append("\(path) could not be read, so its settings are missing from this report.")
            return
        }
        for (key, value) in values {
            info.settings[key] = value.stringValue.map {
                .string(XcodeProject.resolve($0, with: info.buildSettings))
            } ?? value
            info.settingSources[key] = path
        }
    }

    /// Adds the Info.plist values that newer Xcode projects keep in the project file.
    private static func addGeneratedSettings(from projectFile: String, to info: inout ProjectInfo) {
        guard info.buildSettings["GENERATE_INFOPLIST_FILE"] == "YES" else { return }
        func add(_ key: String, _ text: String) {
            let resolved = SettingValue.string(XcodeProject.resolve(text, with: info.buildSettings))
            info.settings[key] = resolved.boolValue.map(SettingValue.bool) ?? resolved
            info.settingSources[key] = projectFile
        }
        for (key, setting) in [
            ("CFBundleIdentifier", "PRODUCT_BUNDLE_IDENTIFIER"),
            ("CFBundleShortVersionString", "MARKETING_VERSION"),
            ("CFBundleVersion", "CURRENT_PROJECT_VERSION"),
        ] where info.settings[key] == nil {
            if let value = info.buildSettings[setting] { add(key, value) }
        }
        let prefix = "INFOPLIST_KEY_"
        for (key, value) in info.buildSettings where key.hasPrefix(prefix) {
            add(String(key.dropFirst(prefix.count)), value)
        }
    }
}
