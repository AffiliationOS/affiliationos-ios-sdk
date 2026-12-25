// swift-tools-version: 6.0

import PackageDescription

let package = Package(
	name: "AffiliationOS",
	platforms: [
		.iOS(.v15)
	],
	products: [
		.library(name: "AffiliationOS", targets: ["AffiliationOS"])
	],
	targets: [
		.binaryTarget(
			name: "AffiliationOS",
			url: "https://github.com/AffiliationOS/affiliationos-ios-sdk/releases/download/0.2.0/AffiliationOS.xcframework.zip",
			checksum: "4946b3d5dba0f2e73606a77ae9f019742b5ea780f44da6f81a1a077a3e7f7d71"
		)
	]
)
