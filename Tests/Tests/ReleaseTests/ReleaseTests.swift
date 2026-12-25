import AffiliationOS
import Foundation
import Testing
import UIKit

/// Tests the released XCFramework through its public API, like an app would use it.
@Suite("Released SDK")
struct ReleaseTests {
	private let customer = Customer.revenueCat(appUserId: "customer-1")

	@Test("An install is attributed once, and the result is stored", arguments: [true, false])
	func attributesInstall(isAttributed: Bool) async throws {
		// A second request would return the opposite result.
		let api = StubAPI(.attributed(isAttributed), .attributed(isAttributed == false))
		let sdk = makeSDK(api)
		#expect(sdk.installAttribution == nil)

		let first = try await sdk.attributeInstall(customer: customer)
		let second = try await sdk.attributeInstall(customer: customer)

		#expect(first.isAttributed == isAttributed)
		#expect(second == first)
		#expect(sdk.installAttribution == first)
		#expect(api.requests.map(\.path) == ["/v1/attribution/mobile-install"])
		#expect(api.requests.first?.method == "POST")
	}

	@Test("A failed install attribution is tried again")
	func retriesInstall() async throws {
		let api = StubAPI(.offline, .attributed(true))
		let sdk = makeSDK(api)

		let error = await #expect(throws: AffiliationOSError.self) {
			try await sdk.attributeInstall(customer: customer)
		}
		guard case .network = error else {
			Issue.record("Unexpected error: \(String(describing: error))")
			return
		}

		#expect(try await sdk.attributeInstall(customer: customer).isAttributed)
		#expect(api.requests.count == 2)
	}

	@Test("Resetting calls the API again")
	func resetsInstall() async throws {
		let api = StubAPI(.attributed(true), .attributed(false))
		let sdk = makeSDK(api)

		_ = try await sdk.attributeInstall(customer: customer)
		await sdk.resetInstallAttribution()

		#expect(sdk.installAttribution == nil)
		#expect(try await sdk.attributeInstall(customer: customer).isAttributed == false)
	}

	@Test("Claiming a code sends the code and the customer")
	func claimsCode() async throws {
		let api = StubAPI(.attributed(true))

		let attribution = try await makeSDK(api, projectId: "project-1").claimCode("CREATOR", customer: customer)

		let request = try #require(api.requests.first)
		#expect(attribution.isAttributed)
		#expect(request.method == "POST")
		#expect(request.path == "/v1/attribution/claim-code")
		#expect(
			try JSONSerialization.jsonObject(with: request.body) as? NSDictionary == [
				"projectId": "project-1",
				"code": "CREATOR",
				"customer": ["provider": "revenuecat", "externalId": "customer-1"]
			]
		)
	}

	@Test("An unknown code has its own error")
	func refusesUnknownCode() async {
		let api = StubAPI(.response(status: 404, body: #"{"reason":"code_not_found"}"#))

		let error = await #expect(throws: AffiliationOSError.self) {
			try await makeSDK(api).claimCode("UNKNOWN", customer: customer)
		}

		guard case .code(.notFound) = error else {
			Issue.record("Unexpected error: \(String(describing: error))")
			return
		}
	}

	@Test("Any other refusal gives the status")
	func refusesRequest() async {
		let api = StubAPI(.response(status: 500, body: "{}"))

		let error = await #expect(throws: AffiliationOSError.self) {
			try await makeSDK(api).claimCode("CREATOR", customer: customer)
		}

		guard case let .requestFailed(statusCode) = error else {
			Issue.record("Unexpected error: \(String(describing: error))")
			return
		}

		#expect(statusCode == 500)
	}

	/// The only test allowed to call `configure`: the shared instance is global.
	@Test("The shared instance is only available once configured")
	func sharedInstance() throws {
		#expect(throws: AffiliationOSError.self) { try AffiliationOS.shared }

		let configured = AffiliationOS.configure(.init(projectId: "project-1"))

		#expect(try AffiliationOS.shared === configured)
	}

	@Test("The device information matches the device")
	@MainActor
	func deviceInfo() {
		let device = DeviceInfo.current()
		let isPad = UIDevice.current.userInterfaceIdiom == .pad

		#expect(device.type == (isPad ? "tablet" : "phone"))
		#expect(device.model == (isPad ? "iPad" : "iPhone"))
		#expect(device.osName == "iOS")
		#expect(device.osVersion == UIDevice.current.systemVersion)
	}

	/// A unique project by default: results are stored per project, and tests share the same storage.
	private func makeSDK(_ api: StubAPI, projectId: String = UUID().uuidString) -> AffiliationOS {
		return AffiliationOS(configuration: .init(projectId: projectId, apiBaseURL: api.baseURL))
	}
}
