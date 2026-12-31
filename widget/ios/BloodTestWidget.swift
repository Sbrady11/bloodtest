import SwiftUI
import WidgetKit

struct BloodTestTimelineProvider: TimelineProvider {
    private let appGroupID = "group.local.bloodtest.shared"

    func placeholder(in context: Context) -> BloodTestEntry {
        BloodTestEntry(date: Date(), snapshot: WidgetSnapshot.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (BloodTestEntry) -> Void) {
        let snap = WidgetSnapshot.load(appGroupID: appGroupID) ?? WidgetSnapshot.sample
        completion(BloodTestEntry(date: snap.generatedDate, snapshot: snap))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BloodTestEntry>) -> Void) {
        let snap = WidgetSnapshot.load(appGroupID: appGroupID) ?? WidgetSnapshot.sample
        let next = Calendar.current.date(byAdding: .minute, value: 5, to: Date()) ?? Date().addingTimeInterval(300)
        completion(Timeline(entries: [BloodTestEntry(date: snap.generatedDate, snapshot: snap)], policy: .after(next)))
    }
}

struct BloodTestWidget: Widget {
    let kind: String = "BloodTestWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BloodTestTimelineProvider()) { entry in
            BloodTestWidgetView(entry: entry)
        }
        .configurationDisplayName("BloodTest Agent Telemetry")
        .description("Live coding-agent session friction, tool errors, and spend.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct BloodTestWidgetBundle: WidgetBundle {
    var body: some Widget {
        BloodTestWidget()
    }
}
