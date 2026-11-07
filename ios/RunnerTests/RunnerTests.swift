import Flutter
import UIKit
import XCTest

final class RunnerTests: XCTestCase {
  func testIdentityAndMinimumOS() {
    XCTAssertEqual(Bundle.main.bundleIdentifier, "uz.ustozjurnalist.app")
    XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, "Ustoz jurnalist")
    XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "MinimumOSVersion") as? String, "15.0")
    XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString"))
    XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion"))
  }

  func testMicrophonePurposeAndTransportSecurity() {
    let purpose = Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") as? String
    XCTAssertFalse(purpose?.isEmpty ?? true)
    let ats = Bundle.main.object(forInfoDictionaryKey: "NSAppTransportSecurity") as? [String: Any]
    XCTAssertFalse(ats?["NSAllowsArbitraryLoads"] as? Bool ?? false)
    XCTAssertFalse(ats?["NSAllowsArbitraryLoadsInWebContent"] as? Bool ?? false)
  }

  func testAppPrivacyManifestIsBundled() throws {
    let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    let manifest = try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
    XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
    let collection = try XCTUnwrap(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
    XCTAssertTrue(collection.contains { $0["NSPrivacyCollectedDataType"] as? String == "NSPrivacyCollectedDataTypeUserID" })
    XCTAssertFalse(collection.contains { $0["NSPrivacyCollectedDataTypeTracking"] as? Bool == true })
  }

  func testIconAndLaunchScreenAreConfigured() throws {
    let icons = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
    let primary = try XCTUnwrap(icons["CFBundlePrimaryIcon"] as? [String: Any])
    XCTAssertEqual(primary["CFBundleIconName"] as? String, "AppIcon")
    XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "UILaunchStoryboardName") as? String, "LaunchScreen")
  }

  func testDeepLinkAndConfiguredGoogleCallback() {
    let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
    let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
    XCTAssertTrue(schemes.contains("ustozjurnalist"))
    if let client = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String, !client.isEmpty {
      XCTAssertTrue(schemes.contains(client.components(separatedBy: ".").reversed().joined(separator: ".")))
    }
  }
}
