import AppKit

// One snapshot, in screen coordinates, supplies both the wire and the independent sprite.
struct CastFrame {
    enum Mode { case preview, flying, calm, nibble, bite, fight, jump(Species), release(Species), find(Surprise), golden }
    var mode: Mode
    var tip: Point
    var center: Point
    var lineAlpha: CGFloat = 0
    var curve: CGFloat = 0
    var time: CGFloat
    var phase: CGFloat = 0
    var progress: CGFloat = 0
    var leftwards = false
    var large = false
    var sea = false
    var showFish = true
    var night = false, rainy = false, peek = false, perfect = false
    var approach = 0.0, twitch = 0.0
    var species = Species.carp
    var wireBox:Box {
        let minX = min(tip.x,center.x), minY = min(tip.y,center.y)
        return bx(minX-4,minY-curve-5,abs(center.x-tip.x)+8,abs(center.y-tip.y)+curve+15).integral
    }
    func point(_ p: Point, in r: Box) -> Point {Point(x:p.x-r.minX,y:r.maxY-p.y)}
    func wire(in r:Box) {
        guard lineAlpha>0 else {return}
        let a = point(tip,in:r),b = point(center,in:r).offset(0,-6)
        let c = a.to(b,0.5).offset(0,curve)
        path(a,b,col(0x14242a,0.54*lineAlpha),1.9,through:c)
        path(a,b,col(0xfff8da,0.96*lineAlpha),0.85,through:c)
    }
    func sprite(_ assets:Artwork,at p:Point) {
        func ring(_ f:CGFloat,_ radius:CGFloat) {
            let w = 2+radius*f
            let box = bx(p.x-w,p.y-w*0.31,w*2,w*0.62)
            oval(box,col(0x0e4958,0.48*(1-f)),outline:1.9)
            oval(box.offsetBy(dx:0,dy:-0.65),col(sea ? 0xa4e3ff:0xe0fdfb,0.92*(1-f)),outline:1.05)
        }
        func leap(_ s:Species) {
            let k = sin(.pi*progress)
            let size: CGFloat = (large ? 40:23) + k*34
            let g = NSGraphicsContext.current!.cgContext
            g.saveGState()
            g.translateBy(x:p.x,y:p.y)
            g.rotate(by:(leftwards ? 1:-1)*(0.57-1.35*progress+0.16*sin(progress*23)))
            if !leftwards {g.scaleBy(x:-1,y:1)}
            art(assets.fishes[s.rawValue],in:bx(-size/2,-size*0.32,size,size*0.64))
            g.restoreGState()
            for i in 1...4 {
                let x = CGFloat(i)
                oval(bx(p.x+(leftwards ? 1 : -1)*(size/2+x*3),p.y+cos(x*4)*10+12*progress,2,3),col(0x68bfc5,k*0.89))
            }
        }
        var speed:CGFloat = 0.52, radius:CGFloat = 22, sink:CGFloat = 0
        var shadow = false
        switch mode {
        case .preview:
            ring(0.49,32)
            oval(bx(p.x-3,p.y-3,6,6),col(0xf05a35))
            return
        case .golden:
            if time < 0.35 { ring(time/0.35,20); return }
            if progress >= 1 { ring(clamp((time-1.36)/0.52,0,1),40);return }
            let g = NSGraphicsContext.current!.cgContext
            let k = sin(.pi*progress)
            g.saveGState()
            g.translateBy(x:p.x,y:p.y)
            g.rotate(by:(leftwards ? 1:-1)*(0.96-1.92*progress))
            if !leftwards {g.scaleBy(x:-1,y:1)}
            let size = 29+49*k
            art(assets.koi,in:bx(-size/2,-size*0.28,size,size*0.56),alpha:min(1,4*k))
            g.restoreGState()
            for i in 0..<6 {
                let j = CGFloat(i)
                let q = p.offset(43*cos(j*2.42+progress),30*sin(j*2.42+progress))
                let r = 2.7*k
                path(q.offset(-r,0),q.offset(r,0),col(0xffda76,k),1.3)
                path(q.offset(0,-r),q.offset(0,r),col(0xfff6b6,k),1.3)
            }
            return
        case let .find(s):
            let size = 22 + 25*sin(progress * .pi)
            art(s == .chest ? assets.gear[4]:assets.finds[s.rawValue],in:bx(p.x-size/2,p.y-size/2,size,size))
            return
        case let .jump(s):
            leap(s)
            if perfect && progress<0.48 {
                for i in 0..<7 {
                    let a = CGFloat(i)*0.52
                    let u = progress*2
                    oval(bx(p.x+u*36*cos(a),p.y-24*sin(a)*u+21*u*u,2.4,4),col(0xb4eafa,1-u))
                }
            }
            return
        case let .release(s):
            if progress < 1 {leap(s)} else {ring(clamp((time-0.6)/0.55,0,1),28)}
            return
        case .flying: radius = 0
        case .calm: sink = 0.8*sin(time*3) + twitch; shadow = approach > 0
        case .nibble: sink = 1.3-3.6*cos(time*9); speed = 1;shadow = true
        case .bite: sink = 8+sin(time*7);speed = time<4 ? 1.45:0.66;radius = 30;shadow = true
        case .fight: sink = 5;radius = 32;speed = 1.48;shadow = true
        }
        if radius>0 {
            if shadow && showFish {
                let w:CGFloat = large ? 49:33
                let shift = (1-approach)*35
                let left = p.x+shift+5*sin(time*2)-w/2
                let box = bx(left,p.y-4+shift*0.22,w,w*0.46)
                art(assets.shadows[species.rawValue],in:box,alpha:(0.22+0.32*progress)*approach)
                if peek {art(assets.fishes[species.rawValue],in:box.offsetBy(dx:0,dy:-5),alpha:0.74)}
                if approach > 0.3 && approach < 1 {
                    for i in 0..<3 {
                        let z = (time*0.9+Double(i)*0.33).truncatingRemainder(dividingBy:1)
                        oval(bx(left+z*6,p.y-z*14,2+2*z,2+2*z),col(0xe0faff,0.8*(1-z)),outline:1)
                    }
                }
            }
            if rainy {
                let u = (phase*1.8).truncatingRemainder(dividingBy:1)
                oval(bx(p.x+24*cos(floor(phase*1.8)*4)-7*u,p.y+10,14*u,5*u),col(0x91bfd6,1-u),outline:1)
            }
            if case .calm = mode, time < 0.48 {
                ring(time/0.48,40)
                for i in 0..<6 {
                    let u = time/0.48
                    let y = sin(.pi*u)*(12+4*sin(Double(i)))
                    oval(bx(p.x+(Double(i)-2.5)*11*u,p.y-y,2,4),col(0x74c8df,1-u))
                }
            }
            for offset in [0.0,0.5] { ring((phase*speed+offset).truncatingRemainder(dividingBy:1),radius) }
        }
        let x = p.x, y = p.y+sink
        if night {
            oval(bx(x-8,y-23,16,16),col(0xffc85a,0.18))
            oval(bx(x-3,y-18,6,6),col(0xffef88,0.94))
        }
        path(Point(x:x,y:y-15),Point(x:x,y:y-6),col(0xa03426),1.5)
        oval(bx(x-4,y-11,8,12-sink*0.61),col(0x193438,0.86))
        oval(bx(x-3.1,y-10,6.2,10-sink*0.62),col(0xfff1c9))
        oval(bx(x-3.1,y-10,6.2,6.3),col(0xf44221))
        oval(bx(x-1.8,y-9,1.7,2.5),col(0xfffce7))
    }
}

