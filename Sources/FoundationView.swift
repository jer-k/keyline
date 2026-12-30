import SwiftUI

struct FoundationView: View {
    let topic: FoundationLesson
    let lesson: Lesson
    let session: Session
    @State private var choice: Int?

    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            Text(topic.title).font(.book(32,bold:true)).accessibilityAddTraits(.isHeader)
            Text(topic.goal).font(.script(19)).foregroundStyle(Color.wine)
            paragraph(topic.idea)
            ExamplePlayer(sample:topic.excerpt(from:lesson), session:session)
            paragraph(topic.example)
            heading("Try it at the piano")
            paragraph(topic.experiment)
            Divider()
            heading("Check your understanding")
            Text(topic.question).font(.book(19,bold:true))
            VStack(alignment:.leading,spacing:8) {
                ForEach(topic.choices.indices,id:\.self) { i in
                    Button { choice = i } label:{
                        HStack {
                            Text(topic.choices[i]).font(.book(17)).multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName:choice != i ? "circle" : i==topic.answer ? "checkmark.circle.fill" : "arrow.counterclockwise.circle")
                                .foregroundStyle(Color.wine)
                        }.padding(.horizontal,14).frame(minHeight:45)
                            .background(Color.rule.opacity(choice==i ? 0.36 : 0.12),in:RoundedRectangle(cornerRadius:9))
                            .contentShape(Rectangle())
                    }.accessibilityAddTraits(choice==i ? .isSelected : [])
                }
                if let choice {
                    Text(choice==topic.answer ? "That’s right." : "Take another look.")
                        .font(.book(18,bold:true)).foregroundStyle(Color.wine).padding(.top,6)
                    paragraph(topic.reasoning)
                }
            }
        }.fixedSize(horizontal:false,vertical:true)
    }
    private func paragraph(_ text: String) -> some View {
        Text(text).font(.book(17)).lineSpacing(5).fixedSize(horizontal:false,vertical:true)
    }
    private func heading(_ text: String) -> some View {
        Text(text.uppercased()).font(.system(size:12,weight:.bold)).tracking(1.25)
            .foregroundStyle(Color.sepia).accessibilityAddTraits(.isHeader)
    }
}

private struct ExamplePlayer: View {
    let sample: Lesson
    let session: Session
    @State private var step = 0
    @State private var playing = false
    @Environment(\.scenePhase) private var phase
    private var event: Strike { sample.strikes[step] }
    private var label: String {
        let count = Int(event.beat)%sample.meter+1
        let subdivision = event.beat.rounded(.down) == event.beat ? "" : " &"
        return "Bar \(Int(event.beat)/sample.meter+1)   ·   Beat \(count)\(subdivision)"
    }
    private var pitchLabel: String {
        event.keys.sorted().map(Note.name).joined(separator:" + ")
    }
    private var highlighted: Set<Int> {
        var keys = event.keys
        for earlier in sample.strikes.prefix(step) {
            for n in earlier.notes where earlier.beat+n.length > event.beat { keys.insert(n.pitch) }
        }
        return keys
    }
    var body: some View {
        VStack(spacing:9) {
            HStack {
                Text(label).font(.script(16)).foregroundStyle(Color.sepia)
                Spacer()
                Text(pitchLabel).font(.book(17,bold:true)).foregroundStyle(Color.wine)
            }
            ScoreView(round:Round(example:sample,step:step),fingers:true,only:false,hands:sample.hands)
                .frame(height:sample.hands == .both ? 161 : 100)
            PianoView(keys:Keyboard(sample),targets:highlighted,flash:nil,guided:true,press:session.previewKey)
                .frame(height:67)
            HStack(spacing:6) {
                Button { session.stopPreview(); playing.toggle() } label:{
                    Label(playing ? "Stop" : "Hear it",systemImage:playing ? "stop.fill" : "play.fill")
                        .font(.system(size:15,weight:.semibold)).frame(minWidth:83,minHeight:44)
                        .contentShape(Rectangle())
                }
                Spacer()
                move(-1)
                Text("\(step+1) / \(sample.strikes.count)").font(.system(size:14).monospacedDigit()).foregroundStyle(Color.ink)
                move(1)
            }.foregroundStyle(Color.wine)
        }.padding(.horizontal,14).padding(.top,15).padding(.bottom,4)
            .background(Color(hex:0xf6ead2),in:RoundedRectangle(cornerRadius:13))
            .overlay(RoundedRectangle(cornerRadius:13).stroke(Color.rule.opacity(0.7)))
            .task(id:playing) {
                guard playing else { return }
                for i in sample.strikes.indices {
                    guard !Task.isCancelled else { return }
                    show(i)
                    let beat = sample.strikes[i].beat
                    let end = i+1<sample.strikes.count ? sample.strikes[i+1].beat : Double(sample.bars*sample.meter)
                    do { try await Task.sleep(for:.seconds((end-beat)*60/Double(sample.bpm))) }
                    catch { return }
                }
                playing = false
            }
            .onChange(of:phase) { _,value in if value != .active { playing = false; session.stopPreview() } }
            .onDisappear { session.stopPreview() }
    }
    private func show(_ position: Int) {
        step = position
        session.previewEvent(sample.strikes[position],bpm:sample.bpm)
    }
    private func move(_ delta: Int) -> some View {
        Button {
            playing = false
            session.stopPreview()
            let count = sample.strikes.count
            show((step+delta+count)%count)
        } label:{
            Image(systemName:delta<0 ? "chevron.left" : "chevron.right")
                .font(.system(size:15,weight:.bold)).frame(width:44,height:44).contentShape(Rectangle())
        }.accessibilityLabel(delta<0 ? "Previous note" : "Next note")
    }
}
