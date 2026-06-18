//
//  GatewayConfig.swift
//  mpgs-sdk-example
//
//  Central configuration for the Mastercard Gateway demo.
//
//  ⚠️ SECURITY WARNING ⚠️
//  This demo embeds the private API integration password in the app and calls the
//  Gateway REST API directly from the device. This is done ONLY to keep the sample
//  self-contained against the MTF (test) environment.
//
//  NEVER ship an API password inside a production app. In a real integration the
//  privileged operations (Create Session, Update Session order details, Pay) MUST be
//  performed by your own secure backend server. The mobile SDK should only ever make
//  the unauthenticated `updateSession` (card data) and `authenticate` (3DS) calls.
//
//  Do not commit real credentials. Replace the values below or load them from a
//  build-time secret before sharing this project.
//

import Foundation
import Gateway

enum GatewayConfig {

    // MARK: Merchant identity

    /// Your gateway merchant ID.
    static let merchantId = "YOUR_MERCHANT_ID"

    /// SDK region. We build a custom region from `apiHost` so the SDK's own requests
    /// (card `updateSession`, 3DS `authenticate`) target the SAME host the session is
    /// created on. If you use a standard Mastercard test/production host you can also
    /// use a predefined region such as `.mtf` instead.
    static let region: GatewayRegion = .other(
        id: "gateway",
        name: "Gateway",
        baseURL: apiHost
    )

    // MARK: REST API access (privileged — test only)

    /// Gateway host (no scheme). The SDK prepends `https://` to a region's baseURL,
    /// so the custom region above must receive the host only.
    /// Replace with your gateway host, e.g. your MTF (test) host.
    static let apiHost = "mtf.gateway.mastercard.com"

    /// Base URL for direct REST calls (scheme + host, no trailing slash).
    static let apiBaseURL = "https://\(apiHost)"

    /// API integration password used for HTTP Basic auth on privileged REST calls.
    /// ⚠️ Test credential only. Do not ship this in a real app.
    static let apiPassword = "YOUR_API_PASSWORD"

    /// Gateway API version. MUST stay identical across the whole transaction
    /// lifecycle: session creation, card update, authentication, and pay.
    static let apiVersion = "100"

    // MARK: Derived helpers

    /// REST base path for this merchant, e.g.
    /// `https://.../api/rest/version/100/merchant/YOUR_MERCHANT_ID`
    static var merchantRestBasePath: String {
        "\(apiBaseURL)/api/rest/version/\(apiVersion)/merchant/\(merchantId)"
    }

    /// HTTP Basic auth header value for privileged REST calls.
    /// Username is `merchant.<merchantId>`.
    static var basicAuthHeaderValue: String {
        let credentials = "merchant.\(merchantId):\(apiPassword)"
        let encoded = Data(credentials.utf8).base64EncodedString()
        return "Basic \(encoded)"
    }
}
