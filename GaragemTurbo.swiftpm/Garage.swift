import SwiftUI

enum Upgrade: String, CaseIterable, Identifiable {
    case engine, steering, armor, magnet

    static let maxLevel = 5
    private static let prices = [30, 70, 140, 250, 400]

    var id: String { rawValue }

    var title: String {
        switch self {
        case .engine: return "Motor"
        case .steering: return "Direção"
        case .armor: return "Blindagem"
        case .magnet: return "Ímã"
        }
    }

    var detail: String {
        switch self {
        case .engine: return "Mais velocidade máxima"
        case .steering: return "Responde mais rápido"
        case .armor: return "Aguenta mais batidas"
        case .magnet: return "Puxa moedas de longe"
        }
    }

    var icon: String {
        switch self {
        case .engine: return "speedometer"
        case .steering: return "arrow.left.and.right"
        case .armor: return "shield.fill"
        case .magnet: return "bolt.fill"
        }
    }

    /// Preço para sair do nível atual; nil quando já está no máximo.
    static func price(at level: Int) -> Int? {
        level < prices.count ? prices[level] : nil
    }
}

struct Paint: Identifiable {
    let id: Int
    let name: String
    let red: Double
    let green: Double
    let blue: Double
    let price: Int

    var color: Color { Color(red: red, green: green, blue: blue) }

    static let all = [
        Paint(id: 0, name: "Laranja", red: 1.00, green: 0.45, blue: 0.10, price: 0),
        Paint(id: 1, name: "Azul", red: 0.15, green: 0.50, blue: 1.00, price: 40),
        Paint(id: 2, name: "Verde", red: 0.20, green: 0.80, blue: 0.40, price: 40),
        Paint(id: 3, name: "Rosa", red: 1.00, green: 0.30, blue: 0.60, price: 80),
        Paint(id: 4, name: "Roxo", red: 0.60, green: 0.35, blue: 0.95, price: 80),
        Paint(id: 5, name: "Dourado", red: 0.95, green: 0.75, blue: 0.20, price: 300)
    ]
}

/// Tudo que fica salvo no iPad entre uma partida e outra.
final class Garage: ObservableObject {
    @Published private(set) var coins: Int
    @Published private(set) var best: Int
    @Published private(set) var levels: [String: Int]
    @Published private(set) var ownedPaints: [Int]
    @Published private(set) var paintID: Int

    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        coins = store.integer(forKey: "coins")
        best = store.integer(forKey: "best")
        levels = (store.dictionary(forKey: "levels") as? [String: Int]) ?? [:]
        ownedPaints = (store.array(forKey: "paints") as? [Int]) ?? [0]
        paintID = store.integer(forKey: "paint")
    }

    var paint: Paint { Paint.all.first { $0.id == paintID } ?? Paint.all[0] }

    var stats: CarStats {
        CarStats(topSpeed: 9.0 + 0.5 * Double(level(.engine)),
                 steering: 5.0 + 1.0 * Double(level(.steering)),
                 armor: level(.armor),
                 magnet: level(.magnet) == 0 ? 0 : 0.8 + 0.4 * Double(level(.magnet)))
    }

    func level(_ upgrade: Upgrade) -> Int { levels[upgrade.rawValue] ?? 0 }

    func canBuy(_ upgrade: Upgrade) -> Bool {
        guard let price = Upgrade.price(at: level(upgrade)) else { return false }
        return coins >= price
    }

    func buy(_ upgrade: Upgrade) -> Bool {
        let current = level(upgrade)
        guard let price = Upgrade.price(at: current), coins >= price else { return false }
        coins -= price
        levels[upgrade.rawValue] = current + 1
        save()
        return true
    }

    /// Usa a pintura; se ainda não foi comprada, compra antes.
    func choose(_ paint: Paint) -> Bool {
        if !ownedPaints.contains(paint.id) {
            guard coins >= paint.price else { return false }
            coins -= paint.price
            ownedPaints.append(paint.id)
        }
        paintID = paint.id
        save()
        return true
    }

    /// Guarda o resultado e diz se foi recorde.
    func finishRace(meters: Int, reward: Int) -> Bool {
        let record = meters > best
        coins += reward
        best = max(best, meters)
        save()
        return record
    }

    private func save() {
        store.set(coins, forKey: "coins")
        store.set(best, forKey: "best")
        store.set(levels, forKey: "levels")
        store.set(ownedPaints, forKey: "paints")
        store.set(paintID, forKey: "paint")
    }
}
