import SwiftUI
import UIKit

/// A tap outside a text field closes the keyboard, on each screen and sheet. Buttons still get their tap.
struct KeyboardCloser: UIViewRepresentable {
    final class Watcher: UIView, UIGestureRecognizerDelegate {
        private weak var watched: UIWindow?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard let window, window !== watched else { return }
            watched = window
            let tap = UITapGestureRecognizer(target: self, action: #selector(close))
            tap.cancelsTouchesInView = false
            tap.delaysTouchesEnded = false
            tap.delegate = self
            window.addGestureRecognizer(tap)
        }
        @objc private func close() { watched?.endEditing(true) }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let one = view {
                if one is UITextField || (one as? UITextView)?.isEditable == true { return false }
                view = one.superview
            }
            return true
        }
        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
    func makeUIView(context: Context) -> Watcher {
        let view = Watcher()
        view.isUserInteractionEnabled = false
        return view
    }
    func updateUIView(_ view: Watcher, context: Context) {}
}
