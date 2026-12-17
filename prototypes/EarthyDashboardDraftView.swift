// Design-only SwiftUI dashboard. All displayed numbers are fictional.
// NOT connected to Loop, a CGM, a pump, or an insulin delivery target.
// Production integration would need verified pump-reported basal status and freshness,
// real glucose timestamps, full prediction access, and all existing safety alerts.
import SwiftUI
import Charts

private struct DemoGlucosePoint: Identifiable {
    var id: Int { minute }
    let minute: Int
    let glucose: Double
}

struct EarthyDashboardDraftView: View {
    @AppStorage("weeklyDraft.appearance") private var appearance = "System"
    @AppStorage("weeklyDraft.accent") private var accent = "Sage"
    @AppStorage("weeklyDraft.customRed") private var red = 0.33
    @AppStorage("weeklyDraft.customGreen") private var green = 0.48
    @AppStorage("weeklyDraft.customBlue") private var blue = 0.37
    @Environment(\.colorScheme) private var scheme
    @State private var fullPrediction = false
    @State private var showHistory = false
    @State private var showWeeklyDraft = false
    @State private var showInjectionLog = false
    @State private var showInjectionPatterns = false
    @State private var showTherapyReview = false
    @State private var lastDemoReviewDate: Date?
    @State private var lastDemoDecision: String?
    @State private var injectionTime = Date()
    @State private var demoInjectionDates: [Date] = []

