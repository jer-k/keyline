import SwiftUI

extension Color {
    init(hex n: Int) {
        self.init(red: Double((n >> 16)&255)/255,green: Double((n >> 8)&255)/255,blue: Double(n&255)/255)
    }
    static let paper = Color(hex:0xfbf6eb), ink = Color(hex:0x2d251f), wine = Color(hex:0x9d3929)
    static let sepia = Color(hex:0x796049), brass = Color(hex:0xb98c51), rule = Color(hex:0xcab898)
}
extension Font {
    static func book(_ size: Double, bold: Bool = false) -> Font { .custom(bold ? "Georgia-Bold" : "Georgia",size:size) }
    static func script(_ size: Double) -> Font { .custom("Georgia-Italic",size:size) }
}
extension GraphicsContext {
    func line(_ a: CGPoint, _ b: CGPoint, _ color: Color, _ width: Double = 1) {
        var p = Path(); p.move(to:a); p.addLine(to:b); stroke(p,with:.color(color),lineWidth:width)
    }
    func label(_ value: String, _ x: Double,_ y: Double,_ size: Double,_ color: Color, bold: Bool = false) {
        draw(Text(value).font(.book(size,bold:bold)).foregroundColor(color),at:CGPoint(x:x,y:y))
    }
    func dot(_ x: Double,_ y: Double,_ r: Double,_ color: Color) {
        fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),with:.color(color))
    }
    func wash(_ path: Path, _ palette: [Int]) {
        let box = path.boundingRect
        fill(path,with:.linearGradient(Gradient(colors:palette.map { Color(hex:$0) }),
            startPoint:CGPoint(x:box.midX,y:box.minY),endPoint:CGPoint(x:box.midX,y:box.maxY)))
    }
    func clef(x: Double, y: Double, gap: Double, bass: Bool) {
        var pen = self
        pen.translateBy(x:x,y:y)
        pen.scaleBy(x:gap/10,y:gap/10)
        var p = Path()
        func curve(_ a: Double,_ b: Double,_ c: Double,_ d: Double,_ e: Double,_ f: Double) {
            p.addCurve(to:.init(x:e,y:f),control1:.init(x:a,y:b),control2:.init(x:c,y:d))
        }
        if bass {
            p.move(to:.init(x:3,y:10))
            curve(4,-5,25,-2,23,14); curve(22,26,12,32,0,37)
            curve(21,25,22,0,11,2); curve(7,2,5,6,5,10)
            pen.fill(p,with:.color(.ink))
            pen.dot(6,11,4,.ink); pen.dot(29,5,1.9,.ink); pen.dot(29,15,1.9,.ink)
        } else {
            p.move(to:.init(x:16,y:31))
            curve(6,25,16,11,26,19); curve(37,30,18,46,6,34); curve(-4,24,6,14,17,4)
            curve(27,-5,26,-14,22,-18); curve(16,-13,14,-5,16,7)
            p.addLine(to:.init(x:23,y:47)); curve(25,60,7,62,9,51)
            pen.stroke(p,with:.color(.ink),lineWidth:2.3)
            pen.dot(11,51,3.8,.ink)
            p = Path(); p.move(to:.init(x:17,y:4)); curve(29,-7,23,-13,22,-18)
            curve(29,-11,30,-2,20,7); p.addLine(to:.init(x:10,y:17))
            curve(-3,29,10,36,12,37); curve(-5,30,0,21,9,12); p.closeSubpath()
            pen.fill(p,with:.color(.ink))
        }
    }
}

