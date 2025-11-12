// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LogicVoiceControl",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "LogicVoiceControl",
            targets: ["LogicVoiceControl"]
        ),
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "LogicVoiceControl",
            dependencies: [],
            path: "LogicVoiceControl",
            exclude: ["Config.plist", "Info.plist", "LogicVoiceControl.entitlements"],
            resources: [
                .process("Config.plist"),
                .process("Resources")
            ]
        ),
    ]
)

