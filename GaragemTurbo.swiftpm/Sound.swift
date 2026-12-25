import AVFoundation
import Foundation

/// Efeitos sonoros gerados por código, sem arquivos de áudio.
final class Sound {
    enum Effect: CaseIterable {
        case coin, nearMiss, crash, turbo, buy
    }

    static let shared = Sound()
    private var players: [Effect: AVAudioPlayer] = [:]

    private init() {
        // .ambient respeita o modo silencioso e não interrompe a música do iPad.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for effect in Effect.allCases {
            if let player = try? AVAudioPlayer(data: Sound.wav(for: effect)) {
                player.volume = 0.5
                player.prepareToPlay()
                players[effect] = player
            }
        }
    }

    func play(_ effect: Effect) {
        guard let player = players[effect] else { return }
        player.currentTime = 0
        player.play()
    }

    static func wav(for effect: Effect) -> Data {
        switch effect {
        case .coin: return tone(from: 990, to: 1320, seconds: 0.12, noise: 0)
        case .nearMiss: return tone(from: 500, to: 800, seconds: 0.15, noise: 0.1)
        case .crash: return tone(from: 160, to: 40, seconds: 0.6, noise: 0.8)
        case .turbo: return tone(from: 200, to: 900, seconds: 0.6, noise: 0.25)
        case .buy: return tone(from: 660, to: 1320, seconds: 0.25, noise: 0)
        }
    }

    private static func tone(from start: Double, to end: Double,
                             seconds: Double, noise: Double) -> Data {
        let rate = 22_050
        let count = Int(Double(rate) * seconds)
        var data = Data()

        func put32(_ value: Int) {
            for shift in [0, 8, 16, 24] { data.append(UInt8((value >> shift) & 0xFF)) }
        }
        func put16(_ value: Int) {
            for shift in [0, 8] { data.append(UInt8((value >> shift) & 0xFF)) }
        }

        data.append(contentsOf: Array("RIFF".utf8))
        put32(36 + count * 2)
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        put32(16)
        put16(1)          // PCM
        put16(1)          // mono
        put32(rate)
        put32(rate * 2)
        put16(2)
        put16(16)
        data.append(contentsOf: Array("data".utf8))
        put32(count * 2)

        var phase = 0.0
        for i in 0..<count {
            let t = Double(i) / Double(count)
            phase += 2 * Double.pi * (start + (end - start) * t) / Double(rate)
            let mix = sin(phase) * (1 - noise) + Double.random(in: -1...1) * noise
            let envelope = min(1, t * 30) * (1 - t)
            put16(Int(mix * envelope * 26_000))
        }
        return data
    }
}