struct ScoreView: View {
    let round: Round
    let fingers: Bool
    let only: Bool
    let hands: Hand
    var body: some View {
        Canvas { pen, size in
            let count = round.lesson.strikes.count
            let capacity = max(4,min(10,Int(size.width/56)))
            let index = min(count-1,round.index)
            let meter = round.lesson.meter
            let pageBars = size.width > 500 && meter <= 4 ? 2 : 1
            let page = Int(round.lesson.strikes[index].beat)/meter/pageBars
            var first = index
            while first>0 && Int(round.lesson.strikes[first-1].beat)/meter/pageBars == page { first -= 1 }
            first += (index-first)/capacity*capacity
            let rows = only && hands != .both && size.height>195 ? 2 : 1
            if rows==2 && first>0 && count-first<=capacity {
                // Keep the final line in context when there is room for the previous line.
                var prior = first-1
                let group = Int(round.lesson.strikes[prior].beat)/meter/pageBars
                while prior>0 && first-prior<capacity && Int(round.lesson.strikes[prior-1].beat)/meter/pageBars==group { prior -= 1 }
                first = prior
            }
            for row in 0..<rows where first<count {
                var end = first+1
                let group = Int(round.lesson.strikes[first].beat)/meter/pageBars
                while end<count && end-first<capacity && Int(round.lesson.strikes[end].beat)/meter/pageBars==group { end += 1 }
                let staves = hands == .both ? 2 : 1
                let h = size.height/Double(rows*staves)
                for staff in 0..<staves {
                    var copy = pen
                    copy.translateBy(x:0,y:Double(row*staves+staff)*h)
                    stave(copy, size.width,h, first..<end, bass:hands == .left || staff==1)
                }
                first = end
            }
        }
        .accessibilityLabel("Sheet music. Measure \(round.currentBar+1). \(round.remaining.sorted().map(Note.name).joined(separator:", "))")
    }
    private func stave(_ pen: GraphicsContext,_ w: Double,_ h: Double,_ indices: Range<Int>,bass: Bool) {
        let events = round.lesson.strikes
        let positions = indices.flatMap { events[$0].notes.filter { $0.left==bass }.map { $0.position + (bass ? 12 : 0) } }
        let gap = min(21, w/29, h/(8.3+Double(max(0,(positions.max() ?? 0)-9)+max(0,-(positions.min() ?? 0)))*0.5))
        let top = (h-gap*4)*0.5 + Double(max(0,(positions.max() ?? 0)-9)-max(0,-(positions.min() ?? 0)))*gap*0.25
        let start = gap*5.8, end = w-6, meter = round.lesson.meter
        let dx = (end-start)/Double(indices.count)
        for line in 0..<5 {
            let y = top+Double(line)*gap
            pen.line(.init(x:1,y:y),.init(x:end,y:y),.ink.opacity(0.72),max(0.75,gap*0.08))
        }
        pen.clef(x:2,y:top,gap:gap,bass:bass)
        for k in 0...1 {
            pen.label(String(k==0 ? round.lesson.signature.0 : round.lesson.signature.1),4.4*gap,top+Double(1+2*k)*gap,1.9*gap,.ink,bold:true)
        }
        func bar(_ x: Double, _ weight: Double = 1.3) {
            pen.line(.init(x:x,y:top),.init(x:x,y:top+gap*4),.ink,weight)
        }
        for i in indices {
            let event = events[i]
            let notes = event.notes.filter { $0.left==bass }.sorted { $0.pitch<$1.pitch }
            let current = i==round.index
            let x = start+(Double(i-indices.lowerBound)+0.5)*dx
            let color: Color = current ? .wine : i<round.index ? .sepia.opacity(0.72) : .ink
            if i==indices.lowerBound || Int(event.beat)/meter != Int(events[i-1].beat)/meter { bar(x-dx/2) }
            if current {
                let rect = CGRect(x:x-min(gap*1.35,dx*0.47),y:top-gap*0.3,width:min(gap*2.7,dx*0.94),height:gap*5.9)
                pen.fill(Path(roundedRect:rect,cornerRadius:gap*0.55),with:.color(Color.wine.opacity(0.085)))
                pen.line(.init(x:x,y:rect.minY),.init(x:x,y:rect.maxY),.wine.opacity(0.45),gap*0.17)
            }
            if fingers, let finger = notes.last?.finger, h>=74 {
                let y = top-gap*1.22
                if current { pen.dot(x,y,gap*0.76,.wine) }
                pen.label(String(finger),x,y,gap*1.15,current ? .paper : color,bold:true)
            }
            let down = (notes.first?.position ?? 0)+(bass ? 12 : 0) >= 6
            var lastPos = -100
            for note in notes {
                let pos = note.position+(bass ? 12 : 0)
                let py = top+gap*(5-Double(pos)/2)
                let px = pos-lastPos==1 ? x+gap : x
                lastPos = pos
                let col: Color = current && round.played.contains(note.pitch) ? .brass : color
                if pos<=0 || pos>=12 {
                    for n in stride(from:pos<=0 ? 0 : 12,through:pos,by:pos<=0 ? -2 : 2) {
                        let y = top+gap*(5-Double(n)/2)
                        pen.line(.init(x:px-gap,y:y),.init(x:px+gap,y:y),col,1.3)
                    }
                }
                if Note.black(note.pitch) { pen.label(note.flat ? "♭" : "♯",px-gap*1.25,py,1.65*gap,col) }
                let head = Path(ellipseIn:CGRect(x:-gap*0.68,y:-gap*0.45,width:1.36*gap,height:gap*0.9))
                var rotated = pen
                rotated.translateBy(x:px,y:py); rotated.rotate(by:.degrees(-20))
                rotated.fill(head,with:.color(col))
                if note.length>=1.8 {
                    rotated.fill(Path(ellipseIn:CGRect(x:-gap*0.38,y:-gap*0.24,width:gap*0.76,height:gap*0.48)),with:.color(.paper))
                }
                if note.length<3.8 {
                    let dir = down ? -1.0 : 1.0
                    let sx = px+dir*gap*0.57, sy = py-dir*gap*3.03
                    pen.line(.init(x:sx,y:py),.init(x:sx,y:sy),col,max(1.15,gap*0.14))
                    let flags = note.length<0.36 ? 2 : note.length<0.86 ? 1 : 0
                    for f in 0..<flags {
                        let y = sy+Double(f)*gap*dir*0.65
                        var flag = Path(); flag.move(to:.init(x:sx,y:y))
                        flag.addQuadCurve(to:.init(x:sx+gap*0.75,y:y+dir*gap*1.8),control:.init(x:sx+gap*1.15,y:y+dir*gap))
                        pen.stroke(flag,with:.color(col),lineWidth:gap*0.2)
                    }
                }
                if [0.75,1.5,3.0].contains(where:{ abs(note.length-$0)<0.03 }) {
                    pen.dot(px+gap,py-(pos.isMultiple(of:2) ? gap/2 : 0),gap*0.14,col)
                }
            }
        }
        bar(end,indices.upperBound==events.count ? 3.7 : 1.2)
        if indices.upperBound==events.count { bar(end-5) }
    }
}

