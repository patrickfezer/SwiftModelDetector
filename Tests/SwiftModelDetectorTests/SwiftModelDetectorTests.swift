// ============================================================================
// Name         :   SwiftModelDetectorTests
// Description  :   Unit tests for SwiftModelDetector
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
import Testing
@testable import SwiftModelDetector

@Suite("Model table")
struct ModelTableTests {

    @Test("Known identifiers resolve to their marketing name", arguments: [
        ("iPhone17,1", "iPhone 16 Pro"),
        ("iPhone18,4", "iPhone Air"),
        ("iPhone19,4", "iPhone Duo"),
        ("iPhone8,4", "iPhone SE (1. Gen)"),
        ("iPhone1,1", "iPhone"),
        ("iPad16,5", "iPad Pro 13\" (M4)"),
        ("iPad6,3", "iPad Pro 9.7\""),
        ("Watch7,12", "Apple Watch Ultra 3"),
        ("Watch1,1", "Apple Watch (1. Gen) (38mm)"),
        ("iPod9,1", "iPod touch (7. Gen)"),
        ("AppleTV14,1", "Apple TV 4K (3. Gen)"),
        ("RealityDevice14,1", "Apple Vision Pro"),
        ("Mac16,10", "Mac mini (M4)"),
        ("MacBookPro18,3", "MacBook Pro 14\" (M1 Pro)"),
        ("iPad19,1", "iPad mini (A20 Pro)"),
    ])
    func knownNames(identifier: String, name: String) {
        #expect(ModelDetector.name(for: identifier) == name)
    }

    @Test("Unknown identifiers return nil")
    func unknownName() {
        #expect(ModelDetector.name(for: "iPhone99,9") == nil)
        #expect(ModelDetector.name(for: "") == nil)
    }

    @Test("Identifiers from logfiles are trimmed")
    func trimming() {
        #expect(ModelDetector.name(for: " iPhone17,1\n") == "iPhone 16 Pro")
        #expect(ModelDetector.name(for: "iPhone17,1\0") == "iPhone 16 Pro")
    }

    @Test("No BAST-specific eSIM pseudo identifiers leak into the table")
    func noPseudoIdentifiers() {
        #expect(ModelTable.names.keys.allSatisfy { !$0.contains("+") })
    }

    @Test("Every identifier has a known family and a non-empty name")
    func tableConsistency() {
        for (identifier, name) in ModelTable.names {
            #expect(DeviceFamily(identifier: identifier) != .unknown, "\(identifier)")
            #expect(!name.isEmpty, "\(identifier)")
            #expect(identifier.contains(","), "\(identifier)")
        }
    }

    @Test("Names match their family")
    func namesMatchFamily() {
        for (identifier, name) in ModelTable.names {
            switch DeviceFamily(identifier: identifier) {
            case .iPhone: #expect(name.hasPrefix("iPhone"), "\(identifier)")
            case .iPad: #expect(name.hasPrefix("iPad"), "\(identifier)")
            case .iPod: #expect(name.hasPrefix("iPod"), "\(identifier)")
            case .appleWatch: #expect(name.hasPrefix("Apple Watch"), "\(identifier)")
            case .appleTV: #expect(name.hasPrefix("Apple TV"), "\(identifier)")
            case .vision: #expect(name.hasPrefix("Apple Vision"), "\(identifier)")
            case .mac: #expect(name.hasPrefix("Mac") || name.hasPrefix("iMac"), "\(identifier)")
            case .unknown: Issue.record("unknown family for \(identifier)")
            }
        }
    }
}

@Suite("Device family")
struct DeviceFamilyTests {

    @Test("Family is derived from the identifier prefix", arguments: [
        ("iPhone17,1", DeviceFamily.iPhone),
        ("iPhone99,1", .iPhone),
        ("iPad16,1", .iPad),
        ("iPod9,1", .iPod),
        ("Watch7,12", .appleWatch),
        ("AppleTV14,1", .appleTV),
        ("RealityDevice14,1", .vision),
        ("Mac16,10", .mac),
        ("MacBookPro18,3", .mac),
        ("MacBookAir10,1", .mac),
        ("Macmini9,1", .mac),
        ("iMac21,1", .mac),
        ("arm64", .unknown),
        ("x86_64", .unknown),
        ("iPhone", .unknown),
        ("", .unknown),
        ("iPhoneX1,1", .unknown),
    ])
    func family(identifier: String, family: DeviceFamily) {
        #expect(DeviceFamily(identifier: identifier) == family)
        #expect(ModelDetector.family(for: identifier) == family)
    }

    @Test("Operating system names")
    func operatingSystemNames() {
        #expect(DeviceFamily.iPhone.operatingSystemName == "iOS")
        #expect(DeviceFamily.iPad.operatingSystemName == "iPadOS")
        #expect(DeviceFamily.appleWatch.operatingSystemName == "watchOS")
        #expect(DeviceFamily.unknown.operatingSystemName == nil)
    }
}

@Suite("Device model")
struct DeviceModelTests {

