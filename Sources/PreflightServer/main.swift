// Owner: Lead. The MCP server: makes each check available to Claude as a tool.
//
// Never use print() here. Claude reads this program's standard output, so any
// extra text breaks the connection. Use log(_:) instead.
import Foundation
import MCP
import PreflightCore

func log(_ message: String) {
    FileHandle.standardError.write(Data("app-preflight: \(message)\n".utf8))
}

struct ProjectArguments: Decodable, Sendable {
    let projectPath: String
}

func tool(_ name: String, _ description: String) -> Tool {
    Tool(
        name: name,
        description: description,
        inputSchema: [
            "type": "object",
            "properties": [
                "projectPath": [
                    "type": "string",
                    "description": "Full path to the folder that contains the .xcodeproj file",
                ]
            ],
            "required": ["projectPath"],
        ],
        annotations: [.readOnly, .closedWorld]
    )
}

let server = Server(name: "app-preflight", version: "0.1.0")

await server.addTool(
    tool("scan_project", "Shows what was found in an iOS project: settings, privacy manifests, icons and source files. Does not look for problems."),
    arguments: ProjectArguments.self, output: ProjectInfo.self
) { arguments, _ in
    try ProjectScanner.scan(path: arguments.projectPath)
}

await server.addTool(
    tool("run_preflight", "Runs every check on an iOS project and returns likely App Store problems, each with a fix. Use this to answer whether an app is ready to submit. Tell the user about anything in notCheckedYet and notes."),
    arguments: ProjectArguments.self, output: Report.self
) { arguments, _ in
    Preflight.report(on: try ProjectScanner.scan(path: arguments.projectPath))
}

let singleChecks: [(tool: Tool, check: any PreflightCheck.Type)] = [
    (tool("check_privacy_manifest", "Checks only the privacy manifest of an iOS project."), PrivacyManifestCheck.self),
    (tool("check_app_config", "Checks only the icon, version, bundle ID and settings of an iOS project."), AppConfigCheck.self),
    (tool("check_permissions", "Checks only the camera, location and photo permission text of an iOS project."), PermissionsCheck.self),
]
for (tool, check) in singleChecks {
    await server.addTool(tool, arguments: ProjectArguments.self, output: Report.self) { arguments, _ in
        Preflight.report(on: try ProjectScanner.scan(path: arguments.projectPath), checks: [check])
    }
}

do {
    try await server.start(transport: StdioTransport())
    log("ready")
    try await server.waitUntilFinished()
} catch {
    log("stopped: \(error)")
    exit(1)
}
