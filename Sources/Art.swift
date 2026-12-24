import AppKit

typealias Point = CGPoint
typealias Box = CGRect
typealias Color = NSColor
func col(_ c: Int, _ a: CGFloat = 1) -> Color {
    Color(srgbRed:CGFloat((c>>16)&255)/255,green:CGFloat((c>>8)&255)/255,blue:CGFloat(c&255)/255,alpha:a)
}
let ink = col(0x193f43), jade = col(0x12645f), paper = col(0xfffdf6)
let muted = col(0x5c7472), mint = col(0xe1efea), ochre = col(0xa45129)
func bx(_ x: CGFloat,_ y: CGFloat,_ w: CGFloat,_ h: CGFloat) -> Box { Box(x:x,y:y,width:w,height:h) }
func fill(_ r: Box,_ color: Color,_ radius: CGFloat = 0) {
    color.setFill()
    NSBezierPath(roundedRect:r,xRadius:radius,yRadius:radius).fill()
}
func oval(_ r: Box,_ c: Color, outline: CGFloat = 0) {
    let p = NSBezierPath(ovalIn:r)
    if outline > 0 { c.setStroke(); p.lineWidth = outline; p.stroke() } else { c.setFill(); p.fill() }
}
func path(_ a: Point,_ b: Point,_ c: Color,_ w: CGFloat,through: Point? = nil) {
    let p = NSBezierPath()
    p.move(to:a)
    if let control = through {
        p.curve(to:b, controlPoint1:a.to(control,2/3), controlPoint2:b.to(control,2/3))
    } else { p.line(to:b) }
    p.lineCapStyle = .round
    p.lineWidth = w
    c.setStroke()
    p.stroke()
}
func text(_ s: String, _ r: Box, _ size: CGFloat, _ c: Color = ink, _ weight: NSFont.Weight = .regular,
          _ align: NSTextAlignment = .left, serif: Bool = false) {
    let font = (serif ? NSFont(name:"Songti SC Bold",size:size) : nil) ?? NSFont.systemFont(ofSize:size,weight:weight)
    let style = NSMutableParagraphStyle()
    style.alignment = align
    style.lineBreakMode = .byTruncatingTail
    let a: [NSAttributedString.Key:Any] = [.font:font,.foregroundColor:c,.paragraphStyle:style]
    let word = s as NSString
    let h = word.size(withAttributes:a).height
    word.draw(in:bx(r.minX,r.midY-h/2,r.width,h+2),withAttributes:a)
}
func art(_ image: CGImage, in box: Box, alpha: CGFloat = 1) {
    guard let ctx = NSGraphicsContext.current?.cgContext else {return}
    let ratio = min(box.width/CGFloat(image.width),box.height/CGFloat(image.height))
    let w = CGFloat(image.width)*ratio, h = CGFloat(image.height)*ratio
    ctx.saveGState()
    ctx.translateBy(x:box.midX-w/2,y:box.midY+h/2)
    ctx.scaleBy(x:1,y:-1)
    ctx.setAlpha(alpha)
    ctx.draw(image,in:bx(0,0,w,h))
    ctx.restoreGState()
}
extension Point {
    func to(_ b: Point,_ t: CGFloat) -> Point { Point(x:x+(b.x-x)*t,y:y+(b.y-y)*t) }
    func offset(_ dx: CGFloat,_ dy: CGFloat) -> Point { Point(x:x+dx,y:y+dy) }
    func distance(_ b: Point) -> CGFloat { hypot(x-b.x,y-b.y) }
}
func clamp(_ x: CGFloat,_ low: CGFloat,_ high: CGFloat) -> CGFloat { min(high,max(low,x)) }

final class Artwork {
    let deck: CGImage
    let creek: CGImage
    let gear: [CGImage]
    let ivory: CGImage
    let reef: CGImage
    let finds: [CGImage]
    let koi: CGImage
    func station(_ place:Habitat)->CGImage { place == .sea ? reef : place == .stream ? creek:deck }
    func picture(_ m:Moment)->CGImage {
        if m.kind == .koi {return koi}
        if m.kind == .friend {return fishes[(m.species ?? .carp).rawValue]}
        if m.kind == .chest {return gear[4]}
        if m.kind == .treasure {return gear[5]}
        return finds[m.kind.rawValue]
    }
    let wash: [CGImage]
    let fishes: [CGImage]
    let shadows: [CGImage]

