// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MacButler",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "MacButler", targets: ["MacButler"])
    ],
    targets: [
        .executableTarget(
            name: "MacButler",
            path: "App/Sources",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
