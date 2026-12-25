import SwiftUI

struct GarageView: View {
    @ObservedObject var session: GameSession
    @ObservedObject var garage: Garage

    private let columns = [GridItem(.adaptive(minimum: 260), spacing: 14)]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                CarPreview(color: garage.paint.color)
                    .frame(width: 110, height: 210)
                paints
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(Upgrade.allCases) { upgrade in
                        UpgradeRow(garage: garage, upgrade: upgrade)
                    }
                }
                BigButton(title: "CORRER", color: .orange) { session.startRace() }
                    .frame(maxWidth: 420)
                Text("Arraste o dedo para dirigir. Passe raspando nos carros e pegue moedas para encher o turbo.")
                    .font(.callout)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Color(red: 0.08, green: 0.09, blue: 0.13).ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Garagem Turbo")
                    .font(.largeTitle.bold())
                    .foregroundColor(.white)
                Text("Recorde: \(garage.best) m").foregroundColor(.gray)
            }
            Spacer()
            Badge(icon: "circle.fill", text: "\(garage.coins)", tint: .yellow)
        }
    }

    private var paints: some View {
        HStack(spacing: 14) {
            ForEach(Paint.all) { paint in
                PaintButton(garage: garage, paint: paint)
            }
        }
    }
}

struct PaintButton: View {
    @ObservedObject var garage: Garage
    let paint: Paint

    private var owned: Bool { garage.ownedPaints.contains(paint.id) }
    private var selected: Bool { garage.paintID == paint.id }

    var body: some View {
        Button(action: {
            if garage.choose(paint) { Sound.shared.play(.buy) }
        }) {
            VStack(spacing: 6) {
                Circle()
                    .fill(paint.color)
                    .frame(width: 44, height: 44)
                    .overlay(Circle().stroke(Color.white, lineWidth: selected ? 4 : 0))
                Text(owned ? " " : "\(paint.price)")
                    .font(.caption.bold())
                    .foregroundColor(.yellow)
            }
        }
        .disabled(!owned && garage.coins < paint.price)
        .opacity(owned || garage.coins >= paint.price ? 1 : 0.45)
        .accessibilityLabel(paint.name)
    }
}

struct UpgradeRow: View {
    @ObservedObject var garage: Garage
    let upgrade: Upgrade

    private var priceText: String {
        if let price = Upgrade.price(at: garage.level(upgrade)) { return "\(price)" }
        return "MÁX"
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: upgrade.icon)
                .font(.title)
                .foregroundColor(.orange)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 5) {
                Text(upgrade.title).font(.headline).foregroundColor(.white)
                Text(upgrade.detail).font(.caption).foregroundColor(.gray)
                HStack(spacing: 4) {
                    ForEach(0..<Upgrade.maxLevel, id: \.self) { i in
                        Capsule()
                            .fill(i < garage.level(upgrade) ? Color.orange : Color.white.opacity(0.18))
                            .frame(width: 18, height: 6)
                    }
                }
            }
            Spacer()
            Button(action: {
                if garage.buy(upgrade) { Sound.shared.play(.buy) }
            }) {
                Text(priceText)
                    .font(.headline)
                    .foregroundColor(.black)
                    .frame(width: 66, height: 46)
                    .background(garage.canBuy(upgrade) ? Color.yellow : Color.gray)
                    .cornerRadius(12)
            }
            .disabled(!garage.canBuy(upgrade))
            .accessibilityLabel("Melhorar \(upgrade.title), \(priceText)")
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(18)
    }
}

struct CarPreview: View {
    let color: Color

    private let glass = Color(red: 0.08, green: 0.12, blue: 0.20)

    var body: some View {
        ZStack {
            HStack {
                wheels
                Spacer()
                wheels
            }
            RoundedRectangle(cornerRadius: 28).fill(color).padding(.horizontal, 6)
            VStack(spacing: 0) {
                Rectangle().fill(Color.white).frame(width: 18, height: 50)
                RoundedRectangle(cornerRadius: 10).fill(glass).frame(width: 74, height: 36)
                Rectangle().fill(Color.white).frame(width: 18, height: 50)
                RoundedRectangle(cornerRadius: 8).fill(glass).frame(width: 70, height: 24)
                Spacer()
            }
        }
        .accessibilityHidden(true)
    }

    private var wheels: some View {
        VStack {
            RoundedRectangle(cornerRadius: 6).fill(Color.black).frame(width: 20, height: 48)
            Spacer()
            RoundedRectangle(cornerRadius: 6).fill(Color.black).frame(width: 20, height: 48)
        }
        .padding(.vertical, 24)
    }
}