    init(_ dir: URL) {
        func load(_ name:String) -> NSBitmapImageRep {
            guard let data = try? Data(contentsOf:dir.appendingPathComponent(name+".png")),
                  let bmp = NSBitmapImageRep(data:data) else { fatalError("Missing resource: "+name) }
            return bmp
        }
        deck = load("Deck").cgImage!
        creek = load("Creek").cgImage!
        ivory = deck.cropping(to:bx(414,59,310,315))!
        let supplies = load("Gear").cgImage!
        let rects = [bx(84,31,398,434),bx(571,31,391,436),bx(1057,28,400,442),
                     bx(118,504,317,495),bx(530,588,455,389),bx(1020,512,490,464)]
        gear = rects.map{ supplies.cropping(to:$0.applying(.init(scaleX:CGFloat(supplies.width)/1536,y:CGFloat(supplies.height)/1024)))! }
        reef = load("Reef").cgImage!
        func sheet(_ name:String,_ rows:Int)->[CGImage] {
            let image = load(name).cgImage!
            let w = image.width/3, h = image.height/rows
            return (0..<(rows*3)).map { i in
                let x = (i%3)*w
                var y = (i/3)*h
                var height = h
                if rows == 4 && i%3 != 0 {
                    if i == 7 || i == 8 {height -= 12}
                    if i == 10 || i == 11 {y -= 12; height += 12}
                }
                return image.cropping(to:CGRect(x:x,y:y,width:w,height:height))!
            }
        }
        finds = sheet("Finds",2)
        let tide = sheet("Tide",4)
        koi = tide.last!
        wash = [Self.backing(dark:false), Self.backing(dark:true)]
        let atlas = load("Atlas").cgImage!
        let regions = [bx(42,58,552,358),bx(646,87,604,313),bx(20,483,611,280),
                       bx(697,445,522,348),bx(2,921,620,225),bx(630,911,625,223)]
        let lake = regions.map { box in
            let cell = atlas.cropping(to:box.applying(.init(scaleX:CGFloat(atlas.width)/1280,y:CGFloat(atlas.height)/1280)))!
            return cell
        }
        let stream = load("Stream").cgImage!
        let cw = stream.width/2, ch = stream.height/4
        let trout = (0..<8).map {i in
            stream.cropping(to:CGRect(x:(i%2)*cw,y:(i/2)*ch,width:cw,height:ch))!
        }
        fishes = lake + tide.dropLast() + trout
        shadows = fishes.map { fish in
            let ctx = CGContext(data:nil,width:fish.width,height:fish.height,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
            let box = bx(0,0,CGFloat(fish.width),CGFloat(fish.height))
            ctx.clip(to:box,mask:fish)
            ctx.setFillColor(col(0x0c4147).cgColor)
            ctx.fill(box)
            return ctx.makeImage()!
        }
    }
    // Backdrop alpha is independent of the inked tackle and of the hit area.
    static func backing(dark: Bool) -> CGImage {
        let w = 600, h = 480
        let ctx = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                            space:CGColorSpace(name:CGColorSpace.sRGB)!,
                            bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        let dst = ctx.data!.assumingMemoryBound(to: UInt8.self)
        let rgb = dark ? [19.0,34.0,47.0] : [255.0,249.0,235.0]
        for y in 0..<h {
            for x in 0..<w {
                let u = Double(abs(x-w/2)-194), v = Double(abs(y-h/2)-134)
                let distance = hypot(max(0,u),max(0,v)) + min(max(u,v),0) - 105
                let k = max(0,min(1,-distance/90))
                let alpha = k*k*(3-2*k)
                let i = (y*w+x)*4
                for c in 0..<3 {dst[i+c] = UInt8((rgb[c]*alpha).rounded())}
                dst[i+3] = UInt8((255*alpha).rounded())
            }
        }
        return ctx.makeImage()!
    }
}
