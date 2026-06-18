# MPGS SwiftUI Demo

A minimal SwiftUI sample that runs an end-to-end **Mastercard Gateway (MPGS)** card
payment with native **EMV 3-D Secure 2** authentication using the Gateway iOS SDK
(v2, EMV-3DS) and the Gateway REST API.

The flow demonstrated:

1. **Create Session** (REST)
2. **Update Session** with order + authentication parameters (REST)
3. **Update Session** with card details (SDK — `GatewayAPI.updateSession`)
4. **Authenticate Payer** — native 3DS2, including challenge screens (SDK — `AuthenticationHandler.authenticate`)
5. **Pay** (REST)

> ⚠️ **Demo only.** Steps 1, 2 and 5 use your **API integration password** and are
> performed directly from the app purely to keep the sample self-contained against a
> **test** environment. In a real integration these privileged calls **must** run on
> your own secure backend. Never embed an API password in a shipping app.

---

## Requirements

- Xcode 16+ and an iOS 17+ simulator or device
- A Mastercard Gateway **merchant ID** and **API integration password** (test/MTF)
- The Gateway iOS SDK xcframeworks (`Gateway.xcframework` + `uSDK.xcframework`)

---

## 1. Add the SDK binaries

The proprietary SDK binaries are **not** included in this repository. Obtain them from
your Mastercard Gateway portal (Support → Downloads → Mobile SDK / EMV 3DS) and place
them so the project can find them:

```
mpgs-sdk-example/
└── Mobile_SDK_iOS-2-2/
    ├── Gateway.xcframework
    └── uSDK.xcframework
```

The Xcode project already references both frameworks at
`Mobile_SDK_iOS-2-2/<name>.xcframework` (Embed & Sign). If your folder name differs,
update the framework references under the target's **General → Frameworks, Libraries,
and Embedded Content**.

---

## 2. Configure your credentials

All configuration lives in
[`mpgs-sdk-example/GatewayConfig.swift`](mpgs-sdk-example/GatewayConfig.swift).
Replace the placeholders with your own test values:

```swift
enum GatewayConfig {
    // Your gateway merchant ID
    static let merchantId = "YOUR_MERCHANT_ID"

    // Your gateway host (no scheme), e.g. an MTF (test) host
    static let apiHost = "mtf.gateway.mastercard.com"

    // Your API integration password (test credential only)
    static let apiPassword = "YOUR_API_PASSWORD"

    // Gateway API version — keep identical across the whole transaction
    static let apiVersion = "100"
}
```

Notes:

- `apiHost` is host-only (no `https://`). The SDK prepends the scheme automatically;
  the REST client builds `https://<apiHost>` from it.
- The SDK is pointed at the **same host** as the REST calls via a custom
  `GatewayRegion`, so the session created over REST is the one the SDK updates.
- **Do not commit real credentials.** `GatewayConfig.swift` ships with placeholders. If
  you prefer to keep secrets out of source entirely, move them into a gitignored
  `Secrets.xcconfig` and wire it to the build configuration.

---

## 3. Run

1. Open `mpgs-sdk-example.xcodeproj` in Xcode.
2. Select an iOS Simulator (e.g. iPhone 15).
3. Build & Run (⌘R).
4. Enter card details (defaults to a 3DS2 challenge test card) and tap **Pay**.

A successful run shows each step completing and, for a challenge card, presents the
native 3DS2 OTP screen before the final PAY.

---

## Test cards (MTF)

| PAN                  | Behaviour                          |
| -------------------- | ---------------------------------- |
| `2223000000000007`   | Challenge — native OTP             |
| `2223000000000023`   | Frictionless (no challenge)        |
| `5123450000000008`   | Challenge — HTML OTP               |
| `5111111111111118`   | Not authenticated                  |

Use expiry `01/39`, any CVV (e.g. `100`). Refer to the Gateway documentation for the
current, authoritative test-card list for your environment.

---

## Troubleshooting

**The card `updateSession` step fails with "cancelled" and no challenge appears.**
The Gateway SDK performs **TLS certificate pinning** against Mastercard's roots. If you
are behind a corporate proxy that performs TLS inspection (MITM), the SDK rejects the
re-signed certificate and cancels the request. There is no in-app workaround. Run on a
network **without** TLS inspection, or have your network team add a do-not-inspect
bypass for `*.gateway.mastercard.com`.

Verify which certificate the host presents:

```bash
echo | openssl s_client -connect <your-host>:443 -servername <your-host> 2>/dev/null \
  | openssl x509 -noout -issuer
```

If `issuer=` is a corporate proxy CA rather than a Mastercard/DigiCert CA, TLS
inspection is active.

---

## Project layout

| File | Purpose |
| ---- | ------- |
| [`GatewayConfig.swift`](mpgs-sdk-example/GatewayConfig.swift) | Credentials, host, region, REST helpers |
| [`GatewayRestClient.swift`](mpgs-sdk-example/GatewayRestClient.swift) | Async REST wrapper (create session, update order, pay) |
| [`PaymentViewModel.swift`](mpgs-sdk-example/PaymentViewModel.swift) | Orchestrates the 5-step flow |
| [`ContentView.swift`](mpgs-sdk-example/ContentView.swift) | SwiftUI card-entry form + status |
| [`NavigationControllerHost.swift`](mpgs-sdk-example/NavigationControllerHost.swift) | Hosts SwiftUI in a `UINavigationController` for 3DS2 |
| [`mpgs_sdk_exampleApp.swift`](mpgs-sdk-example/mpgs_sdk_exampleApp.swift) | App entry; initializes the SDK |

---

## License

Sample code provided as-is for demonstration purposes. The Mastercard Gateway and uSDK
binaries are proprietary to Mastercard and are **not** distributed here.
