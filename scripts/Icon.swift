import AppKit
import ImageIO

let pen = CGContext(data:nil,width:1024,height:1024,bitsPerComponent:8,bytesPerRow:4096,
    space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext:pen,flipped:false)
let ink = NSColor(srgbRed:0.43,green:0.105,blue:0.065,alpha:1)
let wine = NSColor(srgbRed:0.72,green:0.256,blue:0.165,alpha:1)
let paper = NSColor(srgbRed:1,green:0.965,blue:0.875,alpha:1)
let brass = NSColor(srgbRed:0.985,green:0.805,blue:0.52,alpha:1)
NSGradient(starting:ink,ending:wine)!.draw(in:NSRect(x:0,y:0,width:1024,height:1024),angle:70)

pen.setLineCap(.round)
func line(_ x:Double,_ y:Double,_ a:Double,_ b:Double,_ width:Double,_ color:NSColor) {
    pen.setStrokeColor(color.cgColor); pen.setLineWidth(width)
    pen.move(to:.init(x:x,y:y)); pen.addLine(to:.init(x:a,y:b)); pen.strokePath()
}
for i in 0..<5 {
    let y = 456.0+Double(i)*74
    line(190,y,834,y,10,brass.withAlphaComponent(0.64))
}
line(599,550,599,844,33,paper)
pen.saveGState()
pen.translateBy(x:482,y:536); pen.rotate(by:0.34)
pen.setFillColor(paper.cgColor)
pen.fillEllipse(in:CGRect(x:-136,y:-93,width:272,height:186))
pen.restoreGState()
for k in 0..<5 {
    let x = CGFloat(2*k-5)*70+512
    let key = NSBezierPath()
    key.move(to:NSPoint(x:x+3,y:156))
    key.line(to:NSPoint(x:x+137,y:156))
    key.line(to:NSPoint(x:512+(x+137-512)*0.57,y:353))
    key.line(to:NSPoint(x:512+(x+3-512)*0.57,y:353))
    key.close()
    (k == 2 ? brass : paper).setFill(); key.fill()
}
for k in [1,2,4] {
    let x = CGFloat(2*k-5)*70
    line(512+x*0.57,352,512+x*0.81,265,32,ink)
}
let url = URL(fileURLWithPath:"Assets.xcassets/AppIcon.appiconset/Keyline.png")
let dest = CGImageDestinationCreateWithURL(url as CFURL,"public.png" as CFString,1,nil)!
CGImageDestinationAddImage(dest,pen.makeImage()!,nil)
precondition(CGImageDestinationFinalize(dest))
