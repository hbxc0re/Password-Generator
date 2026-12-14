// swift-tools-version: 6.0
import Foundation
import PackageDescription

let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let goArchivePath = "\(packageDir)/Sources/CGoPassword/lib/libgopassword.a"

let package = Package(
    name: "PasswordGenerator",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "PasswordGeneratorCore",
            targets: ["PasswordGeneratorCore"]
        ),
        .executable(
            name: "PasswordGenerator",
            targets: ["PasswordGeneratorApp"]
        )
    ],
    targets: [
        .target(
            name: "CGoPassword",
            path: "Sources/CGoPassword",
            exclude: ["lib"],
            publicHeadersPath: "include",
            linkerSettings: [
                .unsafeFlags([goArchivePath])
            ]
        ),
        .target(
            name: "PasswordGeneratorCore",
            dependencies: ["CGoPassword"],
            path: "Sources/PasswordGeneratorCore"
        ),
        .executableTarget(
            name: "PasswordGeneratorApp",
            dependencies: ["PasswordGeneratorCore"],
            path: "Sources/PasswordGeneratorApp"
        ),
        .testTarget(
            name: "PasswordGeneratorCoreTests",
            dependencies: ["PasswordGeneratorCore"],
            path: "Tests/PasswordGeneratorCoreTests"
        )
    ]
)