    // Synthetic chart points; never replace with a clinical calculation in this preview.
    private let recent = [DemoGlucosePoint(minute: -180, glucose: 105), .init(minute: -150, glucose: 112), .init(minute: -120, glucose: 132), .init(minute: -90, glucose: 146), .init(minute: -60, glucose: 136), .init(minute: -30, glucose: 125), .init(minute: 0, glucose: 118)]
    private let forecast = [DemoGlucosePoint(minute: 0, glucose: 118), .init(minute: 30, glucose: 111), .init(minute: 60, glucose: 104), .init(minute: 120, glucose: 99), .init(minute: 180, glucose: 96), .init(minute: 240, glucose: 94), .init(minute: 300, glucose: 93), .init(minute: 360, glucose: 92)]
    private var theme: Color {
        switch accent {
        case "Olive": return Color(red: 0.43, green: 0.46, blue: 0.25)
        case "Forest": return Color(red: 0.22, green: 0.39, blue: 0.30)
        case "Terracotta": return Color(red: 0.72, green: 0.34, blue: 0.23)
        case "Warm stone": return Color(red: 0.52, green: 0.43, blue: 0.34)
        case "Slate": return Color(red: 0.31, green: 0.40, blue: 0.43)
        case "Custom": return Color(red: red, green: green, blue: blue)
        default: return Color(red: 0.33, green: 0.48, blue: 0.37)
        }
    }
    private var preferredScheme: ColorScheme? {
        appearance == "Dark" ? .dark : appearance == "Light" ? .light : nil
    }
    private var canvas: Color {
        scheme == .dark ? Color(red: 0.10, green: 0.11, blue: 0.10) : Color(red: 0.96, green: 0.95, blue: 0.92)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Label("Demo only — no live data or insulin delivery", systemImage: "exclamationmark.shield")
                        .font(.caption).foregroundStyle(.orange)
                    panel {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("118").font(.system(size: 48, weight: .semibold, design: .rounded)).monospacedDigit()
                            Image(systemName: "arrow.right").font(.title2).foregroundStyle(.secondary)
                            Text("mg/dL").foregroundStyle(.secondary)
                        }
                        Text("Current glucose • sample").font(.caption).foregroundStyle(.secondary)
                        Divider()
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Current basal").font(.subheadline).foregroundStyle(.secondary)
                                Text("0.65 U/hr").font(.title2.bold()).monospacedDigit()
                                Text("Temporary basal • sample").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("Scheduled basal").font(.caption).foregroundStyle(.secondary)
                                Text("0.80 U/hr").font(.subheadline.monospacedDigit())
                            }
                        }
                    }
                    panel {
                        HStack {
                            Text("Glucose").font(.headline)
                            Spacer()
                            Text("Eventually 92 mg/dL").font(.caption.weight(.semibold))
                        }
                        Chart {
                            ForEach(recent) { point in
                                LineMark(x: .value("Minutes", point.minute), y: .value("mg/dL", point.glucose), series: .value("Source", "Measured"))
                                    .foregroundStyle(theme).lineStyle(StrokeStyle(lineWidth: 2.5))
                                PointMark(x: .value("Minutes", point.minute), y: .value("mg/dL", point.glucose))
                                    .foregroundStyle(theme).symbolSize(18)
                            }
                            ForEach(forecast.filter { fullPrediction || $0.minute <= 60 }) { point in
                                LineMark(x: .value("Minutes", point.minute), y: .value("mg/dL", point.glucose), series: .value("Source", "Predicted"))
                                    .foregroundStyle(Color.secondary).lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 5]))
                            }
                            RuleMark(x: .value("Now", 0)).foregroundStyle(Color.secondary.opacity(0.7))
                            ForEach(Array(demoInjectionDates.enumerated()), id: \.offset) { entry in
                                let elapsedMinutes = Int(entry.element.timeIntervalSinceNow / 60)
                                if (-180...0).contains(elapsedMinutes) {
                                    RuleMark(x: .value("Demo injection", elapsedMinutes))
                                        .foregroundStyle(Color.secondary).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [2, 3]))
                                        .annotation(position: .top) { Image(systemName: "syringe").font(.caption) }
                                }
                            }
                        }
                        .chartXScale(domain: -180...(fullPrediction ? 360 : 60))
                        .chartYScale(domain: 60.0...180.0)
                        .chartXAxis {
                            AxisMarks(values: fullPrediction ? [-180, -60, 0, 120, 240, 360] : [-180, -120, -60, 0, 60]) { value in
                                AxisGridLine()
                                if let minutes = value.as(Int.self) {
                                    AxisValueLabel { Text(minutes == 0 ? "Now" : (minutes > 0 ? "+\(minutes / 60)h" : "\(minutes / 60)h")) }
                                }
                            }
                        }
                        .frame(height: 180)
                        HStack(spacing: 16) {
                            Label("Measured", systemImage: "circle.fill").foregroundStyle(theme)
                            Label("Predicted", systemImage: "line.diagonal").foregroundStyle(.secondary)
                        }.font(.caption)
                        Button(fullPrediction ? "Show recent glucose" : "View full prediction") { fullPrediction.toggle() }
                            .font(.subheadline.weight(.medium))
                    }
                    HStack(spacing: 12) {
                        panel { Text("Active insulin").font(.caption).foregroundStyle(.secondary); Text("0.9 U").font(.title3.bold()).monospacedDigit() }
                        panel { Text("Active carbs").font(.caption).foregroundStyle(.secondary); Text("8 g").font(.title3.bold()).monospacedDigit() }
                    }
                    panel {
                        HStack {
                            Label("Injection log", systemImage: "syringe").font(.headline)
                            Spacer()
                            Button("Log injection") { injectionTime = Date(); showInjectionLog = true }
                                .font(.subheadline.weight(.semibold))
                        }
                        if let last = demoInjectionDates.max() {
                            TimelineView(.periodic(from: .now, by: 60)) { context in
                                let hours = max(0, Int(context.date.timeIntervalSince(last) / 3600))
                                Text("\(hours / 24)d \(hours % 24)h since last demo injection")
                                    .font(.title3.weight(.semibold)).monospacedDigit()
                            }
                            Text(last, format: .dateTime.month().day().hour().minute())
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("No demo injection logged").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Text("Elapsed time only — not a prediction of medication effect. Never changes insulin settings.")
                            .font(.caption).foregroundStyle(.secondary)
                        Divider()
                        Button { showInjectionPatterns = true } label: { Label("View injection patterns", systemImage: "chart.bar.xaxis") }
                    }
                    panel {
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            let next = nextSaturdayReview(from: context.date)
                            HStack {
                                Label("Saturday therapy review", systemImage: "calendar.badge.clock").font(.headline)
                                Spacer()
                                if Calendar.current.isDate(next, inSameDayAs: context.date) {
                                    Text("Due today").font(.caption.weight(.semibold)).foregroundStyle(.orange)
                                } else {
                                    Text(next, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day()).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        if let decision = lastDemoDecision { Text("Last demo decision: " + decision).font(.caption).foregroundStyle(.secondary) }
                        Button { showTherapyReview = true } label: { Label("Review therapy trends", systemImage: "chart.line.uptrend.xyaxis") }
                        Text("Weekly review calendar only. No notifications, proposed doses, or automatic settings changes in this preview.").font(.caption).foregroundStyle(.secondary)
                        Divider()
                        Button { showWeeklyDraft = true } label: { Label("Weekly therapy settings", systemImage: "calendar") }
                        Divider()
                        Button { showHistory = true } label: { Label("Insulin delivery history", systemImage: "clock.arrow.circlepath") }
                    }
                }.padding(16)
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle("Overview")
            .sheet(isPresented: $showWeeklyDraft) { WeeklyTherapyDraftView() }
            .sheet(isPresented: $showInjectionPatterns) { InjectionPatternsDraftView(theme: theme) }
            .sheet(isPresented: $showTherapyReview) {
                TherapyTrendReviewDraftView(theme: theme) { decision in
                    lastDemoReviewDate = Date()
                    lastDemoDecision = decision
                }
            }
            .sheet(isPresented: $showInjectionLog) {
                NavigationStack {
                    Form {
                        Section {
                            DatePicker("Injection date and time", selection: $injectionTime, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                            Button("Save demo injection") {
                                demoInjectionDates.append(injectionTime)
                                showInjectionLog = false
                            }.disabled(injectionTime > Date())
                        } footer: {
                            Text("Simulation only. Do not enter real medication records. Nothing is sent to Loop or stored after the app closes.")
                        }
                        if !demoInjectionDates.isEmpty {
                            Section("Recent demo entries") {
                                ForEach(demoInjectionDates.indices.reversed(), id: \.self) { i in
                                    Text(demoInjectionDates[i], format: .dateTime.month().day().hour().minute())
                                }
                                Button("Clear demo entries", role: .destructive) { demoInjectionDates.removeAll() }
                            }
                        }
                    }
                    .navigationTitle("Injection log")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showInjectionLog = false } } }
                }
            }
            .sheet(isPresented: $showHistory) {
                NavigationStack {
                    ContentUnavailableView("Delivery history", systemImage: "clock.arrow.circlepath", description: Text("This prototype is not connected to a pump. Production history must remain available here."))
                        .navigationTitle("Insulin delivery")
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showHistory = false } } }
                }
            }
        }
        .tint(theme)
        .preferredColorScheme(preferredScheme)
    }

    private func nextSaturdayReview(from date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let weekday = calendar.component(.weekday, from: date) // Sunday = 1; Saturday = 7
        var daysUntil = (7 - weekday + 7) % 7
        if daysUntil == 0, let last = lastDemoReviewDate, calendar.isDate(last, inSameDayAs: date) { daysUntil = 7 }
        return calendar.date(byAdding: .day, value: daysUntil, to: calendar.startOfDay(for: date)) ?? date
    }

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}


