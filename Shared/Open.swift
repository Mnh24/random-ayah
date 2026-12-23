import AppIntents
import SwiftUI
import WidgetKit

extension Notification.Name { static let goTo = Notification.Name("goTo") }

/// Opens a part of the app, from the buttons of the Lock Screen and the Control Center.
struct OpenPart: AppIntent {
    static let title: LocalizedStringResource = "القرآن الكريم"
    static let openAppWhenRun = true
    static let isDiscoverable = false
    @Parameter(title: "Part") var part: String

    init() { part = "read" }
    init(_ part: String) { self.part = part }

    @MainActor func perform() async throws -> some IntentResult {
        // The app may only be starting, so the wish is also kept until it is ready
        UserDefaults.standard.set(part, forKey: "goTo")
        NotificationCenter.default.post(name: .goTo, object: part)
        return .result()
    }
}
