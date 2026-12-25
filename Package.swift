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
			url: "https://github.com/AffiliationOS/affiliationos-ios-sdk/releases/download/0.1.0/AffiliationOS.xcframework.zip",
			checksum: "ffd89769837a32e846a4cc1383982e616c5284962dd52db3f3dabaa14e1619cc"
		)
	]
)
