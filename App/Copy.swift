import SwiftUI
import UIKit

/// A small button that copies a text, and shows for a moment that it did.
struct CopyButton: View {
    let text: () -> String
    var titled = false
    @State private var done = false

    init(_ text: @autoclosure @escaping () -> String, titled: Bool = false) {
        self.text = text
        self.titled = titled
    }
    var body: some View {
        Button {
            UIPasteboard.general.string = text().trimmingCharacters(in: .whitespacesAndNewlines)
            withAnimation { done = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation { done = false } }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: done ? "checkmark" : "doc.on.doc").contentTransition(.symbolEffect(.replace))
                if titled { Text(tr(done ? "copied" : "copy")) }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(done ? Color.deepInk : .white)
            .padding(.horizontal, titled ? 14 : 0)
            .frame(minWidth: 34, minHeight: 34)
            .background(done ? AnyShapeStyle(Color.mintAccent) : AnyShapeStyle(.white.opacity(0.14)), in: Capsule())
            .padding(5).contentShape(Rectangle()).padding(-5)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: done) { _, new in new }
        .accessibilityLabel(tr(done ? "copied" : "copy"))
    }
}