    @Test("Known model")
    func knownModel() {
        let model = ModelDetector.model(for: "iPhone18,1")
        #expect(model.identifier == "iPhone18,1")
        #expect(model.name == "iPhone 17 Pro")
        #expect(model.family == .iPhone)
        #expect(model.isKnown)
        #expect(!model.isSimulator)
        #expect(model.displayName == "iPhone 17 Pro")
        #expect(model.description == "iPhone 17 Pro [iPhone18,1]")
    }

    @Test("Unknown model falls back to the identifier")
    func unknownModel() {
        let model = DeviceModel(identifier: "iPhone99,1")
        #expect(model.name == "iPhone99,1")
        #expect(model.family == .iPhone)
        #expect(!model.isKnown)
    }

    @Test("Simulator models are marked in the display name")
    func simulatorModel() {
        let model = DeviceModel(identifier: "iPhone17,1", isSimulator: true)
        #expect(model.displayName == "iPhone 16 Pro (Simulator)")
        #expect(model.name == "iPhone 16 Pro")
    }

    @Test("Codable round trip")
    func codable() throws {
        let model = DeviceModel(identifier: "Watch8,1")
        let data = try JSONEncoder().encode(model)
        #expect(try JSONDecoder().decode(DeviceModel.self, from: data) == model)
    }
}

@Suite("Identifier resolution")
struct IdentifierResolutionTests {

    @Test("Device uses hw.machine")
    func device() {
        let id = ModelDetector.resolveIdentifier(
            machine: "iPhone17,1", model: "D93AP", simulatorIdentifier: nil,
            isSimulator: false, isMacHost: false)
        #expect(id == "iPhone17,1")
    }

    @Test("Simulator uses SIMULATOR_MODEL_IDENTIFIER")
    func simulator() {
        let id = ModelDetector.resolveIdentifier(
            machine: "arm64", model: "Mac16,10", simulatorIdentifier: "iPhone18,2",
            isSimulator: true, isMacHost: false)
        #expect(id == "iPhone18,2")
    }

    @Test("Simulator without environment variable falls back to the host")
    func simulatorWithoutEnvironment() {
        let id = ModelDetector.resolveIdentifier(
            machine: "arm64", model: "Mac16,10", simulatorIdentifier: nil,
            isSimulator: true, isMacHost: false)
        #expect(id == "arm64")
    }

    @Test("Mac uses hw.model because hw.machine is only the architecture")
    func mac() {
        let id = ModelDetector.resolveIdentifier(
            machine: "arm64", model: "Mac16,10", simulatorIdentifier: nil,
            isSimulator: false, isMacHost: true)
        #expect(id == "Mac16,10")
    }

    @Test("Nothing readable")
    func nothing() {
        let id = ModelDetector.resolveIdentifier(
            machine: nil, model: nil, simulatorIdentifier: nil,
            isSimulator: false, isMacHost: false)
        #expect(id == "unknown")
    }

    @Test("Current device is detected on the test host")
    func current() {
        let current = ModelDetector.current
        #expect(!current.identifier.isEmpty)
        #expect(current.identifier != "unknown")
        #if os(macOS)
        #expect(current.family == .mac)
        #expect(!current.isSimulator)
        #endif
        #expect(ModelDetector.identifier == current.identifier)
    }
}

@Suite("Support info")
struct SupportInfoTests {

    let info = SupportInfo(
        appVersion: "2.3.0", buildNumber: "76",
        osName: "iOS", osVersion: "26.1",
        device: DeviceModel(identifier: "iPhone18,1"))

    @Test("Text lines")
    func text() {
        #expect(info.text == "App Version: 2.3.0 (76)\niOS Version: 26.1\nDevice: iPhone 17 Pro")
    }

    @Test("Mail body starts with a separator")
    func mailBody() {
        #expect(info.mailBody == "\n\n___________________\n" + info.text)
    }

    @Test("OS name follows the device family")
    func operatingSystemName() {
        #expect(SupportInfo.operatingSystemName(for: DeviceModel(identifier: "iPad16,3")) == "iPadOS")
        #expect(SupportInfo.operatingSystemName(for: DeviceModel(identifier: "iPhone18,1")) == "iOS")
        #expect(SupportInfo.operatingSystemName(for: DeviceModel(identifier: "Watch8,1")) == "watchOS")
    }

    @Test("Version formatting")
    func versionFormatting() {
        #expect(SupportInfo.formatVersion(major: 26, minor: 1, patch: 0) == "26.1")
        #expect(SupportInfo.formatVersion(major: 18, minor: 6, patch: 2) == "18.6.2")
    }

    @Test("Missing bundle keys are reported as unknown")
    func missingBundleKeys() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SwiftModelDetectorTests-\(UUID().uuidString).bundle")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let bundle = try #require(Bundle(url: directory))
        let info = SupportInfo.make(bundle: bundle, device: DeviceModel(identifier: "iPhone18,1"))
        #expect(info.appVersion == "unknown")
        #expect(info.buildNumber == "unknown")
        #expect(info.device.name == "iPhone 17 Pro")
        #expect(info.osName == "iOS")
    }

    @Test("Current support info uses the current device")
    func current() {
        #expect(SupportInfo.current.device == ModelDetector.current)
        #expect(!SupportInfo.current.osVersion.isEmpty)
    }
}
