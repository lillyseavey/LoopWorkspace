// Standalone SwiftUI design prototype. NOT a medical device or Loop integration.
// For preview with synthetic data only. Do not add to an insulin-delivery target.
// No pump, CGM, dosing, networking, persistence or therapy-setting APIs are used.
import SwiftUI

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

struct WeeklyTherapyDraftView: View {
    private let weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    @State private var selection = 0
    @State private var days = Array(repeating: DraftDay(), count: 7)
    @State private var showCopyConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Simulation only — no insulin delivery", systemImage: "exclamationmark.shield")
                        .foregroundStyle(.orange)
                    Text("Use fictional values to try the weekly editor. Nothing is applied to Loop or a pump.")
                        .font(.footnote)
                }
                Section("Day of week") {
                    Picker("Edit day", selection: $selection) {
                        ForEach(weekdays.indices, id: \.self) { index in
                            Text(weekdays[index]).tag(index)
                        }
                    }
                }
                DraftScheduleEditor(title: "Basal rate (U/hr)", rows: $days[selection].basal)
                DraftScheduleEditor(title: "Insulin sensitivity (mg/dL/U)", rows: $days[selection].sensitivity)
                DraftScheduleEditor(title: "Carb ratio (g/U)", rows: $days[selection].carbRatio)
                Section {
                    Button("Copy this day's draft to all days") { showCopyConfirmation = true }
                    Text("Drafts are held in memory only. No automatic switching or clinical calculations are implemented.")
                        .font(.footnote)
                }
            }
            .navigationTitle("Weekly Therapy Draft")
            .confirmationDialog("Replace the other six demo days?", isPresented: $showCopyConfirmation, titleVisibility: .visible) {
                Button("Copy draft") {
                    let source = days[selection]
                    days = Array(repeating: source, count: 7)
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}

private struct DraftScheduleEditor: View {
    let title: String
    @Binding var rows: [DraftTimeBlock]

    var body: some View {
        Section(title) {
            ForEach($rows) { $row in
                HStack {
                    TextField("HH:mm", text: $row.time)
                        .accessibilityLabel("Draft time")
                        .frame(maxWidth: 85)
                    Spacer()
                    TextField("Demo value", text: $row.value)
                        .multilineTextAlignment(.trailing)
                        .accessibilityLabel(title + " draft value")
                }
            }
            .onDelete { indices in rows.remove(atOffsets: indices) }
            Button {
                rows.append(DraftTimeBlock(time: "", value: ""))
            } label: {
                Label("Add time block", systemImage: "plus.circle")
            }
        }
    }
}

#Preview {
    WeeklyTherapyDraftView()
}
