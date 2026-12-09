import SwiftUI

@main
struct FlatradarApp: App {
    var body: some Scene {
        WindowGroup {
            WebContainer()
                .ignoresSafeArea(.container, edges: .bottom)
                .background(Color(red: 0.96, green: 0.97, blue: 0.98))
                .preferredColorScheme(.light)
        }
    }
}
