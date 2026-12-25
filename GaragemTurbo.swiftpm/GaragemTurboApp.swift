import SwiftUI

@main
struct GaragemTurboApp: App {
    @StateObject private var session = GameSession()

    var body: some Scene {
        WindowGroup {
            RootView(session: session, garage: session.garage)
                .preferredColorScheme(.dark)
        }
    }
}