extension Pond {
    func scene() -> CastFrame? {
        let m = map, t = game.time
        let root = m.global(tip), bucket = m.global(rim)
        let finish = m.global(Point(x:88,y:67))
        var f = CastFrame(mode:.calm,tip:root,center:target,time:t,phase:t,large:game.needsFight)
        f.sea = place == .sea
        f.night = sun.lamp
        f.rainy = sky == .rain
        f.species = game.opponent?.species ?? .carp
        f.perfect = game.perfect
        f.approach = 1
        let shift = max(0,game.displacement - 8*max(0,1-game.teaseAge*3))
        let water = target.to(finish,min(1,shift/max(1,target.distance(finish))))
        f.showFish = game.trinket == nil
        func arc(_ a:Point,_ b:Point,_ u:Double,_ height:Double) -> Point {
            let q = a.to(b,u)
            let ceiling = m.screens.first(where:{$0.contains(q)})?.maxY ?? max(a.y,b.y)+height
            return q.offset(0,min(max(0,ceiling-q.y-12),height)*4*u*(1-u))
        }
        if let aim {
            f.mode = .preview; f.center = aim; f.lineAlpha = 0.97; f.curve = 13
            return f
        }
        switch game.stage {
        case .flying:
            f.mode = .flying
            f.center = arc(root,target,clamp((t-0.19)/0.71,0,1),72)
            f.lineAlpha = 1;f.curve = 14
        case .waiting,.nibble,.hooked:
            f.center = water
            if game.teaseAge < 0.45 {f.center.y += sin(game.teaseAge/0.45 * .pi)*7}
            f.curve = min(28,root.distance(target)*0.055)
            let fade:Double
            switch game.stage {
            case .hooked:
                f.center = m.landing(water.offset(14*sin(min(t,1.4)*1.35),-4))
                f.mode = .bite; f.curve = 0; fade = clamp(5-t,0,1)
            case .nibble: f.mode = .nibble; fade = 0.25
            default:
                fade = clamp(1.55-t,0,1)
                f.approach = clamp(1-(game.untilBite-1.6)/3.2,0,1)
                if game.teaseAge<1.4 {f.approach = game.tease == .scatter ? 0:0.84}
                f.twitch = 3.6*pow(max(0,sin(t*3.7)),8)*f.approach
            }
            if game.tease == .scatter && game.teaseAge < 0.9 && game.stage != .hooked {f.approach = 0}
            f.lineAlpha = max(fade,wireReveal < 0.02 ? 0:wireReveal)
        case .fight:
            f.mode = .fight
            let p = water.to(finish,visualLine)
            f.progress = game.line
            f.peek = game.line > 0.78 || (game.rushing && game.holding && game.phase < 1.53)
            let power = game.rushing ? 54.0:game.warning ? 31.0:game.needsFight ? 19.0:8.0
            let strength = min(1,1-game.line)*min(power,target.distance(finish)*0.12)
            f.center = m.landing(p.offset(strength*sin(t*3.6),strength*0.48*sin(t*4.8)))
            f.lineAlpha = game.holding ? 1:wireReveal
            f.curve = game.holding ? 0:12
        case .landed where t<0.8:
            if let fish = game.opponent {f.mode = .jump(fish.species)}
            else if let item = game.trinket {f.mode = .find(item)} else {return nil}
            let from = game.load == .light ? water:water.to(finish,visualLine)
            f.leftwards = bucket.x < from.x
            f.progress = t/0.8
            f.center = arc(from,bucket,f.progress,min(145,55+from.distance(bucket)*0.14))
        case .landed where moment?.kind == .koi && t < 2.65:
            f.mode = .golden
            f.time = t-0.8
            f.progress = clamp((f.time-0.35)/1.01,0,1)
            let to = m.landing(target.offset(target.x < m.home.midX ? 84:-84,0))
            f.leftwards = to.x < target.x
            f.center = arc(target,to,f.progress,59)
        default:
            guard let (s,when) = lastRelease else {return nil}
            let to = m.landing(m.global(Point(x:-45,y:125)))
            f.mode = .release(s);f.time = elapsed-when
            f.progress = clamp(f.time/0.6,0,1);f.leftwards = to.x<bucket.x
            f.center = arc(bucket,to,f.progress,55)
        }
        return f
    }
}

