<p align="center">
  <a href="https://affiliationos.com">
    <img src=".github/assets/banner.png" alt="AffiliationOS" width="100%" />
  </a>
</p>

<p align="center">
  <a href="https://github.com/AffiliationOS/affiliationos-ios-sdk/actions/workflows/ci.yml"><img src="https://github.com/AffiliationOS/affiliationos-ios-sdk/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status" /></a>
  <a href="https://github.com/AffiliationOS/affiliationos-ios-sdk/releases"><img src="https://img.shields.io/github/v/release/AffiliationOS/affiliationos-ios-sdk?label=release&color=0A0A0B&labelColor=52525B" alt="Latest release" /></a>
  <img src="https://img.shields.io/badge/iOS-15%2B-0A0A0B?labelColor=52525B" alt="iOS 15 or later" />
  <img src="https://img.shields.io/badge/Xcode-27%2B-0A0A0B?labelColor=52525B" alt="Xcode 27 or later" />
  <img src="https://img.shields.io/badge/SPM-compatible-0A0A0B?labelColor=52525B" alt="Swift Package Manager compatible" />
</p>

<p align="center">
  <a href="https://affiliationos.com">Website</a> ·
  <a href="https://affiliationos.com/docs">Documentation</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="mailto:support@affiliationos.com">Support</a>
</p>

---

## What is AffiliationOS?

