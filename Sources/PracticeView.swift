import SwiftUI
import UniformTypeIdentifiers

struct PracticeView: View {
    @StateObject private var session: Session
    @Environment(\.scenePhase) private var phase
    @State private var importing = false
    @State private var deleting: Lesson?
    @State private var search = ""
    @State private var options = false
    @State private var tempo = false

    @MainActor init(session: Session? = nil) {
        _session = StateObject(wrappedValue:session ?? Session())
    }

    var body: some View {
        ZStack {
            LinearGradient(colors:[Color(hex:0xfffaf0),.paper,Color(hex:0xf6eedb)],startPoint:.top,endPoint:.bottom).ignoresSafeArea()
            if session.screen == .practice { player }
            else {
                GeometryReader { geo in
                    let wide = geo.size.width>600
                    VStack(spacing:0) {
                        masthead
                        doubleRule
                        ScrollView {
                            VStack(alignment:.leading,spacing:18) {
                                switch session.screen {
                                case .library: library
                                case .setup: setup
                                case .foundation:
                                    if let topic = session.topic {
                                        FoundationView(topic:topic,lesson:session.exampleLesson,session:session)
                                    }
                                case .history: progress
                                case .results: results
                                default: EmptyView()
                                }
                            }
                            .frame(maxWidth:.infinity,alignment:.leading)
                            .padding(.vertical,wide ? 14 : 22)
                        }.id(session.screen).scrollIndicators(.hidden)
                        if session.screen == .foundation {
                            primary(explanationAction,symbol:session.previousScreen == .practice ? "play.fill" : "arrow.right") {
                                if session.previousScreen == .library { session.choose(session.exampleLesson) }
                                else {
                                    session.closeExplanation()
                                    if session.screen == .practice { session.toggle() }
                                }
                            }.padding(.vertical,8)
                        } else if session.screen == .setup {
                            primary(session.mode == .listen ? "Listen" : "Begin practice",symbol:"play.fill") { session.begin() }
                                .padding(.vertical,8)
                        }
                    }.padding(.horizontal,wide ? 30 : 20).frame(maxWidth:820).frame(maxWidth:.infinity)
                }
            }
        }
        .buttonStyle(.plain).foregroundStyle(Color.ink).tint(.wine)
        .preferredColorScheme(.light)
        .onAppear { session.connect() }
        .onChange(of:phase) { _,new in
            if new != .active { session.pause() }
            idle()
        }
        .onChange(of:session.screen) { _,_ in idle() }
        .onChange(of:session.round.phase) { _,_ in idle() }
        .fileImporter(isPresented:$importing,allowedContentTypes:[.data],allowsMultipleSelection:true) { result in
            switch result {
            case .success(let files): search = ""; session.add(files)
            case .failure(let error): session.issue = error.localizedDescription
            }
        }
        .alert("Keyline",isPresented:Binding(get:{ session.issue != nil },set:{ if !$0 { session.issue = nil } })) {
            Button("OK") { session.issue = nil }
        } message:{ Text(session.issue ?? "") }
        .confirmationDialog("Remove this score and its best scores from Keyline?",isPresented:Binding(
            get:{ deleting != nil },set:{ if !$0 { deleting = nil } }),titleVisibility:.visible,presenting:deleting) { item in
                Button("Remove \(item.title)",role:.destructive) { session.delete(item) }
            } message:{ _ in Text("Your original file stays in Files.") }
        #if os(iOS)
        .statusBarHidden(session.screen == .practice)
        .persistentSystemOverlays(session.screen == .practice ? .hidden : .automatic)
        #endif
    }

    private var explanationAction: String {
        switch session.previousScreen {
        case .practice: return "Resume practice"
        case .results: return "Back to results"
        case .setup: return "Back to lesson"
        default: return "Practice · "+session.exampleLesson.title
        }
    }

