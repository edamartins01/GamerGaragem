import Foundation

// Regras da corrida, sem nada de tela.
// Unidade de medida: 1.0 = largura de uma faixa. O carro do jogador fica em y = 0
// e o trânsito vem de cima (y positivo) para baixo.

struct CarStats: Equatable {
    var topSpeed: Double
    var steering: Double
    var armor: Int
    var magnet: Double
}

struct TrafficCar {
    let id: Int
    let lane: Int
    var y: Double
    let style: Int
    var passed = false

    var x: Double { Double(lane) + 0.5 }
}

struct Coin {
    let id: Int
    var x: Double
    var y: Double
}

enum RaceEvent: Equatable {
    case coin
    case nearMiss
    case hit
    case smash
    case crash
    case turbo
}

struct RaceModel {
    static let lanes = 4
    static let carWidth = 0.56
    static let carLength = 1.1
    static let trafficSpeed = 4.0
    static let startSpeed = 6.5
    static let turboDuration = 3.0

    let stats: CarStats
    let spawnY: Double
    let despawnY: Double

    private(set) var x = 2.5
    var targetX = 2.5
    private(set) var cruise = RaceModel.startSpeed
    private(set) var distance = 0.0
    private(set) var coinsCollected = 0
    private(set) var armor: Int
    private(set) var turboCharge = 0.0
    private(set) var turboLeft = 0.0
    private(set) var safeTime = 0.0
    private(set) var isOver = false
    private(set) var traffic: [TrafficCar] = []
    private(set) var coins: [Coin] = []

    private var untilNextRow = 0.0
    private var nextID = 0

    init(stats: CarStats, spawnY: Double, despawnY: Double) {
        self.stats = stats
        self.spawnY = spawnY
        self.despawnY = despawnY
        self.armor = stats.armor
    }

    var isTurbo: Bool { turboLeft > 0 }
    var speed: Double { cruise + (isTurbo ? 4.0 : 0.0) }
    var meters: Int { Int(distance * 4) }
    /// Moedas ganhas no total: as coletadas mais 1 a cada 100 m.
    var reward: Int { coinsCollected + meters / 100 }

    mutating func startTurbo() -> Bool {
        guard !isOver, !isTurbo, turboCharge >= 1 else { return false }
        turboCharge = 0
        turboLeft = RaceModel.turboDuration
        return true
    }

    mutating func update(_ dt: Double) -> [RaceEvent] {
        guard !isOver, dt > 0 else { return [] }
        var events: [RaceEvent] = []

        if turboLeft > 0 {
            turboLeft -= dt
            if turboLeft <= 0 {
                turboLeft = 0
                safeTime = max(safeTime, 1.0)
            }
        }
        safeTime = max(0, safeTime - dt)
        cruise = min(stats.topSpeed, cruise + 0.09 * dt)
        distance += speed * dt

        // Direção: o carro persegue o dedo.
        let half = RaceModel.carWidth / 2
        let goal = min(max(targetX, half), Double(RaceModel.lanes) - half)
        let step = stats.steering * dt
        x += min(max(goal - x, -step), step)

        let relative = (speed - RaceModel.trafficSpeed) * dt
        for i in traffic.indices { traffic[i].y -= relative }

        moveCoins(dt, events: &events)
        checkTraffic(&events)

        traffic.removeAll { $0.y < despawnY }
        coins.removeAll { $0.y < despawnY }

        untilNextRow -= relative
        if untilNextRow <= 0 { spawnRow() }
        return events
    }

    private mutating func moveCoins(_ dt: Double, events: inout [RaceEvent]) {
        var kept: [Coin] = []
        for var coin in coins {
            coin.y -= speed * dt
            let dx = x - coin.x
            let dy = -coin.y
            let gap = (dx * dx + dy * dy).squareRoot()
            if abs(dx) < 0.45 && abs(dy) < 0.75 {
                coinsCollected += 1
                charge(0.04)
                events.append(.coin)
                continue
            }
            if gap < stats.magnet && gap > 0 {
                let pull = min(gap, 9 * dt)
                coin.x += dx / gap * pull
                coin.y += dy / gap * pull
            }
            kept.append(coin)
        }
        coins = kept
    }

    private mutating func checkTraffic(_ events: inout [RaceEvent]) {
        var kept: [TrafficCar] = []
        for var car in traffic {
            let dx = abs(car.x - x)
            let touching = dx < RaceModel.carWidth * 0.9
                && abs(car.y) < RaceModel.carLength * 0.92

            if touching && !isOver {
                if isTurbo {
                    coinsCollected += 2
                    events.append(.smash)
                    continue
                }
                if safeTime <= 0 {
                    if armor > 0 {
                        armor -= 1
                        safeTime = 1.5
                        events.append(.hit)
                        continue
                    }
                    isOver = true
                    events.append(.crash)
                }
            }
            if !car.passed && car.y < -RaceModel.carLength {
                car.passed = true
                if dx < 1.05 && !isTurbo && safeTime <= 0 {
                    charge(0.12)
                    events.append(.nearMiss)
                }
            }
            kept.append(car)
        }
        traffic = kept
    }

    private mutating func charge(_ amount: Double) {
        if !isTurbo { turboCharge = min(1, turboCharge + amount) }
    }

    // O trânsito anda todo na mesma velocidade e cada fileira ocupa no máximo
    // 2 das 4 faixas, então sempre existe passagem.
    private mutating func spawnRow() {
        let lanes = Array(0..<RaceModel.lanes).shuffled()
        let twoCars = Double.random(in: 0..<1) < min(0.85, 0.3 + distance / 900)
        let blocked = twoCars ? 2 : 1
        for lane in lanes.prefix(blocked) {
            traffic.append(TrafficCar(id: makeID(), lane: lane, y: spawnY,
                                      style: Int.random(in: 0..<5)))
        }
        if Double.random(in: 0..<1) < 0.65 {
            let coinX = Double(lanes[blocked]) + 0.5
            for i in 0..<3 {
                coins.append(Coin(id: makeID(), x: coinX, y: spawnY + Double(i) * 0.7))
            }
        }
        let closing = speed - RaceModel.trafficSpeed
        untilNextRow = 2.4 + closing * 0.45 + Double.random(in: 0..<1.2)
    }

    private mutating func makeID() -> Int {
        nextID += 1
        return nextID
    }
}
