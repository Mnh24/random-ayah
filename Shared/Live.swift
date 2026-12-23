import ActivityKit
import Foundation

/// The next prayer on the Lock Screen and in the Dynamic Island.
struct PrayerActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// The key of the prayer, and its name in the language of the app.
        var icon: String, name: String, clock: String, place: String, note: String
        var from: Date, to: Date
        var rightToLeft: Bool
    }
}