    private func idle() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = phase == .active && session.screen == .practice && session.round.phase == .active
        #endif
    }
    private var doubleRule: some View {
        VStack(spacing:2) {
            Rectangle().fill(Color.ink.opacity(0.78)).frame(height:1.2)
            Rectangle().fill(Color.brass.opacity(0.85)).frame(height:0.7)
        }
    }
    private func icon(_ symbol: String,_ label: String,_ action: @escaping ()->Void) -> some View {
        Button(action:action) {
            Image(systemName:symbol).font(.system(size:18,weight:.medium)).foregroundStyle(Color.wine)
                .frame(width:42,height:44).contentShape(Rectangle())
        }.accessibilityLabel(label)
    }
    private var masthead: some View {
        HStack(spacing:0) {
            if session.screen == .library {
                Text("Keyline").font(.book(29,bold:true)).tracking(-1)
                Spacer()
                icon("chart.bar","Practice history") { session.screen = .history }
                icon("plus.circle","Import music") { importing = true }.disabled(session.busy)
            } else {
                Button {
                    if session.screen == .foundation { session.closeExplanation() }
                    else { session.screen = .library }
                } label:{
                    Label(session.screen == .foundation ? "Back" : "Library",systemImage:"chevron.left").font(.system(size:15,weight:.medium))
                        .foregroundStyle(Color.wine).frame(height:44).contentShape(Rectangle())
                }
                Spacer()
                Text(session.screen == .foundation ? "Foundations" : session.screen == .history ? "Practice journal" : session.subtitle)
                    .font(.script(18)).foregroundStyle(Color.wine)
            }
        }.frame(height:53)
    }
    private func primary(_ title: String,symbol: String,_ action: @escaping ()->Void) -> some View {
        Button(action:action) {
            Label(title,systemImage:symbol).font(.system(size:16,weight:.semibold))
                .foregroundStyle(Color.paper).frame(maxWidth:.infinity,minHeight:48)
                .background(Color.wine,in:RoundedRectangle(cornerRadius:11)).contentShape(Rectangle())
        }
    }
    private func small(_ title: String) -> some View {
        Text(title.uppercased()).font(.system(size:11,weight:.bold)).tracking(1.65).foregroundStyle(Color.sepia)
    }
    private func choices<T: RawRepresentable & Hashable>(_ items: [T],_ value: Binding<T>) -> some View where T.RawValue == String {
        HStack(spacing:3) {
            ForEach(items,id:\.self) { item in
                Button { value.wrappedValue = item } label:{
                    Text(item.rawValue).font(.system(size:14,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        .foregroundStyle(value.wrappedValue==item ? Color.paper : .sepia)
                        .frame(maxWidth:.infinity,minHeight:38)
                        .background(value.wrappedValue==item ? Color.wine : Color.clear,in:RoundedRectangle(cornerRadius:8))
                        .contentShape(Rectangle())
                }.accessibilityAddTraits(value.wrappedValue==item ? .isSelected : [])
            }
        }.padding(3).background(Color.rule.opacity(0.24),in:RoundedRectangle(cornerRadius:11))
    }
    private var library: some View {
        Group {
            if session.shelf != .foundations {
                let next = session.resume ?? Lesson.studies[0]
                Button { session.choose(next) } label:{
                    VStack(alignment:.leading,spacing:7) {
                        HStack {
                            small(session.resume==nil ? "Start here" : "Continue practicing")
                            Spacer()
                            Image(systemName:"arrow.up.right").foregroundStyle(Color.wine)
                        }
                        Text(next.title).font(.book(28,bold:true)).lineLimit(1).minimumScaleFactor(0.72)
                        Text("\(next.bars) bars  ·  \(next.hands.rawValue) hand\(next.hands == .both ? "s" : "")  ·  ♩ = \(next.bpm)").font(.script(16)).foregroundStyle(Color.sepia)
                        ScoreView(round:Round(lesson:next),fingers:false,only:false,hands:next.hands)
                            .frame(height:next.hands == .both ? 122 : 75)
                    }.padding(.horizontal,17).padding(.top,15).padding(.bottom,7)
                        .background(Color(hex:0xf5e9cf),in:RoundedRectangle(cornerRadius:13))
                        .overlay(RoundedRectangle(cornerRadius:13).stroke(Color.rule.opacity(0.8))).contentShape(Rectangle())
                }
                HStack(spacing:7) {
                    Image(systemName:session.source == nil ? "pianokeys" : "cable.connector")
                    Text(session.source ?? "Touch keyboard  ·  Connect USB MIDI to play").lineLimit(2)
                }.font(.system(size:13,weight:.medium)).foregroundStyle(Color.sepia)
            }
            choices(Shelf.allCases,$session.shelf)
            if session.shelf == .studies {
                HStack {
                    small("The études")
                    Spacer()
                    Text("\(Lesson.studies.filter { session.journal.records[$0.id] != nil }.count) of \(Lesson.studies.count) complete").font(.script(14)).foregroundStyle(Color.sepia)
                }
                LazyVStack(spacing:0) {
                    ForEach(FoundationLesson.chapters) { chapter in
                        section(chapter.id+"   ·   "+chapter.name)
                        ForEach(chapter.topics) { topic in
                            if let i = Lesson.studies.firstIndex(where:{ $0.id == topic.id }) {
                                row(Lesson.studies[i],number:String(format:"%02d",i+1))
                            }
                        }
                    }
                    Button { session.choose(.reading()) } label:{
                        Label("Generate a sight-reading drill",systemImage:"shuffle").font(.book(17,bold:true))
                            .frame(maxWidth:.infinity,minHeight:55).foregroundStyle(Color.wine)
                    }
                }
            } else if session.shelf == .foundations {
                Text("Piano foundations").font(.book(29,bold:true))
                Text("Start with middle C or look up a skill. Each topic includes an example you can hear and play.").font(.book(17)).lineSpacing(4)
                ForEach(FoundationLesson.chapters) { chapter in
                    VStack(alignment:.leading,spacing:5) {
                        section(chapter.id+"   ·   "+chapter.name)
                        Text(chapter.purpose).font(.book(16)).foregroundStyle(Color.sepia).lineSpacing(3)
                            .fixedSize(horizontal:false,vertical:true).padding(.bottom,6)
                        ForEach(chapter.topics) { topic in
                            if let item = Lesson.studies.first(where:{ $0.id == topic.id }) {
                                topicLink(item,topic:topic)
                            }
                        }
                    }
                }
                Button { session.explain(.reading()) } label:{
                    Label("Sight-reading a new pattern",systemImage:"shuffle").font(.book(17,bold:true))
                        .foregroundStyle(Color.wine).frame(minHeight:44)
                }
            } else {
                if session.busy { ProgressView("Opening music…") }
                else if session.songs.isEmpty {
                    Text("Bring your own music").font(.book(23,bold:true))
                    Text("Choose one or more MIDI, MusicXML or MXL files. Keyline keeps a local copy for offline practice.").font(.book(17)).lineSpacing(4)
                } else {
                    TextField("Find a piece",text:$search).textFieldStyle(.plain).padding(10)
                        .background(Color.rule.opacity(0.2),in:RoundedRectangle(cornerRadius:9))
                    LazyVStack(spacing:0) {
                        ForEach(session.songs.filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) }) { song in
                            row(song,number:"♪")
                        }
                    }
                }
                primary("Import from Files",symbol:"square.and.arrow.down") { importing = true }.disabled(session.busy)
            }
        }
    }
    private func topicLink(_ item: Lesson,topic: FoundationLesson) -> some View {
        Button { session.explain(item) } label:{
            HStack(spacing:12) {
                Image(systemName:"book").foregroundStyle(Color.wine)
                Text(topic.title).font(.book(17,bold:true)).multilineTextAlignment(.leading)
                Spacer()
                Image(systemName:"chevron.right").font(.caption).foregroundStyle(Color.sepia)
            }.frame(minHeight:44).contentShape(Rectangle())
        }.overlay(alignment:.bottom) { Divider() }
    }

    @ViewBuilder private var topicIntro: some View {
        let item = session.selected
        if let topic = FoundationLesson.topic(for:item.id) {
            VStack(alignment:.leading,spacing:9) {
                small("What you’ll learn")
                Text(topic.goal).font(.book(18)).lineSpacing(4).fixedSize(horizontal:false,vertical:true)
                topicLink(item,topic:topic)
            }.padding(14).background(Color.rule.opacity(0.21),in:RoundedRectangle(cornerRadius:12))
        }
    }
    private func section(_ text: String) -> some View {
        Text(text).font(.script(17)).foregroundStyle(Color.wine).frame(maxWidth:.infinity,alignment:.leading)
            .padding(.vertical,9).overlay(alignment:.bottom) { Divider() }
    }
    private func row(_ item: Lesson,number: String) -> some View {
        HStack(spacing:3) {
            Button { session.choose(item) } label:{
                HStack(spacing:12) {
                    Text(number).font(.script(18)).foregroundStyle(Color.wine).frame(width:27)
                    VStack(alignment:.leading,spacing:5) {
                        Text(item.title).font(.book(18,bold:true)).lineLimit(2)
                        Text("\(item.bars) bars  ·  \(item.hands.rawValue)  ·  \(item.level)").font(.system(size:12)).foregroundStyle(Color.sepia)
                    }
                    Spacer()
                    if let record = session.journal.records[item.id] {
                        Text("\(record.bestPlay ?? record.bestLearn ?? 0)%").font(.book(16,bold:true)).foregroundStyle(Color.wine)
                    }
                    if !item.imported { Image(systemName:"chevron.right").font(.caption).foregroundStyle(Color.sepia) }
                }.padding(.vertical,13).contentShape(Rectangle())
            }
            if item.imported { icon("trash","Remove "+item.title) { deleting = item } }
        }.overlay(alignment:.bottom) { Divider() }
    }
    private var setup: some View {
        Group {
            let item = session.selected
            Text(item.title).font(.book(33,bold:true)).fixedSize(horizontal:false,vertical:true)
            topicIntro
            Text(item.tip).font(.book(17)).lineSpacing(4).fixedSize(horizontal:false,vertical:true)
            if !item.fitsCasio {
                Label("Some notes fall outside the CT-S300’s standard C2–C7 range. Use the screen keys for those notes.",systemImage:"exclamationmark.triangle")
                    .font(.callout).foregroundStyle(Color.wine)
            }
            choices(Mode.allCases,$session.mode)
            Text(modeDescription).font(.script(16)).foregroundStyle(Color.sepia).fixedSize(horizontal:false,vertical:true)
            if let parts = item.parts, parts.count>1 {
                Picker("Part",selection:$session.part) {
                    Text("All parts").tag(nil as Int?)
                    ForEach(parts.keys.sorted(),id:\.self) { id in
                        Text(parts[id] ?? "Part \(id)").tag(id as Int?)
                    }
                }.pickerStyle(.menu)
            }
            if session.mode != .learn { Toggle("Metronome",isOn:$session.metronome).toggleStyle(.switch) }
            if item.hands == .both { small("Hands"); choices(Hand.allCases,$session.hand) }
            tempoControl
            VStack(spacing:10) {
                HStack {
                    small("Measures")
                    Spacer()
                    Button("All \(item.bars)") { session.first = 1; session.last = item.bars }.foregroundStyle(Color.wine)
                }
                Stepper("From bar \(session.first)",value:$session.first,in:1...session.last)
                Stepper("Through bar \(session.last)",value:$session.last,in:session.first...item.bars)
            }
            guideControls
            Text("Turn your phone sideways for a wider score.").font(.script(15)).foregroundStyle(Color.sepia)
        }
    }
    private var modeDescription: String {
        switch session.mode {
        case .learn: return "Take your time. The music waits for every correct key, including each note of a chord."
        case .timed: return "Follow the count-in. Aim for the red keys as the notes reach the keyboard."
        case .listen: return "Hear the notes and follow the staff. Listening doesn’t affect your scores."
        }
    }
    private var tempoControl: some View {
        VStack(spacing:3) {
            HStack {
                small("Tempo")
                Spacer()
                Text("♩ = \(session.bpm)").font(.book(21,bold:true))
                Spacer()
                Button("Reset") { session.speed(session.selected.bpm) }.foregroundStyle(Color.wine)
            }
            HStack {
                icon("minus","Slower") { session.speed(session.bpm-2) }
                Slider(value:Binding(get:{ Double(session.bpm) },set:{ session.speed(Int($0)) }),in:30...200,step:1)
                icon("plus","Faster") { session.speed(session.bpm+2) }
            }
        }
    }
    @ViewBuilder private var guideControls: some View {
        small("Note track")
        choices(Guide.allCases,$session.guide)
        if session.guide != .staff { choices(Finish.allCases,$session.finish) }
        Toggle("Show finger numbers",isOn:$session.fingers).toggleStyle(.switch)
    }
    private var progress: some View {
        Group {
            Text("Your practice").font(.book(32,bold:true))
            HStack {
                metric(session.journal.days.count,"Days")
                metric(session.journal.runs,"Rounds")
                metric(session.journal.total,"Hits")
            }.padding(.vertical,15).background(Color.rule.opacity(0.2),in:RoundedRectangle(cornerRadius:12))
            small("Best full runs")
            let list = (Lesson.studies+session.songs).filter { session.journal.records[$0.id] != nil }
            if list.isEmpty {
                Text("Complete a full piece to see your best Learn and Play scores here.").font(.script(17)).foregroundStyle(Color.sepia)
            }
            ForEach(list) { item in
                if let r = session.journal.records[item.id] {
                    Button { session.choose(item) } label:{
                        VStack(alignment:.leading,spacing:6) {
                            Text(item.title).font(.book(19,bold:true))
                            Text("Learn \(percent(r.bestLearn))    Play \(percent(r.bestPlay))    Streak \(r.bestStreak)").foregroundStyle(Color.sepia)
                            Divider()
                        }.frame(maxWidth:.infinity,alignment:.leading).contentShape(Rectangle())
                    }
                }
            }
        }
    }
    private func percent(_ n: Int?) -> String { n.map { "\($0)%" } ?? "—" }
    private func metric(_ n: Int,_ title: String) -> some View {
        VStack(spacing:5) {
            Text(String(n)).font(.book(25,bold:true)).foregroundStyle(Color.wine)
            small(title)
        }.frame(maxWidth:.infinity)
    }
    private var results: some View {
        Group {
            let round = session.round
            let listening = session.mode == .listen
            Text(session.selected.title).font(.book(26,bold:true))
            if !listening {
                Text("\(round.score)%").font(.book(43,bold:true)).foregroundStyle(Color.wine).lineLimit(1)
                HStack {
                    metric(round.longest,"Streak")
                    metric(round.results.filter { $0 == .missed }.count,"Missed")
                    metric(round.errors,"Errors")
                }
                Text(round.score==100 ? "A clean run. Try it with fewer guides." : "Work on bar \(session.first+(round.weakestBar ?? 0)) at your own pace.").font(.script(17))
            } else { Text("Ready to play along?").font(.script(20)) }
            primary(listening ? "Learn this piece" : "Play again",symbol:listening ? "play.fill" : "arrow.counterclockwise") {
                if listening { session.mode = .learn; session.begin() } else { session.restart() }
            }
            if !listening && round.score<100 {
                secondary("Practice bar \(session.first+(round.weakestBar ?? 0))") { session.retryBar() }
            }
            if session.first != 1 || session.last != session.selected.bars {
                secondary("Play all measures") { session.first = 1; session.last = session.selected.bars; session.begin() }
            }
            if let number = session.number,number<Lesson.studies.count {
                secondary("Next · "+Lesson.studies[number].title) { session.choose(Lesson.studies[number]) }
            } else if session.selected.id=="reading" {
                secondary("New pattern") { session.choose(.reading()) }
            }
            if let topic = FoundationLesson.topic(for:session.selected.id) {
                topicLink(session.selected,topic:topic)
            }
            secondary("Change practice settings") { session.screen = .setup }
        }
    }
    private func secondary(_ title: String,_ action: @escaping ()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.book(17,bold:true)).foregroundStyle(Color.wine).frame(maxWidth:.infinity,minHeight:40)
                .contentShape(Rectangle())
        }
    }

    private var player: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height, compact = w<560
            let pad = min(20,w*0.025)
            VStack(spacing:0) {
                playerHeader(w:w)
                doubleRule
                GeometryReader { box in
                    let height = box.size.height
                    let keyH = min(110,max(48,height*0.2))
                    let staffOnly = session.guide == .staff
                    let twoHands = session.activeHands == .both
                    let scoreH = staffOnly ? height-keyH-26 : (height-keyH)*(twoHands ? 0.57 : 0.455)
                    let reduced = compact || session.keys.count>11
                    let margin = reduced ? 0 : min(w*0.12,130)
                    let trackW = box.size.width-2*margin
                    TimelineView(.animation(minimumInterval:1/60,paused:session.round.phase != .active)) { time in
                        let beat = session.round.beat(session.now)
                        VStack(spacing:0) {
                            ScoreView(round:session.round,fingers:session.fingers && session.guide != .staff,
                                      only:staffOnly,hands:session.activeHands)
                                .frame(height:scoreH)
                            if staffOnly || reduced {
                                HStack {
                                    Text("Bar \(session.first+session.round.currentBar) / \(session.last)")
                                    Spacer()
                                    Text(feedback(beat)).foregroundStyle(Color.wine)
                                    Spacer()
                                    Text("\(session.round.streak) in a row")
                                }.font(.script(14)).frame(height:26)
                            }
                            if !staffOnly {
                                ZStack {
                                    Runway(round:session.round,keys:session.keys,finish:session.finish,beat:beat,faded:session.guide == .faded)
                                        .frame(width:trackW)
                                    if !reduced { sideNotes(beat,margin:margin) }
                                }.overlay(alignment:.top) { Divider() }
                            }
                            PianoView(keys:session.keys,targets:session.round.remaining,flash:session.flash,guided:session.guide == .both) { session.press($0) }
                                .frame(width:trackW-12,height:keyH)
                        }.frame(width:box.size.width,height:height)
                        .onChange(of:time.date) { _,_ in session.update() }
                    }
                }
                if compact && h>460 {
                    HStack {
                        Text(session.subtitle).font(.script(17)).foregroundStyle(Color.wine)
                        Spacer()
                        Text(session.mode.rawValue).font(.book(15,bold:true))
                    }.padding(.vertical,16)
                }
            }.padding(.horizontal,pad).padding(.bottom,7)
        }
    }
    private func playerHeader(w: Double) -> some View {
        ZStack {
            HStack(spacing:0) {
                icon("chevron.left","Back to settings") { session.pause(); session.screen = .setup }
                Button { session.toggle() } label:{
                    Image(systemName:session.round.phase == .active ? "pause.fill" : "play.fill")
                        .font(.system(size:15,weight:.semibold)).foregroundStyle(Color.wine).frame(width:33,height:33)
                        .overlay(Circle().stroke(Color.wine,lineWidth:1.4)).frame(width:44,height:44).contentShape(Rectangle())
                }.accessibilityLabel(session.round.phase == .active ? "Pause" : "Resume")
                Text(session.selected.title).font(.book(w<560 ? 18 : 25,bold:true)).tracking(-0.65)
                    .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth:w>620 ? w*0.235 : .infinity,alignment:.leading)
                Spacer(minLength:2)
                Button { tempo = true } label:{
                    HStack(spacing:4) {
                        Text("♩ = \(session.bpm)").font(.book(w<560 ? 15 : 19,bold:true))
                        Image(systemName:"chevron.down").font(.caption2)
                    }.frame(height:44).contentShape(Rectangle())
                }.popover(isPresented:$tempo) {
                    tempoControl.padding().frame(width:275).presentationCompactAdaptation(.popover)
                }
                if w>570 {
                    Divider().frame(height:19).padding(.horizontal,13)
                    Text(session.activeHands == .both ? "L + R" : session.activeHands == .left ? "LH" : "RH").font(.system(size:14,weight:.bold)).tracking(1)
                }
                if !session.selected.imported {
                    icon("book","Review lesson") { session.explain(session.selected) }
                }
                icon("slider.horizontal.3","Practice controls") { session.pause(); options = true }
                    .popover(isPresented:$options) {
                        ScrollView {
                            VStack(alignment:.leading,spacing:12) {
                                if session.mode != .learn { Toggle("Metronome",isOn:$session.metronome).toggleStyle(.switch) }
                                guideControls
                                Button("Restart") { options = false; session.restart() }
                                Button("Change lesson settings") { options = false; session.screen = .setup }
                                primary("Resume",symbol:"play.fill") { options = false; session.round.start(session.now) }
                            }.padding()
                        }.frame(width:285,height:268).presentationCompactAdaptation(.popover)
                    }
            }
            if w>735 { Text(session.subtitle).font(.script(20)).foregroundStyle(Color.wine).allowsHitTesting(false) }
        }.frame(height:w>560 ? 51 : 48)
    }
    private func feedback(_ beat: Double) -> String {
        if session.round.phase == .paused { return "Paused" }
        if beat<0 { return String(Int(ceil(-beat))) }
        if session.mode == .listen { return "Listen" }
        return session.round.feedback.isEmpty ? (session.mode == .learn ? "Gently" : "In time") : session.round.feedback
    }
    private func sideNotes(_ beat: Double,margin: Double) -> some View {
        HStack {
            VStack(spacing:5) {
                small("Bar")
                Text(String(format:"%02d",session.first+session.round.currentBar)).font(.book(28,bold:true))
                Text("of \(session.last)").font(.script(14)).foregroundStyle(Color.sepia)
            }.frame(width:margin+10)
            Spacer()
            VStack(spacing:5) {
                Text(feedback(beat)).font(.script(beat<0 ? 29 : 18)).foregroundStyle(Color.wine).lineLimit(1).minimumScaleFactor(0.7)
                Text("✦").font(.system(size:12)).foregroundStyle(Color.brass)
                Text("\(session.round.streak) in a row").font(.book(13))
            }.frame(width:margin+10)
        }
    }
}
