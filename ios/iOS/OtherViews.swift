import SwiftUI
import UIKit

// MARK: - Appens ram

struct ContentView: View {
    @EnvironmentObject var store: AppStore
    @State private var showSettings = false

    var body: some View {
        TabView {
            tab(PlayView(), "tabPlay", Image(systemName: "flag.fill"))
            tab(MatrixView(), "tabMatrix", Image(systemName: "square.grid.3x3.fill"))
            tab(RangeView(), "tabRange", Image(systemName: "target"))
            tab(BagView(), "tabBag", Image("GolfBag"))
            tab(InfoView(), "tabHelp", Image(systemName: "info.circle.fill"))
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .navigationTitle(store.t("settings"))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(store.t("done")) { showSettings = false }
                        }
                    }
            }
            .toastOverlay(store.toast, bottom: 30)   // t.ex. "Kopierat" vid export syns även i arket
            .tint(Theme.accent)
            .preferredColorScheme(.dark)
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
        .toastOverlay(store.toast, bottom: 90)
    }

    private func tab<V: View>(_ view: V, _ key: String, _ icon: Image) -> some View {
        NavigationStack {
            view
                .navigationTitle(key == "tabPlay" ? "WhatWedge" : store.t(key))
                .navigationBarTitleDisplayMode(key == "tabPlay" ? .inline : .large)
                .toolbar {
                    // Inställningar (språk, enheter, referensvärden, export) nås från alla flikar.
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSettings = true } label: { Image(systemName: "gearshape") }
                            .accessibilityLabel(store.t("settings"))
                    }
                }
                .toolbarBackground(Theme.bg, for: .navigationBar)
        }
        .tabItem { Label { Text(store.t(key)) } icon: { icon } }
    }
}

extension View {
    /// Sifferknappsatsen saknar returtangent – utan detta går tangentbordet inte att stänga.
    /// Lägger till "Klar" ovanför tangentbordet och låter en dragning i listan stänga det.
    func keyboardDoneButton(_ title: String) -> some View {
        self
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(title) {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                }
            }
    }

    func toastOverlay(_ message: String?, bottom: CGFloat) -> some View {
        overlay(alignment: .bottom) {
            if let msg = message {
                Text(msg)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, bottom)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: message)
    }
}

// MARK: - Matris

