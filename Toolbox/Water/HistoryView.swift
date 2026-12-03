import SwiftUI
import Charts
import Combine

/// Whether the day label takes the singular. French counts zero with the
/// singular ("0 sur 0 jour"); German, English and Spanish use the plural from
/// zero upwards ("0 von 0 Tagen", "0 of 0 days", "0 de 0 días").
func dayCountIsSingular(_ count: Int) -> Bool {
    if count == 0 {
        return Locale.current.language.languageCode?.identifier == "fr"
    }
    return count == 1
}

struct HistoryView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(WaterStore.Key.goal, store: WaterStore.defaults) private var goal = 2000
    @State private var days: [WaterStore.DayEntry] = []

    private var stats: WaterStore.Statistics {
        WaterStore.statistics(of: days, goal: goal)
    }

    private var goalReachedText: LocalizedStringKey {
        let count = stats.trackedDays.count
        if dayCountIsSingular(count) {
            return "\(stats.goalsReached) of \(count) day"
        }
        return "\(stats.goalsReached) of \(count) days"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Chart {
                        ForEach(days) { d in
                            BarMark(x: .value("Day", d.date, unit: .day),
                                    y: .value("ml", d.ml))
                                .foregroundStyle(d.ml >= goal ? Color.green : Color.blue)
                        }
                        RuleMark(y: .value("Goal", goal))
                            .foregroundStyle(.secondary)
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.day().month(.defaultDigits))
                        }
                    }
                    .frame(height: 220)
                    .padding(.vertical, 8)
                } header: {
                    Text("Last 30 days")
                } footer: {
                    Text("Green = daily goal reached. Dashed line = goal (\(goal) ml).")
                }

                Section {
                    statRow("Average", "\(stats.averageML) ml")
                    statRow("Goal reached", goalReachedText)
                    statRow("Best day", "\(stats.bestML) ml")
                } header: {
                    Text("Statistics")
                } footer: {
                    Text("Only days with an entry are counted.")
                }

                Section("Days") {
                    if stats.trackedDays.isEmpty {
                        Text("No entries yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(stats.trackedDays.reversed()) { d in
                            HStack {
                                Text(d.date, format: .dateTime.weekday(.abbreviated).day().month())
                                Spacer()
                                Text("\(d.ml) ml").monospacedDigit()
                                Image(systemName: d.ml >= goal ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(d.ml >= goal ? .green : .secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .macSettingsToolbar()
            .onAppear(perform: refresh)
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refresh() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .syncDidApplyRemote)) { _ in
                refresh()
            }
            .onReceive(NotificationCenter.default.publisher(for: .waterStoreDidChange)) { _ in
                refresh()
            }
        }
    }

    private func statRow(_ title: LocalizedStringKey, _ value: LocalizedStringKey) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }

    private func refresh() { days = WaterStore.lastDays(30) }
}
