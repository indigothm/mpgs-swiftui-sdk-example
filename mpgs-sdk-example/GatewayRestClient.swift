//
//  GatewayRestClient.swift
//  mpgs-sdk-example
//
//  Thin async wrapper around the Mastercard Gateway REST API for the privileged
//  operations the mobile SDK does not perform: Create Session, Update Session (order
//  + authentication parameters) and Pay.
//
//  ⚠️ These calls use the API integration password via HTTP Basic auth. In a real
//  integration they belong on a secure backend, NOT in the app. See GatewayConfig.
//

import Foundation

/// Errors surfaced by the REST client.
enum GatewayRestError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(status: Int, body: String)
    case missingField(String)
    case gatewayError(message: String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request URL."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case let .httpError(status, body):
            return "HTTP \(status): \(body)"
        case let .missingField(field):
            return "Missing expected field in response: \(field)."
        case let .gatewayError(message):
            return message
        }
    }
}

struct GatewayRestClient {

    private let urlSession: URLSession

    init(urlSession: URLSession = URLSession(configuration: .ephemeral)) {
        self.urlSession = urlSession
    }

    // MARK: - Public operations

    /// Create a new session on the gateway.
    /// - Returns: the new session id.
    func createSession() async throws -> String {
        let body: [String: Any] = [
            "session": ["authenticationLimit": 25]
        ]
        let json = try await send(
            method: "POST",
            url: "\(GatewayConfig.merchantRestBasePath)/session",
            body: body
        )

        guard
            let session = json["session"] as? [String: Any],
            let id = session["id"] as? String
        else {
            throw GatewayRestError.missingField("session.id")
        }
        return id
    }

    /// Load the order and authentication parameters into the session. These must be
    /// present before the SDK performs payer authentication.
    func updateSessionOrder(
        sessionId: String,
        orderId: String,
        amount: String,
        currency: String
    ) async throws {
        let body: [String: Any] = [
            "order": [
                "id": orderId,
                "amount": amount,
                "currency": currency
            ],
            "authentication": [
                "acceptVersions": "3DS2",
                "channel": "PAYER_APP",
                "purpose": "PAYMENT_TRANSACTION"
            ]
        ]
        _ = try await send(
            method: "PUT",
            url: "\(GatewayConfig.merchantRestBasePath)/session/\(sessionId)",
            body: body
        )
    }

    /// Complete the payment using the authenticated session.
    /// - Returns: a human readable result summary (gateway code / result).
    @discardableResult
    func pay(
        orderId: String,
        transactionId: String,
        sessionId: String,
        amount: String,
        currency: String
    ) async throws -> String {
        let body: [String: Any] = [
            "apiOperation": "PAY",
            "session": ["id": sessionId],
            "sourceOfFunds": ["type": "CARD"],
            "order": [
                "amount": amount,
                "currency": currency
            ],
            "transaction": ["reference": orderId]
        ]
        let json = try await send(
            method: "PUT",
            url: "\(GatewayConfig.merchantRestBasePath)/order/\(orderId)/transaction/\(transactionId)",
            body: body
        )

        let result = (json["result"] as? String) ?? "UNKNOWN"
        let gatewayCode = (json["response"] as? [String: Any])?["gatewayCode"] as? String

        if result.uppercased() == "SUCCESS" {
            return "PAY \(result)\(gatewayCode.map { " (\($0))" } ?? "")"
        } else {
            let explanation = (json["error"] as? [String: Any])?["explanation"] as? String
            throw GatewayRestError.gatewayError(
                message: "PAY \(result)\(gatewayCode.map { " (\($0))" } ?? "")"
                    + (explanation.map { ": \($0)" } ?? "")
            )
        }
    }

    // MARK: - Networking

    private func send(
        method: String,
        url urlString: String,
        body: [String: Any]
    ) async throws -> [String: Any] {
        guard let url = URL(string: urlString) else {
            throw GatewayRestError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(GatewayConfig.basicAuthHeaderValue, forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])

        let (data, response) = try await urlSession.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GatewayRestError.invalidResponse
        }

        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]

        guard (200..<300).contains(httpResponse.statusCode) else {
            let explanation = (json["error"] as? [String: Any])?["explanation"] as? String
            let bodyText = explanation ?? String(data: data, encoding: .utf8) ?? "<no body>"
            throw GatewayRestError.httpError(status: httpResponse.statusCode, body: bodyText)
        }

        return json
    }
}
