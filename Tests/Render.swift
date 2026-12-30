import SwiftUI
import AppKit

@main
struct Render {
    @MainActor static func main() throws {
        let _ = NSApplication.shared
        for (w,h,screen,study) in [(390,754,Screen.library,0),(375,755,.library,1),(390,754,.foundation,0),(393,1480,.foundation,3),(320,600,.foundation,3),(375,720,.foundation,10),(390,754,.setup,1),(740,367,.practice,1),(696,346,.practice,11),(390,754,.practice,1),(720,335,.practice,4),(320,520,.results,0),(844,390,.practice,2),(655,320,.practice,8)] {
            let s = Session(demo:true)
            s.guide = .both
            s.finish = .ivory
            s.fingers = true
            s.choose(Lesson.studies[study])
            s.begin()
            if screen == .foundation { s.screen = .library; s.explain(s.selected) }
            s.screen = screen
            if screen == .library && study == 1 { s.shelf = .foundations }
            if screen == .library { s.journal = Journal() }
            if w == 740 {
                for n in [60,62,64,65] { s.press(n,local:false) }
                s.round.pause(s.now+1)
                s.round.start(s.now)
                s.flash = nil
            }
            if w == 320 { for note in s.selected.pitches { s.round.press(note,at:s.now) } }
            if w == 844 { s.guide = .staff }
            if w == 720 { s.finish = .walnut }
            let view = PracticeView(session:s).frame(width: CGFloat(w), height: CGFloat(h))
                .environment(\.colorScheme, .light)
            let hosting = NSHostingView(rootView: view)
            let rect = NSRect(x: 0, y: 0, width: w, height: h)
            let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: .aqua)
            window.contentView = hosting
            hosting.frame = rect
            hosting.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.12))
            guard let bitmap = hosting.bitmapImageRepForCachingDisplay(in: rect) else { fatalError("No image") }
            hosting.cacheDisplay(in: rect, to: bitmap)
            try bitmap.representation(using: .png, properties: [:])!.write(to:
                URL(fileURLWithPath: ".build/layout-\(w)-\(screen).png"))
        }
    }
}
