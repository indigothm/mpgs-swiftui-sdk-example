//
//  ContentView.swift
//  mpgs-sdk-example
//
//  Payment form + step-by-step status log driving the Gateway demo flow.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: PaymentViewModel

    var body: some View {
        NavigationStack {
            Form {
                amountSection
                cardSection
                paySection

                if !viewModel.steps.isEmpty {
                    statusSection
                }

                if let message = viewModel.resultMessage {
                    resultSection(message)
                }
            }
            .navigationTitle("MPGS Demo")
        }
    }

    // MARK: Sections

    private var amountSection: some View {
        Section("Order") {
            HStack {
                Text("Amount")
                Spacer()
                TextField("1.00", text: $viewModel.amount)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            HStack {
                Text("Currency")
                Spacer()
                TextField("AUD", text: $viewModel.currency)
                    .textInputAutocapitalization(.characters)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private var cardSection: some View {
        Section("Card details") {
            TextField("Name on card", text: $viewModel.nameOnCard)
                .textContentType(.name)

            TextField("Card number", text: $viewModel.cardNumber)
                .keyboardType(.numberPad)
                .textContentType(.creditCardNumber)

            HStack {
                TextField("MM", text: $viewModel.expiryMonth)
                    .keyboardType(.numberPad)
                Text("/")
                    .foregroundStyle(.secondary)
                TextField("YY", text: $viewModel.expiryYear)
                    .keyboardType(.numberPad)
                Spacer()
                TextField("CVV", text: $viewModel.cvv)
                    .keyboardType(.numberPad)
                    .frame(width: 70)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    private var paySection: some View {
        Section {
            Button(action: viewModel.pay) {
                HStack {
                    Spacer()
                    if viewModel.isProcessing {
                        ProgressView()
                        Text("Processing…")
                    } else {
                        Text("Pay \(viewModel.currency) \(viewModel.amount)")
                            .fontWeight(.semibold)
                    }
                    Spacer()
                }
            }
            .disabled(!viewModel.canPay)
        }
    }

    private var statusSection: some View {
        Section("Progress") {
            ForEach(viewModel.steps) { step in
                StepRow(step: step)
            }
        }
    }

    private func resultSection(_ message: String) -> some View {
        Section {
            Label {
                Text(message)
            } icon: {
                Image(systemName: viewModel.resultIsSuccess
                      ? "checkmark.seal.fill"
                      : "exclamationmark.triangle.fill")
            }
            .foregroundStyle(viewModel.resultIsSuccess ? .green : .red)
        }
    }
}

private struct StepRow: View {
    let step: PaymentStep

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            icon
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.title)
                if let detail = step.detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
        }
    }

    @ViewBuilder
    private var icon: some View {
        switch step.state {
        case .running:
            ProgressView()
        case .success:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .failure:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PaymentViewModel())
}