struct Runway: View {
    let round: Round
    let keys: Keyboard
    let finish: Finish
    let beat: Double
    let faded: Bool
    var body: some View {
        Canvas { pen,size in
            let w = size.width, h = size.height, far = 0.315, wood = finish == .walnut
            let count = keys.count, key = (w-12)/count
            let grid = Color(hex:wood ? 0xe2bd88 : 0x9f8051)
            func point(_ k: Double,_ s: Double) -> CGPoint {
                CGPoint(x:w*0.5+(k-count/2)*key*s,y:h*(s-far)/(1-far))
            }
            func plane(_ a: Double,_ b: Double,_ front: Double,_ back: Double) -> Path {
                var p = Path()
                p.move(to:point(a,front)); p.addLine(to:point(a,back)); p.addLine(to:point(b,back)); p.addLine(to:point(b,front)); p.closeSubpath()
                return p
            }
            pen.wash(plane(-4/key,count+4/key,1,far),[0x946439,0xf3d799,0x915628])
            pen.wash(plane(0,count,1,far),wood ? [0x30231f,0x593b31,0x36221d] : [0xe8dac0,0xf1e8d5,0xe5d4b7])
            for lane in 0..<keys.whites.count {
                let i = Double(lane)
                if lane.isMultiple(of:2) { pen.fill(plane(i,i+1,1,far),with:.color(.white.opacity(0.065))) }
                if wood {
                    for j in 1...7 {
                        let k = i+Double(j)*0.125
                        pen.line(point(k,1),point(k,far),grid.opacity(0.085),0.6)
                    }
                }
                pen.line(point(i,1),point(i,far),grid.opacity(0.56))
            }
            for pitch in round.remaining {
                let k = keys.lane(pitch)
                pen.fill(plane(k-0.5,k+0.5,1,far),with:.color((wood ? Color.brass : .wine).opacity(faded ? 0 : 0.08)))
            }
            let step = max(0,Int(beat.rounded(.up)))
            for n in step...step+6 {
                let s = 1/(1+0.385*(Double(n)-beat))
                if s>far { pen.line(point(0,s),point(count,s),grid.opacity(0.42)) }
            }
            pen.opacity = faded ? 0.30 : 1
            let events = round.lesson.strikes
            for j in (round.index..<min(events.count,round.index+48)).reversed() {
                let distance = max(0,events[j].beat-beat)
                if distance>4.8 { continue }
                let s = 1/(1+0.385*distance)
                let active = j==round.index
                let lip = min(5,h*0.045)*s
                let height = min(h*0.21,26)*s
                let back = max(far,s-height*(1-far)/h)
                for note in events[j].notes {
                    let k = keys.lane(note.pitch), dark = Note.black(note.pitch)
                    let a = dark ? 0.255 : 0.385
                    let tile = plane(k-a,k+a,s,back)
                    let edge = Color(hex:active ? 0x792318 : 0x925e30)
                    var layer = pen
                    layer.opacity *= min(1,(4.8-distance)*1.6)
                    layer.translateBy(x:0,y:-lip-1)
                    layer.fill(tile.offsetBy(dx:0,dy:lip+1.7),with:.color(.black.opacity(0.22)))
                    layer.fill(tile.offsetBy(dx:0,dy:lip),with:.color(edge))
                    layer.wash(tile,active ? [0xe07b59,0xb4452d,0x942e1d] : [0xffedc0,0xe6be82,0xd5a25b])
                    layer.stroke(tile,with:.color(edge.opacity(0.74)),lineWidth:0.8)
                    layer.line(point(k-a,back),point(k+a,back),.white.opacity(0.72),1.25)
                    let center = point(k,(s+back)/2)
                    if !faded && height>8 && key*s>16 {
                        layer.label(Note.names[note.pitch%12],center.x,center.y,min(key*s*0.45,height*0.8),active ? .paper : .ink,bold:true)
                    }
                }
            }
        }.clipped()
    }
}

