import SwiftUI

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1)
                    .foregroundStyle(Theme.muted)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
    }
}

/// Rad med etikett och −/+ knappar.
struct StepperRow: View {
    let label: String
    @Binding var value: Double
    var step: Double = 1
    var minValue: Double = -999
    var display: (Double) -> String

    var body: some View {
        HStack {
            Text(label).foregroundStyle(Theme.muted)
            Spacer()
            Button { value = max(minValue, value - step) } label: { Image(systemName: "minus").frame(width: 28, height: 22) }
                .buttonStyle(.bordered)
            Text(display(value))
                .font(.body.weight(.bold).monospacedDigit())
                .frame(minWidth: 78)
            Button { value += step } label: { Image(systemName: "plus").frame(width: 28, height: 22) }
                .buttonStyle(.bordered)
        }
    }
}

/// Valknappar som radbryts (för läge/green där segmenterad kontroll blir för trång).
struct ChipPicker<T: Hashable & Identifiable>: View {
    let items: [T]
    @Binding var selection: T
    let label: (T) -> String

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 6)], spacing: 6) {
            ForEach(items) { item in
                let on = item == selection
                Button { selection = item } label: {
                    Text(label(item))
                        .font(.subheadline.weight(on ? .bold : .regular))
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(on ? Color.black : Theme.text)
                        .background(on ? Theme.accent : Theme.card2, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Ett alternativ: klubba, urtavla, sving och hur nära det hamnar.
struct OptionRow: View {
    let p: Prediction
    let engine: Engine
    let isBest: Bool

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(p.wedge.name).font(.title2.weight(.heavy))
                Text("\(Int(p.wedge.loft))°").font(.caption).foregroundStyle(Theme.muted)
            }
            .frame(minWidth: 56, alignment: .leading)
            ClockView(swing: p.swing, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(engine.t(p.swing.rawValue + "L")).font(.headline)
                    if isBest {
                        Text(engine.t("best"))
                            .font(.caption2.weight(.heavy))
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 6))
                            .foregroundStyle(.black)
                    }
                }
                Text(subtitle).font(.caption).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                Text(engine.fmt(engine.metric(p))).font(.title3.weight(.bold).monospacedDigit())
                Text(engine.diffText(p))
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .foregroundStyle(engine.diffColor(p))
                    .background(engine.diffColor(p).opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(12)
        .background(Theme.card2, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(isBest ? Theme.accent : .clear, lineWidth: 2))
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        var s = engine.cond.mode == .total
            ? String(format: engine.t("rollTxt"), "\(Int(p.carry.rounded()))", "\(Int(p.roll.rounded()))")
            : engine.clockLabel(p.swing)
        if p.estimated { s += " · ~" }
        return s
    }
}

struct TipView: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("💡")
            Text(text).font(.subheadline)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .leading) { Rectangle().fill(Theme.accent).frame(width: 4) }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Binding mellan ett valfritt tal och ett textfält (tomt fält = nil).
extension Binding where Value == Double? {
    func asText() -> Binding<String> {
        Binding<String>(
            get: { self.wrappedValue.map { String(Int($0.rounded())) } ?? "" },
            set: { s in
                let cleaned = s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
                self.wrappedValue = cleaned.isEmpty ? nil : Double(cleaned).map { $0.rounded() } ?? self.wrappedValue
            }
        )
    }
}

extension Binding where Value == Double {
    func asText() -> Binding<String> {
        Binding<String>(
            get: { String(Int(self.wrappedValue.rounded())) },
            set: { s in
                let cleaned = s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
                if let v = Double(cleaned) { self.wrappedValue = v }
            }
        )
    }
}