struct MatrixView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let e = store.engine
        let wedges = store.data.wedges.filter(\.on).sorted { $0.loft < $1.loft }
        let best = e.options(store.data.wedges).first
        ScrollView {
            Card(title: store.t("matrixTitle")) {
                Text(String(format: store.t("matrixNote"), conditionsText(e))).font(.subheadline).foregroundStyle(Theme.muted)
                if wedges.isEmpty {
                    Text(store.t("noWedges")).foregroundStyle(Theme.muted)
                } else {
                    Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                        GridRow {
                            Color.clear.frame(width: 1, height: 1)
                            ForEach(Swing.allCases) { s in
                                VStack(spacing: 2) {
                                    ClockView(swing: s, size: 30)
                                    Text(store.t(s.rawValue)).font(.caption).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                        ForEach(wedges) { w in
                            GridRow {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(w.name).font(.headline)
                                    Text("\(Int(w.loft))°").font(.caption).foregroundStyle(Theme.muted)
                                }
                                .gridColumnAlignment(.leading)
                                ForEach(Swing.allCases) { s in
                                    cell(e.predict(w, s), isBest: best?.wedge.id == w.id && best?.swing == s)
                                }
                            }
                        }
                    }
                }
                Text(store.t("matrixLegend")).font(.caption).foregroundStyle(Theme.muted)
            }
            .padding(14)
        }
        .background(Theme.bg)
    }

    @ViewBuilder
    private func cell(_ p: Prediction?, isBest: Bool) -> some View {
        VStack(spacing: 1) {
            if let p {
                Text("\(Int(p.carry.rounded()))").font(.title3.weight(.bold).monospacedDigit()).italic(p.estimated)
                Text("\(Int(p.base.rounded()))").font(.caption2).foregroundStyle(Theme.muted)
            } else {
                Text("–").foregroundStyle(Theme.muted)
            }
        }
        .opacity(p?.estimated == true ? 0.75 : 1)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(isBest ? Theme.accent : .clear, lineWidth: 2))
    }

    private func conditionsText(_ e: Engine) -> String {
        var parts = ["\(Int(store.data.cond.temp)) °C"]
        if store.data.cond.windSpeed > 0 { parts.append("\(Int(store.data.cond.windSpeed)) \(e.windUnit) \(e.windText().lowercased())") }
        if store.data.cond.alt != 0 { parts.append(e.fmtAlt(store.data.cond.alt)) }
        if store.data.cond.lie != .fairway { parts.append(store.t(store.data.cond.lie.rawValue).lowercased()) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Träna: rangeläge och logg

struct RangeView: View {
    @EnvironmentObject var store: AppStore
    @State private var input = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        let e = store.engine
        let shots = store.data.range.shots
        let wedges = store.data.wedges.sorted { $0.loft < $1.loft }
        let current = store.data.wedges.first { $0.id == store.data.range.wedgeId }
        ScrollView {
            VStack(spacing: 14) {
                Card(title: store.t("rangeTitle")) {
                    Text(store.t("rangeHelp")).font(.caption).foregroundStyle(Theme.muted)
                    Picker(store.t("tabBag"), selection: $store.data.range.wedgeId) {
                        ForEach(wedges) { w in Text("\(w.name) · \(Int(w.loft))°").tag(w.id) }
                    }
                    .pickerStyle(.menu)
                    Picker("", selection: $store.data.range.swing) {
                        ForEach(Swing.allCases) { s in Text("\(store.t(s.rawValue)) · \(e.clockLabel(s))").tag(s) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        TextField("carry (\(e.dUnit))", text: $input)
                            .keyboardType(.numberPad)
                            .focused($inputFocused)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(add)
                        Button(store.t("add"), action: add).buttonStyle(.borderedProminent)
                    }
                    if !shots.isEmpty {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 6)], spacing: 6) {
                            ForEach(Array(shots.enumerated()), id: \.offset) { i, s in
                                Button { store.data.range.shots.remove(at: i) } label: {
                                    HStack(spacing: 4) { Text("\(Int(s))").bold(); Image(systemName: "xmark").font(.caption2) }
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .background(Theme.card2, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        HStack(spacing: 8) {
                            stat("\(shots.count)", store.t("shots"))
                            stat("\(Int((Engine.median(shots) ?? 0).rounded()))", store.t("median"))
                            stat("\(Int(shots.min() ?? 0))–\(Int(shots.max() ?? 0))", store.t("spread"))
                        }
                    }
                    HStack {
                        Button {
                            store.saveRange()
                        } label: {
                            Text(saveTitle(e, shots: shots, current: current)).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(shots.count < 3)
                        Button(store.t("clear")) { store.data.range.shots = [] }.buttonStyle(.bordered)
                    }
                    Text(String(format: store.t("rangeNote"), "\(Int(store.data.cond.temp)) °C, \(e.fmtAlt(store.data.cond.alt))"))
                        .font(.caption).foregroundStyle(Theme.muted)
                }

                Card(title: store.t("logTitle")) {
                    if store.data.log.isEmpty {
                        Text(store.t("noLog")).foregroundStyle(Theme.muted)
                    } else {
                        ForEach(store.data.log.prefix(50)) { entry in
                            logRow(entry)
                            Divider().overlay(Theme.line)
                        }
                        Button(store.t("clearLog"), role: .destructive) { store.data.log = [] }.buttonStyle(.bordered)
                    }
                }
            }
            .padding(14)
        }
        .background(Theme.bg)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(store.t("done")) { inputFocused = false }
            }
        }
    }

    private func add() {
        let v = Double(input.replacingOccurrences(of: ",", with: ".")) ?? 0
        if v > 0 { store.data.range.shots.append(v.rounded()) }
        input = ""
        inputFocused = true
    }

    private func saveTitle(_ e: Engine, shots: [Double], current: Wedge?) -> String {
        guard shots.count >= 3, let v = e.normalizedRangeValue(shots) else { return store.t("rangeNeed") }
        let now = current?[store.data.range.swing].map { "\(Int($0))" } ?? "–"
        return String(format: store.t("rangeSave"), "\(Int(v)) \(e.dUnit)", now)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title2.weight(.bold))
            Text(label).font(.caption).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(8)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 10))
    }

    private func logRow(_ e: LogEntry) -> some View {
        let unit = e.unit == .yd ? "yd" : "m"
        let result = e.offset == 0 ? store.t("onPin") : "\(Int(abs(e.offset))) \(unit) \(store.t(e.offset < 0 ? "shortS" : "longS"))"
        var change = ""
        if e.applied, e.before != e.after, let a = e.after {
            change = " · \(e.before.map { "\(Int($0))" } ?? "~") → \(Int(a))"
        }
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(e.name) \(store.t(e.swing.rawValue))").bold() + Text(" · \(Int(e.dist)) \(unit) · \(result)\(change)")
                Text(e.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(Theme.muted)
            }
            .font(.subheadline)
            Spacer()
            Button { store.undo(e) } label: { Label(store.t("undo"), systemImage: "arrow.uturn.backward") }
                .buttonStyle(.bordered).controlSize(.small)
        }
    }
}

// MARK: - Bagen

