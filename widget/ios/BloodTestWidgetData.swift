import Foundation

/// Mirrors `bloodtest`'s `widget.json` schema (`widget.blood`) so macOS & iOS
/// WidgetKit extensions read the exact snapshot synced by `bloodtest --widget-sync`.
struct WidgetSessionItem: Codable, Identifiable, Equatable {
    let session_id: String
    let title: String
    let harness: String
    let severity: String
    let frustration_pct: Int
    let turns_count: Int
    let tool_errors: Int
    let cost_usd: Double
    let updated_at: String
    let is_active: Bool

    var id: String { session_id }
}

struct WidgetSnapshot: Codable, Equatable {
    let version: Int
    let generated_unix_s: Int64
    let total_sessions: Int
    let active_sessions: Int
    let frustrated_sessions: Int
    let high_frustration_sessions: Int
    let silent_thrash_sessions: Int
    let total_tool_calls: Int
    let total_tool_errors: Int
    let error_rate_pct: Double
    let total_cost_usd: Double
    let top_trigger: String
    let recent_sessions: [WidgetSessionItem]

    var generatedDate: Date {
        Date(timeIntervalSince1970: TimeInterval(generated_unix_s))
    }

    static func load(appGroupID: String) -> WidgetSnapshot? {
        let fm = FileManager.default
        if let container = fm.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            let url = container.appendingPathComponent("widget.json")
            if let data = try? Data(contentsOf: url),
               let snap = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
                return snap
            }
        }
        let home = fm.homeDirectoryForCurrentUser
        let fallback = home.appendingPathComponent(".config/bloodtest/widget.json")
        if let data = try? Data(contentsOf: fallback),
           let snap = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
            return snap
        }
        return nil
    }

    static let sample = WidgetSnapshot(
        version: 1,
        generated_unix_s: Int64(Date().timeIntervalSince1970),
        total_sessions: 42,
        active_sessions: 2,
        frustrated_sessions: 6,
        high_frustration_sessions: 2,
        silent_thrash_sessions: 5,
        total_tool_calls: 1840,
        total_tool_errors: 71,
        error_rate_pct: 3.9,
        total_cost_usd: 142.50,
        top_trigger: "trace:retry_loop",
        recent_sessions: [
            WidgetSessionItem(
                session_id: "demo-1",
                title: "Refactor checkout session caching",
                harness: "omp",
                severity: "high",
                frustration_pct: 78,
                turns_count: 14,
                tool_errors: 9,
                cost_usd: 6.40,
                updated_at: "2026-12-31T10:00:00Z",
                is_active: true
            ),
            WidgetSessionItem(
                session_id: "demo-2",
                title: "Add FTS5 search index",
                harness: "claude",
                severity: "none",
                frustration_pct: 0,
                turns_count: 5,
                tool_errors: 0,
                cost_usd: 1.15,
                updated_at: "2026-12-31T09:50:00Z",
                is_active: false
            ),
        ]
    )
}
