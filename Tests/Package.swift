// swift-tools-version: 6.0

import PackageDescription

// Separate package, so apps that install the SDK never see the tests.
let package = Package(
	name: "ReleaseTests",
	platforms: [
		.iOS(.v15)
	],
	dependencies: [
		.package(name: "affiliationos-ios-sdk", path: "..")
	],
	targets: [
		.testTarget(
			name: "ReleaseTests",
			dependencies: [
				.product(name: "AffiliationOS", package: "affiliationos-ios-sdk")
			]
		)
	]
)
