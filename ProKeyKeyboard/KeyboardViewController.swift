import UIKit
import SwiftUI

class KeyboardViewController: UIInputViewController {
    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        let keyboardView = KeyboardView(
            textDocumentProxy: self.textDocumentProxy,
            needsInputModeSwitchKey: self.needsInputModeSwitchKey,
            advanceToNextInputMode: { [weak self] in
                self?.advanceToNextInputMode()
            }
        )
        
        let hostingController = UIHostingController(rootView: keyboardView)
        hostingController.view.translatesAutoresizingMaskIntoConstraints = false
        hostingController.view.backgroundColor = .clear
        
        addChild(hostingController)
        view.addSubview(hostingController.view)
        hostingController.didMove(toParent: self)
        
        NSLayoutConstraint.activate([
            hostingController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hostingController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hostingController.view.topAnchor.constraint(equalTo: view.topAnchor),
            hostingController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateKeyboardHeight()
    }
    
    private func updateKeyboardHeight() {
        if heightConstraint == nil {
            let constraint = NSLayoutConstraint(
                item: view!,
                attribute: .height,
                relatedBy: .equal,
                toItem: nil,
                attribute: .notAnAttribute,
                multiplier: 1.0,
                constant: 270
            )
            constraint.priority = .required
            view.addConstraint(constraint)
            heightConstraint = constraint
        }
    }
}
