// ============================================================================
// Name         :   DeviceFamily
// Description  :   Apple device family derived from a model identifier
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

/// The product family of an Apple device.
///
/// The family is derived from the prefix of the model identifier, so it is also
/// known for identifiers that are not (yet) listed in the model table,
/// e.g. `"iPhone99,1"` is still reported as ``iPhone``.
public enum DeviceFamily: String, Sendable, Hashable, Codable, CaseIterable {
    case iPhone
    case iPad
    case iPod
    case appleWatch
    case appleTV
    case mac
    case vision
    case unknown

    /// Human readable name of the family, e.g. "Apple Watch".
    public var displayName: String {
        switch self {
        case .iPhone: "iPhone"
        case .iPad: "iPad"
        case .iPod: "iPod touch"
        case .appleWatch: "Apple Watch"
        case .appleTV: "Apple TV"
        case .mac: "Mac"
        case .vision: "Apple Vision"
        case .unknown: "Unknown"
        }
    }

    /// Name of the operating system this family runs, e.g. "iPadOS".
    public var operatingSystemName: String? {
        switch self {
        case .iPhone, .iPod: "iOS"
        case .iPad: "iPadOS"
        case .appleWatch: "watchOS"
        case .appleTV: "tvOS"
        case .mac: "macOS"
        case .vision: "visionOS"
        case .unknown: nil
        }
    }

    /// Determines the family from a model identifier such as `"iPhone17,1"` or `"Mac16,10"`.
    public init(identifier: String) {
        // The product prefix is everything before the first digit ("iPhone" in "iPhone17,1").
        let prefix = identifier.prefix { !$0.isNumber }
        guard prefix.count < identifier.count else {
            self = .unknown
            return
        }
        switch prefix {
        case "iPhone": self = .iPhone
        case "iPad": self = .iPad
        case "iPod": self = .iPod
        case "Watch": self = .appleWatch
        case "AppleTV": self = .appleTV
        case "RealityDevice": self = .vision
        case "Mac", "MacBook", "MacBookAir", "MacBookPro", "Macmini", "MacPro", "iMac", "iMacPro":
            self = .mac
        default: self = .unknown
        }
    }
}
