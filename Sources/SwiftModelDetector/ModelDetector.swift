// ============================================================================
// Name         :   ModelDetector
// Description  :   Offline detection of the current Apple hardware model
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

/// Detects the hardware model of the current device, completely offline.
///
/// The identifier is read from the kernel (`sysctl hw.machine`, or `hw.model` on a Mac)
/// and mapped to a marketing name with a built-in table. No network access, no
/// private API and no `UIDevice` (so it works off the main actor).
///
/// ```swift
/// let model = ModelDetector.current
/// print(model.name)        // "iPhone 16 Pro"
/// print(model.identifier)  // "iPhone17,1"
///
/// ModelDetector.name(for: "Watch7,12") // "Apple Watch Ultra 3"
/// ```
public enum ModelDetector {

    /// The model of the device the code is running on.
    ///
    /// In the simulator this is the simulated device (from `SIMULATOR_MODEL_IDENTIFIER`)
    /// with ``DeviceModel/isSimulator`` set to `true`.
    public static let current: DeviceModel = {
        let isSimulator = runsInSimulator
        let identifier = resolveIdentifier(
            machine: sysctlString("hw.machine"),
            model: sysctlString("hw.model"),
            simulatorIdentifier: ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"],
            isSimulator: isSimulator,
            isMacHost: runsOnMac
        )
        return DeviceModel(identifier: identifier, isSimulator: isSimulator)
    }()

    /// The raw hardware model identifier of the current device, e.g. `"iPhone17,1"`.
    public static var identifier: String { current.identifier }

    /// Returns the marketing name for a model identifier, e.g. from a logfile.
    /// - Parameter identifier: Hardware model identifier, e.g. `"iPhone17,1"`.
    /// - Returns: The marketing name, or `nil` if the identifier is unknown.
    public static func name(for identifier: String) -> String? {
        ModelTable.names[normalized(identifier)]
    }

    /// Resolves a model identifier into a ``DeviceModel``.
    /// - Parameter identifier: Hardware model identifier, e.g. `"iPhone17,1"`.
    public static func model(for identifier: String) -> DeviceModel {
        DeviceModel(identifier: normalized(identifier))
    }

    /// Returns the family for a model identifier, even if the identifier itself is unknown.
    public static func family(for identifier: String) -> DeviceFamily {
        DeviceFamily(identifier: normalized(identifier))
    }

    /// All identifiers in the model table.
    public static var knownIdentifiers: Set<String> { Set(ModelTable.names.keys) }

    // MARK: - Internals

    /// Trims whitespace and a trailing NUL that some logfiles contain.
    static func normalized(_ identifier: String) -> String {
        identifier.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\0")))
    }

    /// Picks the identifier that describes the device. Kept free of side effects for testing.
    /// - Parameters:
    ///   - machine: Value of `sysctl hw.machine` ("iPhone17,1" on iOS, "arm64" on a Mac).
    ///   - model: Value of `sysctl hw.model` ("Mac16,10" on a Mac, a board id like "D93AP" on iOS).
    ///   - simulatorIdentifier: Value of the `SIMULATOR_MODEL_IDENTIFIER` environment variable.
    ///   - isSimulator: Whether the code was built for the simulator.
    ///   - isMacHost: Whether the code runs on a Mac (macOS, Mac Catalyst or an iOS app on a Mac).
    static func resolveIdentifier(
        machine: String?,
        model: String?,
        simulatorIdentifier: String?,
        isSimulator: Bool,
        isMacHost: Bool
    ) -> String {
        if isSimulator, let simulatorIdentifier, !simulatorIdentifier.isEmpty {
            return simulatorIdentifier
        }
        if isMacHost, let model, !model.isEmpty {
            return model
        }
        if let machine, !machine.isEmpty {
            return machine
        }
        return model ?? "unknown"
    }

    private static var runsInSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    private static var runsOnMac: Bool {
        #if os(macOS)
        return true
        #else
        let info = ProcessInfo.processInfo
        return info.isMacCatalystApp || info.isiOSAppOnMac
        #endif
    }

    /// Reads a string value via `sysctlbyname`, e.g. `"hw.machine"`.
    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        let value = String(decoding: bytes, as: UTF8.self)
        return value.isEmpty ? nil : value
    }
}