[AffiliationOS](https://affiliationos.com) runs affiliate programs for digital products. Creators and partners
promote your app with their own links and codes, and they earn a commission when someone they referred
buys or subscribes.

This SDK connects your iOS app to your program. It tells AffiliationOS **which affiliate brought each customer**:

- 🔗 **Links**: match a new install with the affiliate link the customer tapped before installing.
- 🎟️ **Codes**: let customers enter an affiliate's code in your app.

### How it works

1. An affiliate shares their link or code.
2. A customer installs your app, and the SDK attributes them to that affiliate.
3. The customer subscribes, and RevenueCat confirms the purchase.
4. The affiliate earns their commission.

Purchases are never reported by the device. They come from RevenueCat, so commissions are based on verified revenue.

## Requirements

| | Minimum |
| --- | --- |
| iOS / iPadOS | 15.0 |
| Xcode | 27 |

You also need:

- an [AffiliationOS](https://affiliationos.com) project, with RevenueCat connected in **Settings → Integrations**
- the [RevenueCat SDK](https://github.com/RevenueCat/purchases-ios) in your app

## Installation

### Xcode

1. Choose **File → Add Package Dependencies…**
2. Paste this URL in the search field:

   ```text
   https://github.com/AffiliationOS/affiliationos-ios-sdk
   ```

3. Choose **Up to Next Minor Version** from `0.2.0`, then add **AffiliationOS** to your app target.

### Package.swift

```swift
dependencies: [
    .package(url: "https://github.com/AffiliationOS/affiliationos-ios-sdk", .upToNextMinor(from: "0.2.0"))
],
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "AffiliationOS", package: "affiliationos-ios-sdk")
        ]
    )
]
```

## Quick start

### 1. Configure the SDK

Configure AffiliationOS once, when your app launches, next to RevenueCat:

```swift
import AffiliationOS
import RevenueCat
import SwiftUI

@main
struct YourApp: App {
    init() {
        Purchases.configure(withAPIKey: "<revenuecat-public-key>")
        AffiliationOS.configure(.init(projectId: "<your-project-id>"))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task { await attributeInstall() }
        }
    }
}
```

You can find your project ID in your project settings on the [AffiliationOS web app](https://app.affiliationos.com).
It is not a secret, so it can safely ship in your app.

### 2. Attribute installs from affiliate links

Call `attributeInstall` at launch, as soon as RevenueCat knows the customer:

```swift
func attributeInstall() async {
    do {
        let customerInfo = try await Purchases.shared.customerInfo()

        let attribution = try await AffiliationOS.shared.attributeInstall(
            customer: .revenueCat(appUserId: customerInfo.originalAppUserId)
        )

        print("Brought by an affiliate:", attribution.isAttributed)
    } catch {
        print("Attribution failed:", error.localizedDescription)
    }
}
```

You can safely call it at every launch. Once a call succeeds, the result is stored on the device and no other
request is made. If a call fails, for example because the customer is offline, the next one tries again.

### 3. Accept affiliate codes

Add a "Have a code?" field to your onboarding, **before** your paywall, and claim the code the customer enters:

```swift
func claim(_ code: String) async throws -> Bool {
    let customerInfo = try await Purchases.shared.customerInfo()

    let attribution = try await AffiliationOS.shared.claimCode(
        code,
        customer: .revenueCat(appUserId: customerInfo.originalAppUserId)
    )

    return attribution.isAttributed
}
```

Codes are not case-sensitive. `isAttributed` is `false` when the code exists but the customer cannot be attributed,
for example because an affiliate already referred them or they have already made a purchase.

## Handling errors

Every method throws an `AffiliationOSError`:

| Error | Meaning |
| --- | --- |
| `.notConfigured` | `AffiliationOS.configure(_:)` was not called first |
| `.network(URLError)` | AffiliationOS could not be reached |
| `.code(.notFound)` | No affiliate has this code |
| `.code(.disabled)` | The code is no longer active |
| `.code(.invalid)` | The value cannot be a code |
| `.customer(.notFound)` | RevenueCat does not know this customer |
| `.customer(.notEligible)` | The customer already used the app before being referred |
| `.customer(.alreadyAttributed)` | The customer is attributed to another affiliate |
| `.project(.notFound)` | No project has the configured ID |
| `.project(.archived)` | The project is archived |
| `.requestFailed(statusCode:)` | AffiliationOS refused the request for another reason |
| `.invalidResponse` | The response could not be read |

Show a helpful message when a customer enters a code:

```swift
do {
    let isAttributed = try await claim(code)
    message = isAttributed ? "Code applied!" : "This code can't be applied to your account."
} catch AffiliationOSError.code(.notFound) {
    message = "This code doesn't exist."
} catch AffiliationOSError.code(.disabled) {
    message = "This code is no longer active."
} catch {
    message = "Something went wrong. Please try again."
}
```

## API overview

| | |
| --- | --- |
| `AffiliationOS.configure(_:)` | Creates the shared instance. Call it once, at launch. |
| `AffiliationOS.shared` | Returns the shared instance, or throws `.notConfigured`. |
| `attributeInstall(customer:)` | Matches this install with an affiliate link. |
| `claimCode(_:customer:)` | Attributes the customer to the affiliate who owns the code. |
| `installAttribution` | The stored install result, or `nil` if there is none yet. |
| `resetInstallAttribution()` | Forgets the stored result. Useful while testing. |

## Privacy

The SDK does not access the advertising identifier (IDFA) or contain any third-party code. A privacy manifest is included.

## FAQ

<details>
<summary><b>Is the SDK open source?</b></summary>

<br />

No. It is distributed as a precompiled, signed XCFramework. Swift Package Manager downloads it from this repository's
[releases](https://github.com/AffiliationOS/affiliationos-ios-sdk/releases) and verifies its checksum.

</details>

<details>
<summary><b>Do I need to report purchases myself?</b></summary>

<br />

No. Once RevenueCat is connected to your AffiliationOS project, purchases and renewals are tracked automatically.

</details>

<details>
<summary><b>Does it work without RevenueCat?</b></summary>

<br />

Not yet. RevenueCat is currently the only supported customer provider.

</details>

<details>
<summary><b>Why is an install not attributed?</b></summary>

<br />

Most installs don't come from an affiliate, so `isAttributed` is usually `false`. If you expected a match, check that
the link was opened on the same device before the first launch, and within your project's click lookback window.
Call `resetInstallAttribution()` before trying again.

</details>

## License

The SDK is free to use in your apps with AffiliationOS. The [license](LICENSE) covers every released version.

## Support

- 📚 Read the [documentation](https://affiliationos.com/docs)
- 💬 Email [support@affiliationos.com](mailto:support@affiliationos.com)
- 🐛 [Open an issue](https://github.com/AffiliationOS/affiliationos-ios-sdk/issues)

---

<p align="center">
  <sub>© K5R Softwares LLC. All rights reserved. · <a href="https://affiliationos.com/terms">Terms</a> · <a href="https://affiliationos.com/privacy-policy">Privacy</a></sub>
</p>
