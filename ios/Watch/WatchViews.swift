import SwiftUI
import WatchKit

/// Huvudvy i två sidor som man sveper mellan i sidled:
/// 1. Avståndet (styrs med Digital Crown, ingen rullning som konkurrerar om kronan) och de två bästa valen.
/// 2. Alla alternativ samt vind, läge och carry/totalt.
struct WatchMainView: View {
    @EnvironmentObject var store: WatchStore
    @State private var crown: Double = 72
    @State private var logTarget: Prediction?
    @State private var page = 0
    @FocusState private var crownFocused: Bool

    var body: some View {
        // Varje sida har sin egen NavigationStack så att innehållet hamnar under klockan/knapparna
        // i stället för bakom dem (en gemensam stack runt sid-TabView lägger titeln ovanpå innehållet).
        TabView(selection: $page) {
            NavigationStack {
                distancePage
                    .onAppear { focusCrown() }   // även när man kommer tillbaka från kompassen
                    .toolbar {
                        // Snabbväg varje hål: tryck, vänd dig mot flaggan, "Använd".
                        ToolbarItem(placement: .topBarLeading) {
                            NavigationLink { WatchCompassView() } label: {
                                Image(systemName: "location.north.line.fill")
                                    .foregroundStyle(.black)
                            }
                        }
                    }
            }
            .tag(0)
            NavigationStack {
                morePage
                    .navigationTitle(store.t("options"))
            }
            .tag(1)
        }
        .tabViewStyle(.page)
        .onAppear {
            crown = store.data.cond.distance
            focusCrown()
        }
        .onChange(of: page) { _, p in if p == 0 { focusCrown() } }
        .onChange(of: crown) { _, v in
            let d = v.rounded()
            if d != store.data.cond.distance { store.data.cond.distance = d; store.save() }
        }
        .onChange(of: store.data.cond.distance) { _, v in if v != crown.rounded() { crown = v } }
        .onChange(of: store.data.cond.mode) { _, _ in store.save() }
        .sheet(item: $logTarget) { p in WatchLogView(prediction: p) }
    }

    /// Fokus sätts med en kort fördröjning – direkt i onAppear hinner vyn ibland inte bli fokuserbar.
    private func focusCrown() {
        crownFocused = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            crownFocused = true
        }
    }

    // MARK: Sida 1 – avstånd + bästa valen

    private var distancePage: some View {
        let e = store.engine
        let opts = Array(e.options(store.data.wedges).prefix(2))
        return VStack(spacing: 6) {
            VStack(spacing: 0) {
                Text("\(Int(crown.rounded()))")
                    .font(.system(size: 46, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(Theme.accent)
                    .contentTransition(.numericText())
                let like = e.playsLike(opts.first)
                Text(abs(like - e.cond.distance) < 0.5 ? e.dUnit : "\(e.dUnit) · \(e.t("playsAs").lowercased()) \(e.fmt(like))")
                    .font(.caption2).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(crownFocused ? Theme.accent.opacity(0.6) : .clear, lineWidth: 1.5))
            .focusable(true)
            .focused($crownFocused)
            .digitalCrownRotation($crown, from: 5, through: 250, by: 1, sensitivity: .medium,
                                  isContinuous: false, isHapticFeedbackEnabled: true)
            .onTapGesture { crownFocused = true }

            if opts.isEmpty {
                Text(store.t("noWedges")).font(.footnote).foregroundStyle(Theme.muted)
            }
            ForEach(Array(opts.enumerated()), id: \.element.id) { i, p in
                Button { logTarget = p } label: { WatchOptionRow(p: p, engine: e, isBest: i == 0) }
                    .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }

    // MARK: Sida 2 – fler alternativ och förhållanden

    private var morePage: some View {
        let e = store.engine
        let opts = Array(e.options(store.data.wedges).prefix(4))
        return List {
            Section {
                ForEach(Array(opts.enumerated()), id: \.element.id) { i, p in
                    Button { logTarget = p } label: { WatchOptionRow(p: p, engine: e, isBest: i == 0) }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 2, leading: 0, bottom: 2, trailing: 0))
                }
            } header: { Text(store.t("options")) }

            Section {
                NavigationLink { WatchCompassView() } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Label(store.t("compass"), systemImage: "location.north.line").font(.footnote)
                        if let wx = store.weatherSummary {
                            Text(wx).font(.caption2).foregroundStyle(Theme.muted)
                        }
                    }
                }
                NavigationLink { WatchWindView() } label: {
                    Label("\(store.t("wind")): \(e.cond.windSpeed == 0 ? "0" : "\(Int(e.cond.windSpeed)) \(e.windUnit) \(e.windText().lowercased())")",
                          systemImage: WindDir.nearest(to: e.cond.windAngle).symbol)
                        .font(.footnote)
                }
                NavigationLink { WatchLieView() } label: {
                    Label("\(store.t("lie")): \(store.t(e.cond.lie.rawValue))", systemImage: "leaf")
                        .font(.footnote)
                }
                Picker(store.t("modeCarry"), selection: $store.data.cond.mode) {
                    Text(store.t("modeCarry")).tag(TargetMode.carry)
                    Text(store.t("modeTotal")).tag(TargetMode.total)
                }
                .font(.footnote)
            } header: { Text(store.t("settings")) }
        }
    }
}

