//
//  PaymentViewModel.swift
//  mpgs-sdk-example
//
//  Orchestrates the full demo payment flow:
//   1. Create Session            (REST, Basic auth)
//   2. Update Session order/auth (REST, Basic auth)
//   3. Update Session with card  (SDK — GatewayAPI.updateSession)
//   4. Authenticate payer / 3DS2 (SDK — AuthenticationHandler.authenticate)
//   5. Pay                       (REST, Basic auth)
//

import Foundation
import Combine
import SwiftUI
import Gateway

/// A single step shown in the status log.
struct PaymentStep: Identifiable {
    enum State {
        case running
        case success
        case failure
    }

    let id = UUID()
    let title: String
    var state: State
    var detail: String?
}

@MainActor
final class PaymentViewModel: ObservableObject {

    // MARK: Card / order input
    // 3DS2 test cards (expiry 01/39, CVC 100):
    //   2223000000000007  Challenged – OTP Native  (triggers the native challenge UI)
    //   5123450000000008  Challenged – OTP HTML
    //   2223000000000023  Frictionless (no challenge)
    //   5111111111111118  Not authenticated
    @Published var nameOnCard = "John Smith"
    @Published var cardNumber = "2223000000000007"
    @Published var expiryMonth = "01"
    @Published var expiryYear = "39"
    @Published var cvv = "100"
    @Published var amount = "1.00"
    @Published var currency = "AUD"

    // MARK: Output
    @Published private(set) var steps: [PaymentStep] = []
    @Published private(set) var isProcessing = false
    @Published private(set) var resultMessage: String?
    @Published private(set) var resultIsSuccess = false

    /// Provided by `NavigationControllerHost`. Required by the SDK to present the
    /// native 3DS2 challenge UI.
    weak var navigationController: UINavigationController?

    private let rest = GatewayRestClient()

    var canPay: Bool {
        !isProcessing
            && !cardNumber.trimmingCharacters(in: .whitespaces).isEmpty
            && !expiryMonth.isEmpty
            && !expiryYear.isEmpty
            && !cvv.isEmpty
            && !amount.isEmpty
    }

    // MARK: - Flow

    func pay() {
        guard !isProcessing else { return }
        isProcessing = true
        resultMessage = nil
        steps = []

        Task {
            await runFlow()
            isProcessing = false
        }
    }

    private func runFlow() async {
        let apiVersion = GatewayConfig.apiVersion
        let orderId = "order-\(UUID().uuidString.prefix(8))"
        let authTxnId = "auth-\(UUID().uuidString.prefix(8))"
        let payTxnId = "pay-\(UUID().uuidString.prefix(8))"

        do {
            // 1. Create session
            let stepIndex = addStep("Create session")
            let sessionId = try await rest.createSession()
            completeStep(stepIndex, detail: sessionId)

            // 2. Update session with order + authentication parameters
            let updateIndex = addStep("Update session (order & 3DS params)")
            try await rest.updateSessionOrder(
                sessionId: sessionId,
                orderId: orderId,
                amount: amount,
                currency: currency
            )
            completeStep(updateIndex, detail: "order \(orderId)")

            // 3. Update session with card data via the SDK (unauthenticated)
            let cardIndex = addStep("Update session with card (SDK)")
            try await updateSessionWithCard(sessionId: sessionId, apiVersion: apiVersion)
            completeStep(cardIndex, detail: "card •••• \(cardNumber.suffix(4))")

            // 4. Authenticate payer (native EMV 3DS2) via the SDK
            let authIndex = addStep("Authenticate payer (3DS2)")
            try await authenticatePayer(
                sessionId: sessionId,
                apiVersion: apiVersion,
                orderId: orderId,
                authTxnId: authTxnId
            )
            completeStep(authIndex, detail: "recommendation: proceed")

            // 5. Pay
            let payIndex = addStep("Pay")
            let payResult = try await rest.pay(
                orderId: orderId,
                transactionId: payTxnId,
                sessionId: sessionId,
                amount: amount,
                currency: currency
            )
            completeStep(payIndex, detail: payResult)

            resultIsSuccess = true
            resultMessage = "Payment complete — \(payResult)"
        } catch {
            failCurrentStep(error)
            resultIsSuccess = false
            resultMessage = error.localizedDescription
        }
    }

    // MARK: - SDK bridges (callback -> async)

    /// Update the session with manually entered card details using the SDK.
    private func updateSessionWithCard(sessionId: String, apiVersion: String) async throws {
        var request = GatewayMap()
        request.sourceOfFunds.provided.card.nameOnCard.value = nameOnCard
        request.sourceOfFunds.provided.card.number.value = cardNumber
        request.sourceOfFunds.provided.card.securityCode.value = cvv
        request.sourceOfFunds.provided.card.expiry.month.value = expiryMonth
        request.sourceOfFunds.provided.card.expiry.year.value = expiryYear

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            GatewayAPI.shared.updateSession(sessionId, apiVersion: apiVersion, payload: request) { result in
                switch result {
                case .success:
                    continuation.resume()
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Perform EMV 3DS2 payer authentication using the SDK. Presents the native
    /// challenge UI on the supplied navigation controller when required.
    private func authenticatePayer(
        sessionId: String,
        apiVersion: String,
        orderId: String,
        authTxnId: String
    ) async throws {
        guard let navController = navigationController else {
            throw GatewayRestError.gatewayError(
                message: "Missing navigation controller for 3DS authentication."
            )
        }

        let request = AuthenticationRequest(
            navController: navController,
            apiVersion: apiVersion,
            sessionId: sessionId,
            orderId: orderId,
            transactionId: authTxnId
        )

        let response = await AuthenticationHandler.shared.authenticate(request)
        switch response.recommendation {
        case .proceed:
            return
        case .doNotProceed:
            throw response.error
                ?? GatewayRestError.gatewayError(message: "Authentication not successful.")
        @unknown default:
            throw GatewayRestError.gatewayError(message: "Unknown authentication recommendation.")
        }
    }

    // MARK: - Step helpers

    @discardableResult
    private func addStep(_ title: String) -> Int {
        steps.append(PaymentStep(title: title, state: .running, detail: nil))
        return steps.count - 1
    }

    private func completeStep(_ index: Int, detail: String?) {
        guard steps.indices.contains(index) else { return }
        steps[index].state = .success
        steps[index].detail = detail
    }

    private func failCurrentStep(_ error: Error) {
        guard let index = steps.lastIndex(where: { $0.state == .running }) else { return }
        steps[index].state = .failure
        steps[index].detail = error.localizedDescription
    }
}
