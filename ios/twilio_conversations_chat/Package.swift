// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "twilio_conversations_chat",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "twilio-conversations-chat", targets: ["twilio_conversations_chat"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(url: "https://github.com/twilio/conversations-ios", from: "4.0.9")
    ],
    targets: [
        .target(
            name: "twilio_conversations_chat",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "TwilioConversationsClient", package: "conversations-ios")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
