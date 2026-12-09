import SwiftUI

struct PracticeView: View {
    @Environment(LabModel.self) private var model
    @State private var confirmStartOver = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(LabModel.tasks) { task in
                        let isDone = model.done.contains(task.id)
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isDone ? Theme.ok : Theme.line)
                                .contentTransition(.symbolEffect(.replace))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(task.title).font(.headline.width(.condensed)).foregroundStyle(Theme.ink)
                                Text(task.detail).font(.subheadline).foregroundStyle(Theme.mute)
                            }
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                        .accessibilityValue(isDone ? "Done" : "Not done")
                        .listRowBackground(Theme.paper)
                    }
                } header: {
                    Text("\(model.done.count) of \(LabModel.tasks.count) done")
                } footer: {
                    Text("Tasks tick themselves while you work in the Lab. The first four start from the standard reference: bare flash, 4 ft, 1/16.")
                }
                Section {
                    Button("Start over", role: .destructive) { confirmStartOver = true }
                        .listRowBackground(Theme.paper)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Practice")
            .confirmationDialog("Clear your ticks and reset the set?", isPresented: $confirmStartOver, titleVisibility: .visible) {
                Button("Start over", role: .destructive) { model.startOver() }
            }
        }
    }
}

struct LearnView: View {
    private let rows: [(String, String, String, String)] = [
        ("½×", "×4", "+2 EV", "−2 stops"),
        ("0.7×", "×2", "+1 EV", "−1 stop"),
        ("1.4×", "½", "−1 EV", "+1 stop"),
        ("2×", "¼", "−2 EV", "+2 stops"),
        ("4×", "1/16", "−4 EV", "+4 stops"),
    ]

    private let bends: [(String, String)] = [
        ("Big softboxes up close.", "A 4 ft softbox at 2 ft is not a point of light, so moving it closer gains less than the table says. Try it in the Lab: from 4 ft to 2 ft the bare flash gains 2 stops, the 4 ft box only about 1.5."),
        ("Softness is size from her point of view.", "The same box looks bigger, and lights softer, the closer it gets. Moving a softbox back makes it both darker and harder."),
        ("Bounced flash.", "Distance is measured along the path the light travels, flash to ceiling to subject, not flash to subject."),
        ("TTL and high-speed sync.", "TTL adjusts power for you, so distance changes feel free; the ratio to the background still changes. HSS spends power fast, so you hit full power sooner."),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Twice the distance, a quarter of the light.")
                        .font(Theme.title(36)).foregroundStyle(Theme.ink)
                    Text("Light from a small source spreads over an area that grows with the square of the distance. Double the distance and the same light covers four times the area, so your subject gets a quarter of it: two stops.")
                        .foregroundStyle(Theme.ink)

                    Grid(alignment: .trailing, horizontalSpacing: 10, verticalSpacing: 0) {
                        GridRow {
                            ForEach(["Distance", "Light", "Exposure", "Power fix"], id: \.self) { h in
                                Text(h).font(Theme.label).gridColumnAlignment(h == "Distance" ? .leading : .trailing)
                            }
                        }
                        .padding(.bottom, 8)
                        Rectangle().fill(Theme.ink).frame(height: 2).gridCellUnsizedAxes(.horizontal)
                        ForEach(rows, id: \.0) { r in
                            GridRow {
                                Text(r.0); Text(r.1); Text(r.2); Text(r.3)
                            }
                            .font(Theme.mono(14, relativeTo: .subheadline))
                            .padding(.vertical, 9)
                            Rectangle().fill(Theme.line).frame(height: 1).gridCellUnsizedAxes(.horizontal)
                        }
                    }
                    .foregroundStyle(Theme.ink)
                    Text("For a bare flash. Easy to remember: each f-stop number (2, 2.8, 4, 5.6, 8…) is also a distance multiplier. Moving from 4 ft to 5.6 ft costs exactly one stop.")
                        .font(.footnote).foregroundStyle(Theme.mute)

                    Text("Where the rule bends").font(Theme.title(28)).foregroundStyle(Theme.ink).padding(.top, 8)
                    ForEach(bends, id: \.0) { b in
                        (Text(b.0).fontWeight(.semibold) + Text(" " + b.1)).foregroundStyle(Theme.ink)
                    }

                    Text("Softbox light loss uses typical values; yours will vary by a few tenths. Numbers set in Chivo Mono (SIL Open Font License).")
                        .font(.footnote).foregroundStyle(Theme.mute).padding(.top, 8)
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Learn")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
