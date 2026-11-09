//
//  SheetDismissAttemptRepresentable.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 07.11.2026.
//

import SwiftUI
import UIKit

struct SheetDismissAttemptRepresentable: UIViewControllerRepresentable {
    var isEnabled: Bool
    var onAttempt: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onAttempt: onAttempt)
    }

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .clear
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        context.coordinator.onAttempt = onAttempt
        guard isEnabled else { return }
        DispatchQueue.main.async {
            if let presentationController = uiViewController.parent?.presentationController ?? uiViewController.presentationController {
                presentationController.delegate = context.coordinator
            }
        }
    }

    final class Coordinator: NSObject, UIAdaptivePresentationControllerDelegate {
        var onAttempt: () -> Void

        init(onAttempt: @escaping () -> Void) {
            self.onAttempt = onAttempt
        }

        func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
            onAttempt()
        }
    }
}
