//
//  NavigationControllerHost.swift
//  mpgs-sdk-example
//
//  Bridges SwiftUI and UIKit. The EMV 3DS2 SDK presents its native challenge UI on a
//  UINavigationController, so we host the SwiftUI payment form inside one and hand the
//  controller reference to the view model.
//

import SwiftUI
import UIKit

struct NavigationControllerHost: UIViewControllerRepresentable {
    let viewModel: PaymentViewModel

    func makeUIViewController(context: Context) -> UINavigationController {
        let content = ContentView().environmentObject(viewModel)
        let root = UIHostingController(rootView: content)
        let navigationController = UINavigationController(rootViewController: root)
        navigationController.setNavigationBarHidden(true, animated: false)

        // The SDK needs this to present the 3DS2 challenge screens.
        viewModel.navigationController = navigationController

        return navigationController
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {
        // No dynamic updates required.
    }
}
