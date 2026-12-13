import SwiftUI

@main
struct PensieveApp: App {
    @StateObject private var store = NoteStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
        }
    }
}
