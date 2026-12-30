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
        WindowGroup {
            #if targetEnvironment(simulator) && DEBUG
            PracticeView(session:previewSession())
            #else
            PracticeView()
            #endif
        }
        #endif
    }

    #if targetEnvironment(simulator) && DEBUG
    // Isolate screenshot runs from the user's progress and hardware input.
    @MainActor private func previewSession() -> Session? {
        guard let id = ProcessInfo.processInfo.environment["KEYLINE_PREVIEW"] else { return nil }
        let session = Session(demo:true)
        session.shelf = .foundations
        if let lesson = Lesson.studies.first(where:{ $0.id == id }) { session.explain(lesson) }
        return session
    }
    #endif
}
