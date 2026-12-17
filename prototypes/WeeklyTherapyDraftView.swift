// Standalone SwiftUI design prototype. NOT a medical device or Loop integration.
// Use synthetic data only. Do not add this file to an insulin-delivery target.
// Only appearance preferences persist; no therapy data, pump, CGM or dosing APIs.
import SwiftUI
import UIKit

private struct DraftTimeBlock: Identifiable {
    var id = UUID()
    var time = "00:00"
    var value = ""
}

private struct DraftDay {
    var basal = [DraftTimeBlock()]
    var sensitivity = [DraftTimeBlock()]
    var carbRatio = [DraftTimeBlock()]
}

private enum DraftAppearance: String, CaseIterable, Identifiable {
    case system = "System", light = "Light", dark = "Dark"
    var id: String { rawValue }
    var scheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

private enum DraftAccent: String, CaseIterable, Identifiable {
    case sage = "Sage", olive = "Olive", forest = "Forest", clay = "Terracotta", stone = "Warm stone", slate = "Slate", custom = "Custom"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .sage: return Color(red: 0.33, green: 0.48, blue: 0.37)
        case .olive: return Color(red: 0.43, green: 0.46, blue: 0.25)
        case .forest: return Color(red: 0.22, green: 0.39, blue: 0.30)
        case .stone: return Color(red: 0.52, green: 0.43, blue: 0.34)
        case .slate: return Color(red: 0.31, green: 0.40, blue: 0.43)
        case .clay: return Color(red: 0.72, green: 0.34, blue: 0.23)
        case .custom: return Color(red: 0.33, green: 0.48, blue: 0.37)
        }
    }
}

struct WeeklyTherapyDraftView: View {
    private let weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    @State private var selection = 0
    @State private var days = Array(repeating: DraftDay(), count: 7)
    @State private var showCopyConfirmation = false
    @State private var showAppearance = false
    @AppStorage("weeklyDraft.appearance") private var appearance = DraftAppearance.system.rawValue
    @AppStorage("weeklyDraft.accent") private var accent = DraftAccent.sage.rawValue
    @AppStorage("weeklyDraft.customRed") private var red = 0.33
    @AppStorage("weeklyDraft.customGreen") private var green = 0.48
    @AppStorage("weeklyDraft.customBlue") private var blue = 0.37

    private var selectedAccent: Color {
        if accent == DraftAccent.custom.rawValue { return Color(red: red, green: green, blue: blue) }
        return (DraftAccent(rawValue: accent) ?? .sage).color
    }
    private var canvas: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.10, green: 0.11, blue: 0.10, alpha: 1)
                : UIColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
        })
    }
    private var customColor: Binding<Color> {
        Binding(get: { Color(red: red, green: green, blue: blue) }, set: { newColor in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            if UIColor(newColor).getRed(&r, green: &g, blue: &b, alpha: &a) {
                red = Double(r); green = Double(g); blue = Double(b)
                accent = DraftAccent.custom.rawValue
            }
        })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Simulation only — no insulin delivery", systemImage: "exclamationmark.shield")
                        .foregroundStyle(.orange)
                    Text("Use fictional values. Nothing is applied to Loop or a pump.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Picker("Edit day", selection: $selection) {
                        ForEach(weekdays.indices, id: \.self) { index in
                            Text(String(weekdays[index].prefix(3))).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(weekdays[selection]).font(.headline)
                }
                DraftScheduleEditor(title: "Basal rate", unit: "U/hr", rows: $days[selection].basal)
                DraftScheduleEditor(title: "Insulin sensitivity", unit: "mg/dL/U", rows: $days[selection].sensitivity)
                DraftScheduleEditor(title: "Carb ratio", unit: "g/U", rows: $days[selection].carbRatio)
                Section {
                    Button { showCopyConfirmation = true } label: {
                        Label("Copy this day to all days", systemImage: "square.on.square")
                    }
                } footer: {
                    Text("Draft values are in memory only. No automatic switching or clinical calculations.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(canvas)
            .navigationTitle("Weekly settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAppearance = true } label: {
                        Image(systemName: "paintpalette")
                    }.accessibilityLabel("Appearance settings")
                }
            }
            .sheet(isPresented: $showAppearance) {
                NavigationStack {
                    Form {
                        Section("Display") {
                            Picker("Appearance", selection: $appearance) {
                                ForEach(DraftAppearance.allCases) { mode in
                                    Text(mode.rawValue).tag(mode.rawValue)
                                }
                            }.pickerStyle(.segmented)
                        }
                        Section("Accent color") {
                            ForEach(DraftAccent.allCases.filter { $0 != .custom }) { option in
                                Button { accent = option.rawValue } label: {
                                    HStack(spacing: 12) {
                                        Circle().fill(option.color).frame(width: 24, height: 24)
                                        Text(option.rawValue).foregroundStyle(.primary)
                                        Spacer()
                                        if accent == option.rawValue { Image(systemName: "checkmark").foregroundStyle(.primary) }
                                    }
                                }.accessibilityAddTraits(accent == option.rawValue ? .isSelected : [])
                            }
                            ColorPicker("Custom color", selection: customColor, supportsOpacity: false)
                            if accent == DraftAccent.custom.rawValue { Text("Custom color selected").font(.caption).foregroundStyle(.secondary) }
                        }
                        Section {
                            Button("Reset appearance") {
                                appearance = DraftAppearance.system.rawValue
                                accent = DraftAccent.sage.rawValue
                                red = 0.33; green = 0.48; blue = 0.37
                            }
                        } footer: {
                            Text("Preferences are saved on this device. Accent changes never affect therapy data or safety alerts.")
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(canvas)
                    .navigationTitle("Appearance")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showAppearance = false } } }
                }
                .tint(selectedAccent)
                .preferredColorScheme(DraftAppearance(rawValue: appearance)?.scheme)
            }
            .confirmationDialog("Replace the other six demo days?", isPresented: $showCopyConfirmation, titleVisibility: .visible) {
                Button("Copy draft") { days = Array(repeating: days[selection], count: 7) }
                Button("Cancel", role: .cancel) {}
            }
        }
        .tint(selectedAccent)
        .preferredColorScheme(DraftAppearance(rawValue: appearance)?.scheme)
    }
}

private struct DraftScheduleEditor: View {
    let title: String
    let unit: String
    @Binding var rows: [DraftTimeBlock]
    var body: some View {
        Section {
            ForEach($rows) { $row in
                HStack(spacing: 12) {
                    TextField("HH:mm", text: $row.time).accessibilityLabel("Draft time").frame(maxWidth: 85)
                    Spacer()
                    TextField("Demo value", text: $row.value).multilineTextAlignment(.trailing)
                        .accessibilityLabel(title + " draft value")
                    Text(unit).font(.caption).foregroundStyle(.secondary)
                }
            }.onDelete { indices in rows.remove(atOffsets: indices) }
            Button { rows.append(DraftTimeBlock(time: "", value: "")) } label: {
                Label("Add time block", systemImage: "plus.circle")
            }
        } header: { Text(title) }
    }
}

#Preview {
    WeeklyTherapyDraftView()
}
