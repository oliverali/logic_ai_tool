// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LogicVoiceControl",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "LogicVoiceControl",
            targets: ["LogicVoiceControl"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "LogicVoiceControl",
            dependencies: [],
            path: "LogicVoiceControl",
            sources: ["."],
            resources: [
                .process("Config.plist"),
                .process("Resources")
            ]
        ),
    ]
)

