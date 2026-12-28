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
			url: "https://github.com/AffiliationOS/affiliationos-ios-sdk/releases/download/0.3.0/AffiliationOS.xcframework.zip",
			checksum: "c746f835e5a9266aa56f6f64ba6210360cab6635adc477d347b4d24b579b6f2b"
		)
	]
)
