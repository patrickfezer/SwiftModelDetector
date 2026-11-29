// ============================================================================
// Name         :   DeviceModel
// Description  :   Resolved hardware model (identifier, name, family)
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

/// A hardware model resolved from its model identifier.
public struct DeviceModel: Sendable, Hashable, Codable, CustomStringConvertible {

    /// The hardware model identifier, e.g. `"iPhone17,1"`.
    /// In the simulator this is the identifier of the simulated device.
    public let identifier: String

    /// The marketing name, e.g. `"iPhone 16 Pro"`.
    /// Falls back to ``identifier`` when the identifier is not in the model table,
    /// so it can always be shown to users or put into a support mail.
    public let name: String

    /// The product family, derived from the identifier prefix.
    public let family: DeviceFamily

    /// Whether the code runs in the iOS / watchOS / tvOS / visionOS simulator.
    public let isSimulator: Bool

    /// Whether ``identifier`` is listed in the model table, i.e. ``name`` is a real marketing name.
    public let isKnown: Bool

    /// Creates a model for an arbitrary identifier using the built-in model table.
    /// - Parameters:
    ///   - identifier: Hardware model identifier, e.g. `"iPhone17,1"`.
    ///   - isSimulator: Whether the identifier belongs to a simulated device.
    public init(identifier: String, isSimulator: Bool = false) {
        let knownName = ModelTable.names[identifier]
        self.identifier = identifier
        self.name = knownName ?? identifier
        self.family = DeviceFamily(identifier: identifier)
        self.isSimulator = isSimulator
        self.isKnown = knownName != nil
    }

    /// The name with a " (Simulator)" suffix when running in the simulator.
    public var displayName: String {
        isSimulator ? "\(name) (Simulator)" : name
    }

    public var description: String {
        "\(displayName) [\(identifier)]"
    }
}