struct PianoView: View {
    let keys: Keyboard
    let targets: Set<Int>
    let flash: Int?
    let guided: Bool
    let press: (Int)->Void
    var body: some View {
        GeometryReader { box in
            let w = box.size.width/keys.count, h = box.size.height
            ZStack(alignment:.topLeading) {
                ForEach(keys.whites,id:\.self) { pitch in
                    let i = keys.lane(pitch)-0.5
                    key(pitch,w:w,h:h,black:false).offset(x:w*i)
                }
                ForEach(keys.whites.dropLast(),id:\.self) { pitch in
                    if Note.black(pitch+1) {
                        key(pitch+1,w:w*0.46,h:h*0.58,black:true).offset(x:w*(keys.lane(pitch)+0.27))
                    }
                }
            }.frame(width:box.size.width,height:h,alignment:.topLeading)
                .background(Color.ink).clipShape(RoundedRectangle(cornerRadius:4))
                .shadow(color:.ink.opacity(0.23),radius:3,y:3)
        }
    }
    private func key(_ pitch: Int,w: Double,h: Double,black: Bool) -> some View {
        let active = (guided && targets.contains(pitch)) || flash==pitch
        let colors = active ? [0x8e3023,0xb14732,0xd06949] : black ? [0x2b2420,0x423c37,0x191614] : [0xe4d4be,0xfcf6e9,0xfffaf1]
        return Button { press(pitch) } label:{
            ZStack(alignment:.bottom) {
                RoundedRectangle(cornerRadius:3).fill(LinearGradient(colors:colors.map { Color(hex:$0) },startPoint:.top,endPoint:.bottom))
                    .padding(.bottom,black ? 3 : 2)
                if guided && !black && w>13 {
                    Text(pitch%12==0 && w>27 ? Note.name(pitch) : Note.names[pitch%12])
                        .font(.book(min(19,h*0.28,w*0.55),bold:true)).foregroundStyle(active ? Color.paper : Color.ink)
                        .padding(.bottom,h*0.07)
                }
            }
            .frame(width:max(1,w-1),height:h).background(black ? Color.black : Color(hex:active ? 0x832516 : 0xbfa780))
            .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(Note.name(pitch))
    }
}
