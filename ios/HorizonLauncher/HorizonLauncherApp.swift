import SwiftUI
@main struct HorizonLauncherApp: App {
    @State private var store = LauncherStore()
    var body: some Scene { WindowGroup { ContentView().environment(store) } }
}
