// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WorklogKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "WorklogCore", targets: ["WorklogCore"]),
        .library(name: "WorklogGit", targets: ["WorklogGit"]),
        .library(name: "WorklogSources", targets: ["WorklogSources"]),
        .executable(name: "worklog-cli", targets: ["worklog-cli"]),
    ],
    targets: [
        .target(name: "WorklogCore"),
        .target(name: "WorklogGit", dependencies: ["WorklogCore"]),
        .target(name: "WorklogSources", dependencies: ["WorklogCore"]),
        .executableTarget(name: "worklog-cli", dependencies: ["WorklogCore", "WorklogGit", "WorklogSources"]),
        .testTarget(name: "WorklogCoreTests", dependencies: ["WorklogCore"]),
        .testTarget(name: "WorklogGitTests", dependencies: ["WorklogCore", "WorklogGit"]),
        .testTarget(name: "WorklogSourcesTests", dependencies: ["WorklogCore", "WorklogSources"]),
    ]
)
