import SwiftUI

/// Liga a tela (SwiftUI) à corrida (SpriteKit).
final class GameSession: ObservableObject {
    enum Phase {
        case garage, racing, paused, over
    }

    @Published private(set) var phase = Phase.garage
    @Published private(set) var meters = 0
    @Published private(set) var coins = 0
    @Published private(set) var armor = 0
    @Published private(set) var turboPercent = 0
    @Published private(set) var reward = 0
    @Published private(set) var isRecord = false

    let garage = Garage()
    let scene = RaceScene(size: CGSize(width: 1024, height: 768))

    init() {
        scene.session = self
    }

    func startRace() {
        scene.prepareRace(stats: garage.stats, paint: garage.paint)
        isRecord = false
        phase = .racing
    }

    func pause() {
        if phase == .racing { phase = .paused }
    }

    func resume() {
        if phase == .paused { phase = .racing }
    }

    func goToGarage() {
        phase = .garage
    }

    func turbo() {
        if phase == .racing { scene.fireTurbo() }
    }

    /// Chamado a cada quadro; só publica o que mudou para não redesenhar à toa.
    func show(_ race: RaceModel) {
        if meters != race.meters { meters = race.meters }
        if coins != race.coinsCollected { coins = race.coinsCollected }
        if armor != race.armor { armor = race.armor }
        let level = race.isTurbo ? race.turboLeft / RaceModel.turboDuration : race.turboCharge
        let percent = Int((level * 100).rounded())
        if turboPercent != percent { turboPercent = percent }
    }

    func finish(_ race: RaceModel) {
        reward = race.reward
        isRecord = garage.finishRace(meters: race.meters, reward: race.reward)
        phase = .over
    }
}
