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
                    }
                    panel {
                        Button { showWeeklyDraft = true } label: { Label("Weekly therapy settings", systemImage: "calendar") }
                        Divider()
                        Button { showHistory = true } label: { Label("Insulin delivery history", systemImage: "clock.arrow.circlepath") }
                    }
                }.padding(16)
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle("Overview")
            .sheet(isPresented: $showWeeklyDraft) { WeeklyTherapyDraftView() }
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

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}

#Preview { EarthyDashboardDraftView() }
