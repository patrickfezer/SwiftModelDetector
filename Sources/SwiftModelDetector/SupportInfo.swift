// ============================================================================
// Name         :   SupportInfo
// Description  :   App, OS and device information for support mails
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

import Foundation

/// App version, OS version and device name, ready to be appended to a support mail.
///
/// ```swift
/// let body = SupportInfo.current.mailBody
/// // """
/// //
/// //
/// // ___________________
/// // App Version: 2.3.0 (76)
/// // iOS Version: 26.1
/// // Device: iPhone 17 Pro
/// // """
/// ```
public struct SupportInfo: Sendable, Hashable, Codable {

    /// The marketing version (`CFBundleShortVersionString`), e.g. `"2.3.0"`.
    public var appVersion: String

    /// The build number (`CFBundleVersion`), e.g. `"76"`.
    public var buildNumber: String

    /// The operating system name, e.g. `"iOS"` or `"iPadOS"`.
    public var osName: String

    /// The operating system version, e.g. `"26.1"` or `"18.6.2"`.
    public var osVersion: String

    /// The detected device model.
    public var device: DeviceModel

    public init(appVersion: String, buildNumber: String, osName: String, osVersion: String, device: DeviceModel) {
        self.appVersion = appVersion
        self.buildNumber = buildNumber
        self.osName = osName
        self.osVersion = osVersion
        self.device = device
    }

    /// Support information for the running app and device.
    public static var current: SupportInfo { make(bundle: .main) }

    /// Support information read from a specific bundle (e.g. an extension's bundle).
    /// Missing version keys are reported as `"unknown"`.
    public static func make(bundle: Bundle, device: DeviceModel = ModelDetector.current) -> SupportInfo {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        return SupportInfo(
            appVersion: bundle.infoString("CFBundleShortVersionString"),
            buildNumber: bundle.infoString("CFBundleVersion"),
            osName: operatingSystemName(for: device),
            osVersion: formatVersion(major: os.majorVersion, minor: os.minorVersion, patch: os.patchVersion),
            device: device
        )
    }

    /// App version including the build number, e.g. `"2.3.0 (76)"`.
    public var appVersionWithBuild: String { "\(appVersion) (\(buildNumber))" }

    /// The info lines without separator:
    /// `App Version: …`, `<OS> Version: …`, `Device: …`.
    public var text: String {
        [
            "App Version: \(appVersionWithBuild)",
            "\(osName) Version: \(osVersion)",
            "Device: \(device.displayName)",
        ].joined(separator: "\n")
    }

    /// The info text prefixed with blank lines and a separator line, so it can be used as
    /// the initial body of a support mail and the user can type their message above it.
    public var mailBody: String {
        "\n\n___________________\n" + text
    }

    // MARK: - Internals

    /// The OS name as shown in Settings. Derived from the device family so an iPad reports
    /// "iPadOS" without needing `UIDevice` (which is main-actor isolated).
    static func operatingSystemName(for device: DeviceModel) -> String {
        if let name = device.family.operatingSystemName {
            return name
        }
        #if os(macOS)
        return "macOS"
        #elseif os(watchOS)
        return "watchOS"
        #elseif os(tvOS)
        return "tvOS"
        #elseif os(visionOS)
        return "visionOS"
        #else
        return "iOS"
        #endif
    }

    /// "26.1" for 26.1.0, "18.6.2" for 18.6.2.
    static func formatVersion(major: Int, minor: Int, patch: Int) -> String {
        patch == 0 ? "\(major).\(minor)" : "\(major).\(minor).\(patch)"
    }
}

private extension Bundle {
    func infoString(_ key: String) -> String {
        (object(forInfoDictionaryKey: key) as? String) ?? "unknown"
    }
}
