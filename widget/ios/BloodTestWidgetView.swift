import SwiftUI
import WidgetKit

struct BloodTestEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct BloodTestWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BloodTestEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemLarge:
            largeView
        default:
            mediumView
        }
    }

    private func dotColor(_ severity: String) -> Color {
        switch severity {
        case "critical", "high": return Color(red: 0.86, green: 0.15, blue: 0.15)
        case "medium": return Color(red: 0.71, green: 0.33, blue: 0.04)
        default: return Color(red: 0.07, green: 0.52, blue: 0.37)
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("BloodTest").font(.caption.weight(.semibold))
                Spacer()
                if entry.snapshot.active_sessions > 0 {
                    Circle().fill(Color(red: 0.07, green: 0.52, blue: 0.37)).frame(width: 7, height: 7)
                }
            }
            Spacer()
            Text("\(entry.snapshot.frustrated_sessions)/\(entry.snapshot.total_sessions)")
                .font(.system(size: 28, weight: .bold).monospacedDigit())
                .foregroundStyle(entry.snapshot.frustrated_sessions > 0 ? Color(red: 0.86, green: 0.15, blue: 0.15) : .primary)
            Text("Flagged sessions")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(String(format: "%d err  $%.2f", entry.snapshot.total_tool_errors, entry.snapshot.total_cost_usd))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .containerBackground(.background, for: .widget)
    }

    private var mediumView: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("BloodTest").font(.caption.weight(.semibold))
                Spacer()
                Text("\(entry.snapshot.frustrated_sessions)/\(entry.snapshot.total_sessions)")
                    .font(.system(size: 26, weight: .bold).monospacedDigit())
                    .foregroundStyle(entry.snapshot.frustrated_sessions > 0 ? Color(red: 0.86, green: 0.15, blue: 0.15) : .primary)
                Text("Flagged")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(String(format: "%.1f%% tool err", entry.snapshot.error_rate_pct))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(String(format: "$%.2f", entry.snapshot.total_cost_usd))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(width: 112, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                ForEach(entry.snapshot.recent_sessions.prefix(4)) { item in
                    HStack(spacing: 6) {
                        Circle().fill(dotColor(item.severity)).frame(width: 7, height: 7)
                        Text(item.title)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer()
                        Text(item.frustration_pct >= 25 ? "\(item.frustration_pct)%" : "ok")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .containerBackground(.background, for: .widget)
    }

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("BloodTest").font(.headline)
                Spacer()
                Text(String(format: "$%.2f", entry.snapshot.total_cost_usd))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("\(entry.snapshot.frustrated_sessions)").font(.title2.bold().monospacedDigit())
                    Text("Flagged").font(.caption2).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading) {
                    Text("\(entry.snapshot.silent_thrash_sessions)").font(.title2.bold().monospacedDigit())
                    Text("Silent thrash").font(.caption2).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading) {
                    Text("\(entry.snapshot.total_tool_errors)").font(.title2.bold().monospacedDigit())
                    Text("Tool errors").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Divider()
            ForEach(entry.snapshot.recent_sessions.prefix(5)) { item in
                HStack(spacing: 8) {
                    Circle().fill(dotColor(item.severity)).frame(width: 7, height: 7)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.title).font(.caption.weight(.medium)).lineLimit(1)
                        Text("\(item.turns_count) turns  \(item.tool_errors) errors")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(item.frustration_pct >= 25 ? "\(item.frustration_pct)%" : "ok")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(dotColor(item.severity))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .containerBackground(.background, for: .widget)
    }
}