struct BagView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let e = store.engine
        Form {
            Section {
                ForEach($store.data.wedges) { $w in
                    wedgeRow($w, e)
                }
                .onDelete { store.data.wedges.remove(atOffsets: $0) }
                Button { store.addWedge() } label: { Label(store.t("addWedge"), systemImage: "plus") }
                Button { store.fillEstimates() } label: { Label(store.t("estimate"), systemImage: "wand.and.stars") }
            } header: {
                Text(store.t("myWedges"))
            } footer: {
                Text(store.t("bagHelp") + "\n\n" + store.t("estimateHelp"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .keyboardDoneButton(store.t("done"))
    }

    private func wedgeRow(_ w: Binding<Wedge>, _ e: Engine) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle("", isOn: w.on).labelsHidden()
                TextField(store.t("name"), text: w.name)
                    .font(.headline)
                    .frame(width: 70)
                    .textFieldStyle(.roundedBorder)
                TextField(store.t("loft"), text: Binding(get: { "\(Int(w.wrappedValue.loft))" },
                                                         set: { w.wrappedValue.loft = Double($0) ?? w.wrappedValue.loft }))
                    .keyboardType(.numberPad)
                    .frame(width: 56)
                    .textFieldStyle(.roundedBorder)
                Text("° \(store.t("loft").lowercased())").foregroundStyle(Theme.muted)
            }
            HStack(spacing: 6) {
                ForEach(Swing.allCases) { s in
                    field("\(store.t(s.rawValue)) · \(e.clockLabel(s))",
                          Binding(get: { w.wrappedValue[s] }, set: { w.wrappedValue[s] = $0 }),
                          placeholder: placeholder(w.wrappedValue, s, e))
                }
                field(store.t("roll"), w.roll, placeholder: e.dUnit)
            }
        }
        .padding(.vertical, 4)
        .opacity(w.wrappedValue.on ? 1 : 0.5)
    }

    private func placeholder(_ w: Wedge, _ s: Swing, _ e: Engine) -> String {
        if w[s] == nil, s != .full, let full = w.full { return "~\(Int((full * ModelConstants.estimate(s)).rounded()))" }
        return e.dUnit
    }

    private func field(_ label: String, _ value: Binding<Double?>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.7)
            TextField(placeholder, text: value.asText())
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
        }
    }
}

// MARK: - Inställningar

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section {
                Picker(store.t("language"), selection: $store.data.settings.lang) {
                    Text("Svenska").tag(Lang.sv)
                    Text("English").tag(Lang.en)
                }
            }

            Section(store.t("units")) {
                Picker(store.t("distUnit"), selection: Binding(get: { store.data.settings.unit }, set: { store.setUnit($0) })) {
                    Text(store.t("meters")).tag(Units.m)
                    Text(store.t("yards")).tag(Units.yd)
                }
                Picker(store.t("windUnit"), selection: Binding(get: { store.data.settings.wind }, set: { store.setWindUnit($0) })) {
                    ForEach(WindUnit.allCases) { Text($0.label).tag($0) }
                }
            }

            Section {
                numberRow(store.t("refTemp"), $store.data.settings.refTemp)
                numberRow(store.t("refAlt"), $store.data.settings.refAlt)
                Toggle(isOn: $store.data.settings.learn) {
                    VStack(alignment: .leading) {
                        Text(store.t("learn"))
                        Text(store.t("learnHelp")).font(.caption).foregroundStyle(Theme.muted)
                    }
                }
            }

            Section {
                Button { UIPasteboard.general.string = store.exportJSON(); store.showToast(store.t("copied")) } label: {
                    Label(store.t("export"), systemImage: "doc.on.doc")
                }
                Button {
                    if !store.importJSON(UIPasteboard.general.string ?? "") { store.showToast(store.t("importFail")) }
                    else { store.showToast(store.t("saved")) }
                } label: {
                    Label(store.t("import"), systemImage: "doc.on.clipboard")
                }
                Button(store.t("reset"), role: .destructive) { confirmReset = true }
            } footer: {
                Text(store.t("importHelp"))
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bg)
        .confirmationDialog(store.t("resetConfirm"), isPresented: $confirmReset, titleVisibility: .visible) {
            Button(store.t("reset"), role: .destructive) { store.reset() }
        }
        .keyboardDoneButton(store.t("done"))
    }

    private func numberRow(_ label: String, _ value: Binding<Double>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("", text: value.asText())
                .keyboardType(.numbersAndPunctuation)
                .multilineTextAlignment(.trailing)
                .frame(width: 70)
        }
    }

}

// MARK: - Info

struct InfoView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScrollView {
            Card {
                // Varje rad renderas som markdown (fetstil, kod) – rubriker görs om till fet text.
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(store.t("help").components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                        if line.hasPrefix("## ") {
                            Text(String(line.dropFirst(3))).font(.title3.weight(.bold)).padding(.top, 8)
                        } else if !line.isEmpty {
                            Text(LocalizedStringKey(line)).font(line.hasPrefix("`") ? .footnote.monospaced() : .body)
                        }
                    }
                }
            }
            .padding(14)
        }
        .background(Theme.bg)
    }
}