// Retrospective example only: two fictional complete seven-day cycles.
// No pharmacokinetic model, effect estimate, or insulin recommendations.
private struct DemoCycleDay: Identifiable {
    let id: Int
    let day: Int
    let inRange: Double
    let totalInsulin: Double
}

private struct DemoDayComparison: Identifiable {
    var id: Int { day }
    let day: Int
    let averageInRange: Double
    let averageTotalInsulin: Double
    let count: Int
}

private struct InjectionPatternsDraftView: View {
    @Environment(\.dismiss) private var dismiss
    let theme: Color
    private let samples: [DemoCycleDay] = [
        .init(id: 0, day: 0, inRange: 79, totalInsulin: 18),
        .init(id: 1, day: 1, inRange: 74, totalInsulin: 17),
        .init(id: 2, day: 2, inRange: 81, totalInsulin: 19),
        .init(id: 3, day: 3, inRange: 77, totalInsulin: 18),
        .init(id: 4, day: 4, inRange: 82, totalInsulin: 20),
        .init(id: 5, day: 5, inRange: 76, totalInsulin: 18),
        .init(id: 6, day: 6, inRange: 80, totalInsulin: 19),
        .init(id: 7, day: 0, inRange: 76, totalInsulin: 20),
        .init(id: 8, day: 1, inRange: 82, totalInsulin: 19),
        .init(id: 9, day: 2, inRange: 75, totalInsulin: 18),
        .init(id: 10, day: 3, inRange: 80, totalInsulin: 20),
        .init(id: 11, day: 4, inRange: 78, totalInsulin: 19),
        .init(id: 12, day: 5, inRange: 83, totalInsulin: 17),
        .init(id: 13, day: 6, inRange: 77, totalInsulin: 18)
    ]
    private var comparison: [DemoDayComparison] {
        (0...6).compactMap { day in
            let rows = samples.filter { $0.day == day }
            guard !rows.isEmpty else { return nil }
            let n = Double(rows.count)
            return DemoDayComparison(day: day, averageInRange: rows.map(\.inRange).reduce(0,+) / n, averageTotalInsulin: rows.map(\.totalInsulin).reduce(0,+) / n, count: rows.count)
        }
    }
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Fictional demonstration data", systemImage: "exclamationmark.shield").foregroundStyle(.orange)
                    Text("Two sample cycles. Day 0 means the first 24 hours after a recorded injection. These charts do not establish a medication effect or advise dose or timing changes.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Average time in range (%)") {
                    Chart(comparison) { item in
                        BarMark(x: .value("Day", String(item.day)), y: .value("Percent", item.averageInRange))
                            .foregroundStyle(theme).cornerRadius(4)
                    }.chartYScale(domain: 0.0...100.0).frame(height: 160)
                }
                Section("Average daily insulin delivered (U)") {
                    Chart(comparison) { item in
                        LineMark(x: .value("Day", String(item.day)), y: .value("Total U", item.averageTotalInsulin))
                            .foregroundStyle(theme).symbol(.circle)
                    }.chartYScale(domain: 0.0...25.0).frame(height: 150)
                }
                Section("Daily comparison") {
                    ForEach(comparison) { item in
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Day \(item.day)").font(.headline)
                                Text("\(item.day * 24)–\((item.day + 1) * 24) hours · \(item.count) sample days").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(item.averageInRange, specifier: "%.0f")%")
                            Text("\(item.averageTotalInsulin, specifier: "%.1f") U").foregroundStyle(.secondary)
                        }.monospacedDigit()
                    }
                }
                Section {
                    Text("A production report needs verified glucose coverage, delivered insulin data, correct injection timestamps, incomplete-cycle handling and clinician review. Meals, activity, illness and other factors can affect the patterns.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Injection patterns")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(theme)
    }
}


