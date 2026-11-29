// swift-tools-version: 6.0
// ============================================================================
// Name         :   Package
// Description  :   Package definitions
// Author       :   Patrick Fezer
// Created      :   29.11.2026
// Version      :   1.0.0
// ============================================================================
// CHANGE HISTORY
// ----------------------------------------------------------------------------
// Version  | Date       | Author        | Description
// ---------|------------|---------------|-------------------------------------
// 1.0.0    | 29.11.2026 | P. Fezer      | Initial release
// ============================================================================

import PackageDescription

let package = Package(
    name: "SwiftModelDetector",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .watchOS(.v11),
        .tvOS(.v18),
        .visionOS(.v2),
    ],
    products: [
        .library(
            name: "SwiftModelDetector",
            targets: ["SwiftModelDetector"]),
    ],
    targets: [
        .target(
            name: "SwiftModelDetector"),
        .testTarget(
            name: "SwiftModelDetectorTests",
            dependencies: ["SwiftModelDetector"]),
    ],
    swiftLanguageModes: [.v6]
)
