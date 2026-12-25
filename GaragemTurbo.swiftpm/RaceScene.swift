import SpriteKit

final class RaceScene: SKScene {
    weak var session: GameSession?

    private let world = SKNode()
    private let roadLayer = SKNode()
    private let itemLayer = SKNode()
    private var dashes: [SKNode] = []
    private var props: [SKNode] = []
    private var trafficNodes: [Int: SKNode] = [:]
    private var coinNodes: [Int: SKNode] = [:]
    private var playerNode = SKNode()
    private var race: RaceModel?
    private var lastTime: TimeInterval?

    private var unit: CGFloat = 80
    private var playerY: CGFloat = 150
    private let dashSpacing = 1.6
    private let propSpacing = 2.2

    private var roadLeft: CGFloat { size.width / 2 - unit * CGFloat(RaceModel.lanes) / 2 }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.13, green: 0.36, blue: 0.24, alpha: 1)
        addChild(world)
        world.addChild(roadLayer)
        world.addChild(itemLayer)
        layoutRoad()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("Esta cena é criada só por código")
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        // Também roda ao girar o iPad no meio da corrida.
        guard world.parent != nil, size.width > 1, size.height > 1 else { return }
        layoutRoad()
        sync()
    }

    // MARK: - Corrida

    func prepareRace(stats: CarStats, paint: Paint) {
        // 14 faixas de distância cobrem a tela em qualquer orientação.
        race = RaceModel(stats: stats, spawnY: 14, despawnY: -4)
        lastTime = nil
        world.removeAllActions()
        world.position = .zero
        itemLayer.removeAllChildren()
        trafficNodes = [:]
        coinNodes = [:]
        playerNode = RaceScene.makeCar(
            color: SKColor(red: CGFloat(paint.red), green: CGFloat(paint.green),
                           blue: CGFloat(paint.blue), alpha: 1),
            isPlayer: true)
        playerNode.zPosition = 5
        itemLayer.addChild(playerNode)
        sync()
    }

    func fireTurbo() {
        guard var current = race, current.startTurbo() else { return }
        race = current
        Sound.shared.play(.turbo)
    }

    override func update(_ currentTime: TimeInterval) {
        guard let session = session, session.phase == .racing, var current = race else {
            lastTime = nil
            return
        }
        // Limita o salto de tempo para o carro nunca atravessar outro.
        let dt = min(currentTime - (lastTime ?? currentTime), 1.0 / 20.0)
        lastTime = currentTime

        let events = current.update(dt)
        race = current
        sync()
        session.show(current)
        for event in events { react(to: event) }
        if current.isOver { session.finish(current) }
    }

    private func react(to event: RaceEvent) {
        switch event {
        case .coin:
            Sound.shared.play(.coin)
        case .nearMiss:
            Sound.shared.play(.nearMiss)
            floatText("FINO!", color: .cyan)
        case .hit:
            Sound.shared.play(.crash)
            shake()
            floatText("BLINDAGEM!", color: .orange)
        case .smash:
            Sound.shared.play(.crash)
            floatText("+2", color: .yellow)
        case .crash:
            Sound.shared.play(.crash)
            shake()
        case .turbo:
            break
        }
    }

    // MARK: - Toque

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        steer(touches)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        steer(touches)
    }

    private func steer(_ touches: Set<UITouch>) {
        guard let touch = touches.first else { return }
        race?.targetX = Double((touch.location(in: self).x - roadLeft) / unit)
    }

    // MARK: - Desenho

    private func point(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: roadLeft + CGFloat(x) * unit, y: playerY + CGFloat(y) * unit)
    }

    private func layoutRoad() {
        unit = min(size.width / 4.6, size.height / 9)
        playerY = max(unit * 1.4, size.height * 0.17)
        roadLayer.removeAllChildren()
        dashes = []
        props = []

        let width = unit * CGFloat(RaceModel.lanes)
        let road = SKSpriteNode(color: SKColor(red: 0.17, green: 0.18, blue: 0.22, alpha: 1),
                                size: CGSize(width: width, height: size.height * 1.2))
        road.position = CGPoint(x: size.width / 2, y: size.height / 2)
        roadLayer.addChild(road)

        for side in [CGFloat(-1), CGFloat(1)] {
            let edge = SKSpriteNode(color: .white,
                                    size: CGSize(width: unit * 0.06, height: size.height * 1.2))
            edge.position = CGPoint(x: size.width / 2 + side * width / 2, y: size.height / 2)
            edge.zPosition = 1
            roadLayer.addChild(edge)
        }

        let rows = Int(size.height / unit / CGFloat(dashSpacing)) + 3
        for _ in 0..<rows {
            let row = SKNode()
            row.zPosition = 1
            for lane in 1..<RaceModel.lanes {
                let dash = SKSpriteNode(color: SKColor(white: 1, alpha: 0.45),
                                        size: CGSize(width: unit * 0.05, height: unit * 0.7))
                dash.position = CGPoint(x: roadLeft + CGFloat(lane) * unit, y: 0)
                row.addChild(dash)
            }
            roadLayer.addChild(row)
            dashes.append(row)
        }

        let propRows = Int(size.height / unit / CGFloat(propSpacing)) + 3
        for i in 0..<propRows {
            let row = SKNode()
            for side in [CGFloat(-1), CGFloat(1)] {
                let offset = unit * (i % 2 == 0 ? 0.8 : 1.7)
                let tree = SKShapeNode(circleOfRadius: unit * (i % 2 == 0 ? 0.38 : 0.55))
                tree.fillColor = SKColor(red: 0.10, green: 0.50, blue: 0.28, alpha: 1)
                tree.strokeColor = SKColor(red: 0.07, green: 0.28, blue: 0.17, alpha: 1)
                tree.lineWidth = 3
                tree.position = CGPoint(x: size.width / 2 + side * (width / 2 + offset), y: 0)
                row.addChild(tree)
            }
            roadLayer.addChild(row)
            props.append(row)
        }
        scrollRoad()
    }

    private func scrollRoad() {
        let distance = race?.distance ?? 0
        scroll(dashes, spacing: dashSpacing, distance: distance)
        // As árvores se repetem em pares (perto e longe da pista).
        scroll(props, spacing: propSpacing, distance: distance)
    }

    private func scroll(_ rows: [SKNode], spacing: Double, distance: Double) {
        let total = spacing * Double(rows.count)
        guard total > 0 else { return }
        for (i, row) in rows.enumerated() {
            var y = (Double(i) * spacing - distance).truncatingRemainder(dividingBy: total)
            if y < 0 { y += total }
            row.position = CGPoint(x: 0, y: CGFloat(y - spacing) * unit)
        }
    }

    private func sync() {
        scrollRoad()
        guard let race = race else { return }

        playerNode.position = point(race.x, 0)
        playerNode.setScale(unit)
        let lean = min(max(race.targetX - race.x, -1), 1)
        playerNode.zRotation = CGFloat(-lean * 0.14)
        let blinking = race.safeTime > 0 && Int(race.safeTime * 10) % 2 == 0
        playerNode.alpha = blinking ? 0.35 : 1
        playerNode.childNode(withName: "flame")?.isHidden = !race.isTurbo

        var liveCars = Set<Int>()
        for car in race.traffic {
            liveCars.insert(car.id)
            let node = trafficNodes[car.id] ?? addTraffic(car)
            node.position = point(car.x, car.y)
            node.setScale(unit)
        }
        for (id, node) in trafficNodes where !liveCars.contains(id) {
            node.removeFromParent()
            trafficNodes[id] = nil
        }

        var liveCoins = Set<Int>()
        for coin in race.coins {
            liveCoins.insert(coin.id)
            let node = coinNodes[coin.id] ?? addCoin(coin)
            node.position = point(coin.x, coin.y)
            node.setScale(unit)
        }
        for (id, node) in coinNodes where !liveCoins.contains(id) {
            node.removeFromParent()
            coinNodes[id] = nil
        }
    }

    private func addTraffic(_ car: TrafficCar) -> SKNode {
        let colors: [SKColor] = [
            SKColor(red: 0.80, green: 0.22, blue: 0.22, alpha: 1),
            SKColor(red: 0.85, green: 0.85, blue: 0.88, alpha: 1),
            SKColor(red: 0.30, green: 0.45, blue: 0.70, alpha: 1),
            SKColor(red: 0.55, green: 0.55, blue: 0.60, alpha: 1),
            SKColor(red: 0.75, green: 0.65, blue: 0.30, alpha: 1)
        ]
        let node = RaceScene.makeCar(color: colors[car.style % colors.count], isPlayer: false)
        node.zPosition = 4
        itemLayer.addChild(node)
        trafficNodes[car.id] = node
        return node
    }

    private func addCoin(_ coin: Coin) -> SKNode {
        let node = SKShapeNode(circleOfRadius: 0.18)
        node.fillColor = SKColor(red: 1.0, green: 0.82, blue: 0.20, alpha: 1)
        node.strokeColor = SKColor(red: 0.80, green: 0.55, blue: 0.05, alpha: 1)
        node.lineWidth = 0.05
        node.zPosition = 3
        itemLayer.addChild(node)
        coinNodes[coin.id] = node
        return node
    }

    /// Carro visto de cima, medido em faixas; quem usa aplica a escala.
    private static func makeCar(color: SKColor, isPlayer: Bool) -> SKNode {
        let car = SKNode()
        let w = CGFloat(RaceModel.carWidth)
        let h = CGFloat(RaceModel.carLength)

        func box(_ width: CGFloat, _ height: CGFloat, _ x: CGFloat, _ y: CGFloat,
                 _ fill: SKColor, _ radius: CGFloat, _ z: CGFloat) {
            let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
            let node = SKShapeNode(rect: rect, cornerRadius: radius)
            node.fillColor = fill
            node.strokeColor = .clear
            node.lineWidth = 0
            node.position = CGPoint(x: x, y: y)
            node.zPosition = z
            car.addChild(node)
        }

        let glass = SKColor(red: 0.08, green: 0.12, blue: 0.20, alpha: 1)
        for x in [-w / 2, w / 2] {
            for y in [-h * 0.28, h * 0.28] {
                box(0.12, 0.26, x, y, .black, 0.04, 0)
            }
        }
        box(w, h, 0, 0, color, 0.14, 0.1)
        box(w * 0.74, h * 0.18, 0, h * 0.16, glass, 0.05, 0.2)
        box(w * 0.70, h * 0.12, 0, -h * 0.26, glass, 0.04, 0.2)
        for x in [-w * 0.32, w * 0.32] {
            box(0.12, 0.06, x, h * 0.46, .yellow, 0.02, 0.2)
            box(0.12, 0.06, x, -h * 0.46, .red, 0.02, 0.2)
        }

        if isPlayer {
            box(0.10, h * 0.22, 0, h * 0.36, .white, 0.02, 0.2)
            box(0.10, h * 0.26, 0, -h * 0.05, .white, 0.02, 0.2)
            let flame = SKShapeNode(ellipseOf: CGSize(width: 0.28, height: 0.7))
            flame.name = "flame"
            flame.fillColor = .cyan
            flame.strokeColor = .white
            flame.lineWidth = 0.04
            flame.position = CGPoint(x: 0, y: -h * 0.72)
            flame.zPosition = -0.1
            flame.isHidden = true
            car.addChild(flame)
        }
        return car
    }

    private func floatText(_ text: String, color: SKColor) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = unit * 0.36
        label.fontColor = color
        label.position = CGPoint(x: playerNode.position.x, y: playerNode.position.y + unit)
        label.zPosition = 10
        itemLayer.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: unit, duration: 0.6), .fadeOut(withDuration: 0.6)]),
            .removeFromParent()
        ]))
    }

    private func shake() {
        let d = unit * 0.12
        world.run(.sequence([
            .moveBy(x: d, y: 0, duration: 0.04),
            .moveBy(x: -2 * d, y: 0, duration: 0.08),
            .moveBy(x: 2 * d, y: 0, duration: 0.08),
            .moveBy(x: -d, y: 0, duration: 0.04),
            .move(to: .zero, duration: 0.02)
        ]))
    }
}