struct WatchOptionRow: View {
    let p: Prediction
    let engine: Engine
    let isBest: Bool

    var body: some View {
        HStack(spacing: 6) {
            ClockView(swing: p.swing, size: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text(p.wedge.name).font(.headline)
                Text(engine.t(p.swing.rawValue)).font(.caption2).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 2)
            VStack(alignment: .trailing, spacing: 0) {
                Text(engine.fmt(engine.metric(p))).font(.headline.monospacedDigit())
                Text(engine.diffText(p)).font(.caption2.weight(.bold)).foregroundStyle(engine.diffColor(p))
            }
        }
        .padding(8)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(isBest ? Theme.accent : .clear, lineWidth: 2))
    }
}

struct WatchWindView: View {
    @EnvironmentObject var store: WatchStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let current = WindDir.nearest(to: store.data.cond.windAngle).id
        List {
            NavigationLink { WatchCompassView() } label: {
                Label(store.t("compass"), systemImage: "location.north.line").font(.footnote)
            }
            Section {
                HStack {
                    Button { change(-1) } label: { Image(systemName: "minus") }
                    Text("\(Int(store.data.cond.windSpeed)) \(store.engine.windUnit)")
                        .font(.headline.monospacedDigit()).frame(maxWidth: .infinity)
                    Button { change(1) } label: { Image(systemName: "plus") }
                }
                .buttonStyle(.bordered)
            } header: { Text(store.t("windSpeed")) }
            Section {
                ForEach(WindDir.all) { d in
                    Button {
                        store.data.cond.windAngle = d.angle
                        store.data.cond.sideKnown = false
                        store.save()
                        dismiss()
                    } label: {
                        Label(store.t(d.id), systemImage: d.symbol)
                            .foregroundStyle(d.id == current ? Theme.accent : Theme.text)
                    }
                }
            }
        }
        .navigationTitle(store.t("wind"))
    }

    private func change(_ d: Double) {
        store.data.cond.windSpeed = max(0, store.data.cond.windSpeed + d)
        store.save()
    }
}