// Pure review workflow; does not compute, recommend, or apply insulin settings.
private struct TherapyTrendReviewDraftView: View {
    @Environment(\.dismiss) private var dismiss
    let theme: Color
    let onDemoDecision: (String) -> Void
    @State private var confirmDemoApproval = false
    @State private var showPatterns = false
    @State private var showWeeklyDraft = false
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Review only — no live therapy changes", systemImage: "exclamationmark.shield")
                        .foregroundStyle(.orange)
                    Text("This is a demonstration screen. It organizes the evidence needed for a clinical review, not suggested dose values.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Basal rates") {
                    reviewRow("Overnight and fasting glucose", detail: "Repeated glucose trends, delivered basal, suspensions and data coverage.")
                    reviewRow("Scheduled versus delivered basal", detail: "Compare verified pump records with the settings that were active at the time.")
                }
                Section("Insulin sensitivity") {
                    reviewRow("Correction history", detail: "Observed glucose changes following corrections, with insulin-on-board and other confounders documented.")
                }
                Section("Carb ratios") {
                    reviewRow("Meal history", detail: "Post-meal glucose, logged carbohydrates, bolus history and meal timing.")
                }
                Section("Injection context") {
                    Button { showPatterns = true } label: { Label("View example injection patterns", systemImage: "chart.bar.xaxis") }
                    Text("Elapsed time supports comparisons only. It does not determine insulin requirements.").font(.footnote).foregroundStyle(.secondary)
                }
                Section("Saturday approval — demonstration") {
                    Text("Current settings: not connected").font(.subheadline)
                    Text("Proposed settings: none").font(.subheadline)
                    Button("Approve demo review") { confirmDemoApproval = true }
                    Button("Decline demo review") { onDemoDecision("Declined"); dismiss() }
                    Text("In a validated future workflow, approval would require a specific, clinician-reviewed proposal. These demo choices do not save or apply therapy settings.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Prepare for review") {
                    TextField("Fictional review notes", text: $notes, axis: .vertical).lineLimit(3...6)
                    Button { showWeeklyDraft = true } label: { Label("Open weekly settings draft", systemImage: "calendar") }
                    Text("No actual settings are suggested, saved or applied. Real therapy changes require clinician review, verified data and appropriate technical validation.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Therapy trend review")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .confirmationDialog("Record demo approval?", isPresented: $confirmDemoApproval, titleVisibility: .visible) {
                Button("Record demo decision") { onDemoDecision("Acknowledged — no changes"); dismiss() }
                Button("Cancel", role: .cancel) {}
            } message: { Text("No proposed or actual insulin settings will change.") }
            .sheet(isPresented: $showPatterns) { InjectionPatternsDraftView(theme: theme) }
            .sheet(isPresented: $showWeeklyDraft) { WeeklyTherapyDraftView() }
        }.tint(theme)
    }

    private func reviewRow(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.subheadline.weight(.medium))
            Text(detail).font(.caption).foregroundStyle(.secondary)
            Label("Verified historical data not connected", systemImage: "info.circle").font(.caption).foregroundStyle(.secondary)
        }
    }
}

#Preview { EarthyDashboardDraftView() }
