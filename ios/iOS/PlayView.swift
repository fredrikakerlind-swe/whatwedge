import SwiftUI

struct PlayView: View {
    @EnvironmentObject var store: AppStore
    @State private var logTarget: Prediction?
    @State private var showCompass = false
    @State private var showMore = false
    @FocusState private var distanceFocused: Bool

    var body: some View {
        let e = store.engine
        let opts = Array(e.options(store.data.wedges).prefix(4))
        ScrollView {
            VStack(spacing: 14) {
                distanceCard(e)
                conditionsCard(e)
                Card(title: store.t("options")) {
                    if opts.isEmpty {
                        Text(store.t("noWedges")).foregroundStyle(Theme.muted)
                    } else {
                        ForEach(Array(opts.enumerated()), id: \.element.id) { i, p in
                            Button { logTarget = p } label: { OptionRow(p: p, engine: e, isBest: i == 0) }
                                .buttonStyle(.plain)
                        }
                        Text(store.t("tapToLog")).font(.caption).foregroundStyle(Theme.muted)
                        ForEach(e.tips(best: opts.first), id: \.self) { TipView(text: $0) }
                    }
                }
            }
            .padding(14)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(store.t("done")) { distanceFocused = false }
            }
        }
        .sheet(item: $logTarget) { p in
            LogSheet(prediction: p).presentationDetents([.medium])
        }
        .sheet(isPresented: $showCompass) {
            CompassSheet().presentationDetents([.large])
        }
    }

    // MARK: Avstånd

    private func distanceCard(_ e: Engine) -> some View {
        Card(title: store.t("toPin")) {
            HStack(spacing: 10) {
                bigButton("minus") { store.data.cond.distance = max(1, store.data.cond.distance - 1) }
                TextField("", text: $store.data.cond.distance.asText())
                    .keyboardType(.numberPad)
                    .focused($distanceFocused)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 52, weight: .heavy, design: .rounded).monospacedDigit())
                    .frame(height: 76)
                    .background(Color.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 12))
                bigButton("plus") { store.data.cond.distance += 1 }
            }
            Text(store.data.settings.unit == .yd ? "yards" : (store.data.settings.lang == .sv ? "meter" : "meters"))
                .font(.caption).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
            Picker("", selection: $store.data.cond.mode) {
                Text(store.t("modeCarry")).tag(TargetMode.carry)
                Text(store.t("modeTotal")).tag(TargetMode.total)
            }
            .pickerStyle(.segmented)
        }
    }

    private func bigButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title.weight(.bold)).frame(width: 60, height: 76)
                .background(Theme.card2, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.increase, trigger: store.data.cond.distance)
    }

    // MARK: Vind & förhållanden

    private func conditionsCard(_ e: Engine) -> some View {
        Card(title: store.t("windTitle")) {
            let current = WindDir.nearest(to: store.data.cond.windAngle).id
            HStack(spacing: 6) {
                ForEach(WindDir.all) { d in
                    let on = d.id == current
                    Button {
                        store.data.cond.windAngle = d.angle
                        store.data.cond.sideKnown = false
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: d.symbol).font(.title3.weight(.bold))
                            Text(store.t(d.id)).font(.caption2).lineLimit(2).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(on ? Color.black : Theme.text)
                        .background(on ? Theme.accent : Theme.card2, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack {
                Button { showCompass = true } label: { Label(store.t("compass"), systemImage: "location.north.line") }
                    .buttonStyle(.bordered)
                if store.data.cond.sideKnown {
                    Text("\(e.windText()) (\(Int(store.data.cond.windAngle))°, \(store.t("viaCompass")))")
                        .font(.caption).foregroundStyle(Theme.muted)
                }
            }
            StepperRow(label: store.t("windSpeed"), value: $store.data.cond.windSpeed, minValue: 0) { "\(Int($0)) \(e.windUnit)" }
            StepperRow(label: store.t("elev"), value: $store.data.cond.elev) { v in (v > 0 ? "+" : "") + "\(Int(v)) \(e.dUnit)" }

            Text(store.t("lie")).font(.caption).foregroundStyle(Theme.muted)
            ChipPicker(items: Lie.allCases, selection: $store.data.cond.lie) { store.t($0.rawValue) }
            if store.data.cond.mode == .total {
                Text(store.t("green")).font(.caption).foregroundStyle(Theme.muted)
                Picker("", selection: $store.data.cond.green) {
                    ForEach(GreenFirmness.allCases) { Text(store.t($0.rawValue)).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            DisclosureGroup(store.t("more"), isExpanded: $showMore) {
                VStack(spacing: 10) {
                    StepperRow(label: store.t("temp"), value: $store.data.cond.temp) { "\(Int($0)) °C" }
                    StepperRow(label: store.t("alt"), value: $store.data.cond.alt, step: 50, minValue: -500) { e.fmtAlt($0) }
                }
                .padding(.top, 6)
            }
            .tint(Theme.muted)

            HStack {
                Button { Task { await store.fetchWeather() } } label: { Label(store.t("fetchWx"), systemImage: "cloud.sun") }
                    .buttonStyle(.bordered)
                Text(weatherLine(e)).font(.caption).foregroundStyle(Theme.muted)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(store.t("playsAs"))
                Spacer()
                Text(e.fmt(e.playsAs)).font(.title.weight(.bold)).foregroundStyle(Theme.accent)
            }
            .padding(12)
            .background(Theme.card2, in: RoundedRectangle(cornerRadius: 12))
            let why = e.whyLines()
            if !why.isEmpty {
                Text(why.joined(separator: " · ")).font(.caption).foregroundStyle(Theme.muted)
            }
        }
    }

    private func weatherLine(_ e: Engine) -> String {
        switch store.weather {
        case .idle: return ""
        case .loading: return store.t("wxLoading")
        case .failed: return store.t("wxFail")
        case .loaded(let w):
            let sv = store.data.settings.lang == .sv
            let compass = sv ? ["N", "NO", "O", "SO", "S", "SV", "V", "NV"] : ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
            let dir = compass[Int((w.direction / 45).rounded()) % 8]
            let conv: (Double) -> Int = { Int((store.data.settings.unit == .yd ? $0 / ModelConstants.mph : $0).rounded()) }
            let speed = "\(conv(w.speed))" + (w.gust.map { " (\(conv($0)))" } ?? "")
            let time = w.time.formatted(date: .omitted, time: .shortened)
            return String(format: store.t("wxLine"), "\(Int(w.temp.rounded()))°C", speed, e.windUnit, dir, e.fmtAlt(w.altitude), time)
        }
    }
}

// MARK: - Logga slag

struct LogSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let prediction: Prediction

    var body: some View {
        let e = store.engine
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ClockView(swing: prediction.swing, size: 30)
                Text("\(prediction.wedge.name) · \(store.t(prediction.swing.rawValue + "L"))").font(.title3.weight(.bold))
            }
            Text(store.t("logHow")).font(.headline)
            Text("\(store.t(store.data.cond.mode == .total ? "logHelpTotal" : "logHelpCarry")) (\(e.fmt(e.playsAs)))")
                .font(.subheadline).foregroundStyle(Theme.muted)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach([-10.0, -5, -2, 0, 2, 5, 10], id: \.self) { v in
                    Button {
                        store.logShot(prediction, offset: v)
                        dismiss()
                    } label: {
                        Text(v == 0 ? "✓" : (v > 0 ? "+" : "−") + "\(Int(abs(v))) \(e.dUnit)")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(v < 0 ? Theme.short : (v > 0 ? Theme.long : Theme.ok))
                            .background(v == 0 ? Theme.green.opacity(0.25) : Theme.card2, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                Button(store.t("cancel")) { dismiss() }
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            Text("− = \(store.t("shortS")) · + = \(store.t("longS")) · ✓ = \(store.t("onPin"))")
                .font(.caption).foregroundStyle(Theme.muted)
            Spacer()
        }
        .padding(20)
        .background(Theme.card)
    }
}

// MARK: - Kompass

struct CompassSheet: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject private var location = LocationService.shared
    @Environment(\.dismiss) private var dismiss
    @State private var timedOut = false

    var body: some View {
        VStack(spacing: 16) {
            Text("🧭 " + store.t("compass")).font(.title2.weight(.bold))
            if let wx = store.currentWeather {
                Text(store.t("compassHelp")).font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                let rel = location.heading.map { relAngle(wind: wx.direction, heading: $0) }
                ZStack {
                    Circle().fill(Color.black.opacity(0.3)).overlay(Circle().stroke(Theme.line, lineWidth: 3))
                    VStack { Text("⛳").font(.title); Spacer() }.padding(14)
                    Circle().fill(.white).frame(width: 10, height: 10)
                    if let rel {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 90, weight: .bold))
                            .foregroundStyle(Theme.short)
                            .rotationEffect(.degrees(rel + 180))
                            .animation(.easeOut(duration: 0.2), value: rel)
                    }
                }
                .frame(width: 220, height: 220)
                if let h = location.heading, let rel {
                    let probe = Engine(settings: store.data.settings,
                                       cond: { var c = store.data.cond; c.windAngle = rel; c.sideKnown = true; return c }())
                    Text("\(Int(h))° → \(probe.windText())").font(.headline)
                    if let acc = location.headingAccuracy, acc > 25 {
                        Text("±\(Int(acc))°").font(.caption).foregroundStyle(Theme.long)
                    }
                } else {
                    Text(store.t(timedOut || !location.headingAvailable ? "noCompass" : "compassWait")).foregroundStyle(Theme.muted)
                }
                HStack {
                    Button(store.t("use")) {
                        guard let h = location.heading else { return }
                        store.data.cond.windAngle = relAngle(wind: wx.direction, heading: h)
                        store.data.cond.sideKnown = true
                        store.data.cond.windSpeed = (store.data.settings.unit == .yd ? wx.speed / ModelConstants.mph : wx.speed).rounded()
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(location.heading == nil)
                    Button(store.t("cancel")) { dismiss() }.buttonStyle(.bordered)
                }
                .controlSize(.large)
            } else {
                Text(store.t("needWx")).multilineTextAlignment(.center)
                Button { Task { await store.fetchWeather() } } label: { Label(store.t("fetchWx"), systemImage: "cloud.sun") }
                    .buttonStyle(.borderedProminent)
                if store.weather == .loading { ProgressView() }
                if store.weather == .failed { Text(store.t("wxFail")).foregroundStyle(Theme.long) }
                Button(store.t("cancel")) { dismiss() }.buttonStyle(.bordered)
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .onAppear {
            location.startHeading()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { timedOut = location.heading == nil }
        }
        .onDisappear { location.stopHeading() }
    }

    /// Varifrån vinden kommer relativt dit telefonen pekar (0 = rakt emot).
    private func relAngle(wind: Double, heading: Double) -> Double {
        ((wind - heading).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }
}