/// Vänd dig mot flaggan: klockans kompass + vädrets vindriktning ger vinden relativt slaget.
struct WatchCompassView: View {
    @EnvironmentObject var store: WatchStore
    @ObservedObject private var location = LocationService.shared
    @Environment(\.dismiss) private var dismiss
    @State private var timedOut = false

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                if let wx = store.data.weather {
                    if let summary = store.weatherSummary {
                        Text(summary).font(.caption2).foregroundStyle(Theme.muted)
                    }
                    if wx.isStale {
                        Text(store.t("wxOld")).font(.caption2).foregroundStyle(Theme.long).multilineTextAlignment(.center)
                    }
                    let rel = location.heading.map { Weather.relativeAngle(wind: wx.direction, heading: $0) }
                    ZStack {
                        Circle().fill(Color.black.opacity(0.3)).overlay(Circle().stroke(Theme.line, lineWidth: 2))
                        VStack { Text("⛳").font(.caption); Spacer() }.padding(4)
                        if let rel {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 40, weight: .bold))
                                .foregroundStyle(Theme.short)
                                .rotationEffect(.degrees(rel + 180))
                                .animation(.easeOut(duration: 0.2), value: rel)
                        }
                    }
                    .frame(width: 92, height: 92)
                    if let rel {
                        let probe = Engine(settings: store.data.settings,
                                           cond: { var c = store.data.cond; c.windAngle = rel; c.sideKnown = true; return c }())
                        Text(probe.windText()).font(.headline).multilineTextAlignment(.center)
                        if let h = location.heading {
                            // Visar att kompassen lever: siffran ska ändras när du vrider dig.
                            Text("\(Int(h))° \(Weather.compassPoint(h, store.data.settings.lang))"
                                 + (location.headingAccuracy.map { " · ±\(Int($0))°" } ?? ""))
                                .font(.caption2.monospacedDigit()).foregroundStyle(Theme.muted)
                        }
                    } else {
                        Text(store.t(timedOut || !location.headingAvailable ? "noCompass" : "compassWait"))
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                    Text(store.t("watchCompassHelp")).font(.caption2).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    Button(store.t("use")) {
                        guard let h = location.heading else { return }
                        store.useWind(heading: h)
                        WKHaptic.play()
                        dismiss()
                    }
                    .tint(Theme.accent)
                    .disabled(location.heading == nil)
                    fetchButton
                } else {
                    Text(store.t("needWx")).font(.footnote).multilineTextAlignment(.center)
                    fetchButton
                }
            }
        }
        .navigationTitle(store.t("wind"))
        .onAppear {
            location.startHeading()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { timedOut = location.heading == nil }
        }
        .onDisappear { location.stopHeading() }
    }

    @ViewBuilder private var fetchButton: some View {
        switch store.weatherFetch {
        case .loading:
            ProgressView()
        case .idle, .failed:
            Button { Task { await store.fetchWeather() } } label: {
                Label(store.t("fetchWx"), systemImage: "cloud.sun").font(.footnote)
            }
            if store.weatherFetch == .failed {
                Text(store.t("wxFail")).font(.caption2).foregroundStyle(Theme.long).multilineTextAlignment(.center)
            }
        }
    }
}

struct WatchLieView: View {
    @EnvironmentObject var store: WatchStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List(Lie.allCases) { lie in
            Button {
                store.data.cond.lie = lie
                store.save()
                dismiss()
            } label: {
                Text(store.t(lie.rawValue)).foregroundStyle(lie == store.data.cond.lie ? Theme.accent : Theme.text)
            }
        }
        .navigationTitle(store.t("lie"))
    }
}

struct WatchLogView: View {
    @EnvironmentObject var store: WatchStore
    @Environment(\.dismiss) private var dismiss
    let prediction: Prediction

    var body: some View {
        let u = store.engine.dUnit
        ScrollView {
            VStack(spacing: 6) {
                Text("\(prediction.wedge.name) · \(store.t(prediction.swing.rawValue))").font(.headline)
                Text(store.t("logHow")).font(.footnote).foregroundStyle(Theme.muted)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach([-10.0, -5, -2, 2, 5, 10], id: \.self) { v in
                        Button((v > 0 ? "+" : "−") + "\(Int(abs(v))) \(u)") { log(v) }
                            .foregroundStyle(v < 0 ? Theme.short : Theme.long)
                    }
                }
                Button("✓ " + store.t("onPin")) { log(0) }.foregroundStyle(Theme.ok)
            }
        }
    }

    private func log(_ v: Double) {
        store.log(prediction, offset: v)
        WKHaptic.play()
        dismiss()
    }
}

private enum WKHaptic {
    static func play() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }
}
