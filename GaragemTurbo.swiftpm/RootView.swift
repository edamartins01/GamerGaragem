import SpriteKit
import SwiftUI

struct RootView: View {
    @ObservedObject var session: GameSession
    @ObservedObject var garage: Garage

    var body: some View {
        ZStack {
            if session.phase == .garage {
                GarageView(session: session, garage: garage)
            } else {
                SpriteView(scene: session.scene)
                    .ignoresSafeArea()
                HUDView(session: session)
                if session.phase == .paused {
                    PauseCard(session: session)
                }
                if session.phase == .over {
                    ResultCard(session: session)
                }
            }
        }
        .statusBar(hidden: true)
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.willResignActiveNotification)) { _ in
            session.pause()
        }
    }
}

// MARK: - Durante a corrida

struct HUDView: View {
    @ObservedObject var session: GameSession

    var body: some View {
        VStack {
            HStack(spacing: 12) {
                Badge(icon: "flag.fill", text: "\(session.meters) m", tint: .white)
                Badge(icon: "circle.fill", text: "\(session.coins)", tint: .yellow)
                if session.armor > 0 {
                    Badge(icon: "shield.fill", text: "\(session.armor)", tint: .cyan)
                }
                Spacer()
                Button(action: { session.pause() }) {
                    Image(systemName: "pause.fill")
                        .font(.title)
                        .foregroundColor(.white)
                        .frame(width: 60, height: 60)
                        .background(Color.black.opacity(0.55))
                        .cornerRadius(16)
                }
                .accessibilityLabel("Pausar")
            }
            Spacer()
            HStack {
                Spacer()
                TurboButton(percent: session.turboPercent) { session.turbo() }
            }
        }
        .padding(20)
    }
}

struct Badge: View {
    let icon: String
    let text: String
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(tint)
            Text(text)
                .foregroundColor(.white)
                .monospacedDigit()
        }
        .font(.title2.bold())
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.55))
        .cornerRadius(16)
    }
}

struct TurboButton: View {
    let percent: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.black.opacity(0.6))
                Circle()
                    .trim(from: 0, to: CGFloat(percent) / 100)
                    .stroke(Color.cyan, lineWidth: 10)
                    .rotationEffect(.degrees(-90))
                    .padding(8)
                VStack(spacing: 2) {
                    Image(systemName: "flame.fill").font(.title)
                    Text("TURBO").font(.caption.bold())
                }
                .foregroundColor(percent >= 100 ? .cyan : .gray)
            }
            .frame(width: 116, height: 116)
        }
    }
}

// MARK: - Cartões

struct PauseCard: View {
    @ObservedObject var session: GameSession

    var body: some View {
        Card {
            Text("Pausado").font(.largeTitle.bold())
            BigButton(title: "Continuar", color: .orange) { session.resume() }
            // Sair pela pausa descarta a corrida.
            BigButton(title: "Desistir da corrida", color: .gray) { session.goToGarage() }
        }
    }
}

struct ResultCard: View {
    @ObservedObject var session: GameSession

    var body: some View {
        Card {
            Text(session.isRecord ? "Novo recorde!" : "Bateu!")
                .font(.largeTitle.bold())
                .foregroundColor(session.isRecord ? .yellow : .white)
            Text("\(session.meters) m")
                .font(.system(size: 64, weight: .heavy, design: .rounded))
            Text("+\(session.reward) moedas")
                .font(.title2.bold())
                .foregroundColor(.yellow)
            BigButton(title: "Correr de novo", color: .orange) { session.startRace() }
            BigButton(title: "Garagem", color: .blue) { session.goToGarage() }
        }
    }
}

struct Card<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: 18) { content }
                .foregroundColor(.white)
                .padding(32)
                .frame(maxWidth: 420)
                .background(Color(red: 0.12, green: 0.13, blue: 0.18))
                .cornerRadius(28)
                .padding(20)
        }
    }
}

struct BigButton: View {
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(color)
                .cornerRadius(18)
        }
    }
}
