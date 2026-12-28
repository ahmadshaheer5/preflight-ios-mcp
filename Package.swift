// swift-tools-version:6.2
import PackageDescription

let package = Package(
    name: "AppPreflight",
    platforms: [.macOS("15.0")],
    dependencies: [
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk.git", from: "1.0.0")
    ],
    targets: [
        // All scanning and checking. Knows nothing about MCP, so it is quick to test.
        .target(name: "PreflightCore"),
        // The MCP server: a thin layer that exposes PreflightCore as tools.
        .executableTarget(
            name: "PreflightServer",
            dependencies: [
                "PreflightCore",
                .product(name: "MCP", package: "swift-sdk"),
            ]
        ),
        .testTarget(name: "PreflightCoreTests", dependencies: ["PreflightCore"]),
    ]
)
