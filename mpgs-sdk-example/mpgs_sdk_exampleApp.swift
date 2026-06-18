//
//  mpgs_sdk_exampleApp.swift
//  mpgs-sdk-example
//
//  Created by Elliot Tikhomirov on 18/6/2026.
//

import SwiftUI
import UIKit
import Gateway

/// Initializes the Gateway SDK at launch, as recommended by the SDK docs.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        GatewaySDK.shared.initialize(
            merchantId: GatewayConfig.merchantId,
            region: GatewayConfig.region
        )
        return true
    }
}

@main
struct mpgs_sdk_exampleApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = PaymentViewModel()

    var body: some Scene {
        WindowGroup {
            NavigationControllerHost(viewModel: viewModel)
                .ignoresSafeArea()
        }
    }
}
