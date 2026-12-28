# App Preflight

An MCP server that scans an iOS project folder and reports likely App Store problems, each with a fix.
It reads files only. It never changes the project, and it cannot guarantee Apple's approval.

## What you need

- A Mac with **Swift 6.2.3 or later** (run `swift --version`) and macOS 15 or later
- Claude Desktop or Claude Code

## Run it

```sh
swift build          # the first build downloads the MCP SDK and takes a few minutes
swift test
swift build --show-bin-path   # the server is the PreflightServer file in this folder
```

**Claude Code**

```sh
claude mcp add app-preflight -- "$(swift build --show-bin-path)/PreflightServer"
```

**Claude Desktop:** open Settings > Developer > Edit Config, add this with your own path, then restart Claude.

```json
{
  "mcpServers": {
    "app-preflight": { "command": "/full/path/to/PreflightServer" }
  }
}
```

Then ask: *"Is the app in /full/path/to/AppPreflight/SampleApp ready to submit?"*

After changing code, run `swift build` again and restart Claude.

## Tools

Each one takes `projectPath`, the folder that contains the `.xcodeproj`.

| Tool | What it does | Owner |
|---|---|---|
| `scan_project` | Shows the settings and files that were found | Lead |
| `run_preflight` | Runs every check and returns one report | Lead |
| `check_privacy_manifest` | Checks the privacy manifest | Member 1 |
| `check_app_config` | Checks the icon, version, bundle ID and settings | Member 2 |
| `check_permissions` | Checks the camera, location and photo permission text | Member 3 |

## How to work on your check

1. Open your file in `Sources/PreflightCore/Checks/`. One rule already works, and `TODO` comments describe the rest.
2. In the matching test file, delete `.disabled(...)` from the test for the rule you are starting.
3. Write the rule until `swift test` passes.
4. Delete that rule's line from `notCheckedYet`. Until then, the report says the rule did not run.

Useful things on `project`:

| Use | To get |
|---|---|
| `project.settings["CFBundleVersion"]` | A setting, from Info.plist or the Xcode project |
| `project.source(of: "CFBundleVersion")` | The file that setting came from |
| `project.firstUse(of: ["UserDefaults"])` | Where some code is first used, such as `Notes.swift:12` |
| `project.data(of: path)`, `project.text(of: path)` | The contents of a file |

Two rules for everyone: do not change `Finding.swift` or `ProjectInfo.swift` without telling the team,
and never use `print()` in `PreflightServer`, because it breaks the connection to Claude.

## Planted mistakes in SampleApp

| Mistake | Found by | Status |
|---|---|---|
| Camera is used with no permission text | `check_permissions` | Works |
| Location text only says "We need this" | `check_permissions` | To do |
| No privacy manifest | `check_privacy_manifest` | Works |
| `@AppStorage` (UserDefaults) is used but not declared | `check_privacy_manifest` | To do |
| Encryption setting is missing | `check_app_config` | Works |
| Version is `1.0-beta` | `check_app_config` | To do |
| Bundle ID starts with `com.example` | `check_app_config` | To do |
| App icon has no image | `check_app_config` | To do |
| Insecure connections are allowed | `check_app_config` | To do |
| "Lorem ipsum" in the notes list | `check_app_config` | To do |

## Known limits

- Only the first app target is scanned, using its Release settings.
- Values kept in `.xcconfig` files are not read. The report says so when a project uses them.
- Code is searched as plain text, so unusual code can be missed or misread.
- App Store name, subtitle and keywords are not checked, because they are not stored in the project.
