// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "WeatherPackage",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(
            name: "WeatherPackage",
            targets: ["WeatherPackage"]
        ),
        .executable(
            name: "GraphAnalyzer",
            targets: ["GraphAnalyzer"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", exact: "603.0.1"),
    ],
    targets: [
        .target(
            name: "WeatherPackage"
        ),
        .executableTarget(
            name: "GraphAnalyzer",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
            ]
        ),
        .testTarget(
            name: "WeatherPackageTests",
            dependencies: ["WeatherPackage"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
