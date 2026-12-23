import ActivityKit
import SwiftUI
import WidgetKit

struct PrayerLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrayerActivity.self) { context in
            let s = context.state
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: s.icon).font(.title2).foregroundStyle(mint).frame(width: 46, height: 46).background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(s.name) · \(s.clock)").font(.headline)
                        Text(s.place).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    left(s, context.isStale).font(.system(size: 28, weight: .bold)).foregroundStyle(mint).frame(maxWidth: 130, alignment: .trailing)
                }
                if !context.isStale { ProgressView(timerInterval: s.from...s.to, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }).tint(mint) }
            }
            .foregroundStyle(.white)
            .padding(16)
            .environment(\.layoutDirection, s.rightToLeft ? .rightToLeft : .leftToRight)
            .activityBackgroundTint(Color(red: 0.03, green: 0.17, blue: 0.16))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(s.name, systemImage: s.icon).font(.headline).foregroundStyle(mint).padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) { Text(s.clock).font(.title3.bold()).padding(.trailing, 6) }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        left(s, context.isStale).font(.system(size: 34, weight: .bold)).multilineTextAlignment(.center)
                        if !context.isStale { ProgressView(timerInterval: s.from...s.to, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() }).tint(mint) }
                        Text(s.place).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: s.icon).foregroundStyle(mint)
            } compactTrailing: {
                left(s, context.isStale).font(.caption.weight(.semibold)).foregroundStyle(mint).frame(maxWidth: 58, alignment: .trailing)
            } minimal: {
                Image(systemName: s.icon).foregroundStyle(mint)
            }
            .keylineTint(mint)
            .widgetURL(URL(string: "quranapp://daily/0"))
        }
    }
    private var mint: Color { Color(red: 0.49, green: 0.94, blue: 0.78) }
    /// The time that is left, or at its time a word for it.
    @ViewBuilder private func left(_ s: PrayerActivity.ContentState, _ over: Bool) -> some View {
        if over { Text(s.note).lineLimit(1).minimumScaleFactor(0.5) } else { Text(timerInterval: s.from...s.to, countsDown: true).monospacedDigit().multilineTextAlignment(.trailing).lineLimit(1) }
    }
}
