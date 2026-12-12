import SwiftUI
import WatchKit

/// Huvudvy: vrid på Digital Crown för avståndet, se bästa wedgarna direkt under.
struct WatchMainView: View {
    @EnvironmentObject var store: WatchStore
    @State private var crown: Double = 72
    @State private var logTarget: Prediction?

    var body: some View {
        let e = store.engine
        let opts = Array(e.options(store.data.wedges).prefix(3))
        ScrollView {
            VStack(spacing: 8) {
                // Avstånd – fokuserbar så att kronan styr siffran i stället för att scrolla.
                VStack(spacing: 0) {
                    Text("\(Int(crown))")
                        .font(.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(Theme.accent)
                    Text(e.cond.elev == 0 ? e.dUnit : "\(e.dUnit) · \(e.t("playsAs").lowercased()) \(e.fmt(e.playsAs))")
                        .font(.caption2).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                .focusable()
                .digitalCrownRotation($crown, from: 5, through: 250, by: 1, sensitivity: .medium,
                                      isContinuous: false, isHapticFeedbackEnabled: true)

                if opts.isEmpty {
                    Text(store.t("noWedges")).font(.footnote).foregroundStyle(Theme.muted)
                }
                ForEach(Array(opts.enumerated()), id: \.element.id) { i, p in
                    Button { logTarget = p } label: { WatchOptionRow(p: p, engine: e, isBest: i == 0) }
                        .buttonStyle(.plain)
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
                .frame(height: 50)
            }
        }
        .navigationTitle("WhatWedge")
        .onAppear { crown = store.data.cond.distance }
        .onChange(of: crown) { _, v in store.data.cond.distance = v.rounded(); store.save() }
        .onChange(of: store.data.cond.distance) { _, v in if v != crown.rounded() { crown = v } }
        .onChange(of: store.data.cond.mode) { _, _ in store.save() }
        .sheet(item: $logTarget) { p in WatchLogView(prediction: p) }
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
