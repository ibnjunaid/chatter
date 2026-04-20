// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MessagingAssistant",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "MessagingAssistant",
            path: "MessagingAssistant"
        )
    ]
)
