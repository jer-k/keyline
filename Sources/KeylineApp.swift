import SwiftUI

@main
struct KeylineApp: App {
    var body: some Scene {
        #if os(macOS)
        Window("Keyline", id: "main") {
            PracticeView().frame(minWidth: 760, minHeight: 520)
        }
        .defaultSize(width: 960, height: 700)
        #else
        WindowGroup { PracticeView() }
        #endif
    }
}