final class WireView:NSView {
    override var isFlipped:Bool {true}
    var state:CastFrame?
    var region:Box = .zero
    override func draw(_ dirtyRect:NSRect) {
        Color.clear.setFill();dirtyRect.fill(using:.copy)
        state?.wire(in:region)
    }
}

final class FloatView:NSView {
    override var isFlipped:Bool {true}
    var state:CastFrame?
    let assets:Artwork
    init(_ assets:Artwork) {
        self.assets = assets
        super.init(frame:bx(0,0,120,100))
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        Color.clear.setFill();dirtyRect.fill(using:.copy)
        state?.sprite(assets,at:Point(x:60,y:50))
    }
}

// A short-lived, clipped wire per display. The line disappears while waiting.
// No screen-size layer is redrawn on idle frames. Neither overlay accepts events.
final class DesktopCast {
    let bobber: FloatView
    let floatPanel: LakePanel
    private var wires: [(WireView,LakePanel)] = []
    init(_ assets:Artwork) {
        bobber = FloatView(assets)
        floatPanel = LakePanel(bobber)
        floatPanel.ignoresMouseEvents = true

    }
    func hide() {
        if floatPanel.isVisible {floatPanel.orderOut(nil)}
        trimWires(to:0)
    }
    private func trimWires(to count:Int) {
        while wires.count > count {
            let (_,panel) = wires.removeLast()
            panel.close()
        }
    }
    func render(_ pond:Pond, level:NSWindow.Level) {
        guard pond.aim != nil || pond.game.active || pond.lastRelease != nil, let state = pond.scene() else {hide(); return}
        var count = 0
        if state.lineAlpha > 0.015 {
            for screen in pond.areas {
                let region = screen.intersection(state.wireBox)
                if region.isNull || region.isEmpty { continue }
                if count == wires.count {
                    let canvas = WireView(frame:bx(0,0,1,1))
                    let panel = LakePanel(canvas)
                    panel.ignoresMouseEvents = true

                    wires.append((canvas,panel))
                }
                let (canvas,panel) = wires[count]
                count += 1
                canvas.state = state
                canvas.region = region
                if panel.level != level {panel.level = level}
                if panel.frame != region {panel.setFrame(region,display:false)}
                if !panel.isVisible {panel.orderFrontRegardless()}
                canvas.needsDisplay = true
            }
        }
        trimWires(to:count)
        bobber.state = state
        let pos = state.center.offset(-60,-50)
        if floatPanel.level != level {floatPanel.level = level}
        if floatPanel.frame.origin.distance(pos) >= 0.4 {floatPanel.setFrameOrigin(pos)}
        if !floatPanel.isVisible {floatPanel.orderFrontRegardless()}
        bobber.needsDisplay = true
    }
}
