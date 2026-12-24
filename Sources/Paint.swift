import AppKit

extension Pond {
    func drawTackle() {
        let a = handle, b = tip
        let active = game.hasLine || aim != nil
        let bent = game.stage == .hooked || game.stage == .fight
        let force = flex*31
        let elbow = a.to(b,0.52).offset(bent ? -9:-force,active ? -14-(bent ? 26:0)-game.tension*29 : -3-force)
        func sample(_ f:CGFloat) -> Point { a.to(elbow,f).to(elbow.to(b,f),f) }
        let near = hover.map{bucket.contains($0)} ?? false
        let bounce = game.stage == .landed ? clamp((game.time-0.8)/0.4,0,1):0
        let off:CGFloat = (near ? -2:0) - 3.6*sin(bounce * .pi*2)*(1-bounce)
        oval(bx(73,207,180,15),col(0x11202a,0.09))
        art(assets.station(place),in:bx(48,74+off,246,164))
        if pail != .ivory {
            art(assets.gear[pail.rawValue-1],in:bx(169.5,83+off,99,111))
        }
        if store.book.hasFish {
            let shift = 7*sin(elapsed*1.72)
            let p = rim.offset(shift,off+1)
            oval(bx(p.x-8,p.y-2.7,16,5.4),col(0x174c50,0.66))
            path(p.offset(-7,0),p.offset(-10,2*sin(elapsed*5.6)),col(0x174c50,0.54),2)
            oval(bx(rim.x-21,rim.y-4+off,42,9),col(0xfffcde,0.64),outline:0.9)
        }
        if !active {
            let float = b.offset(2.8*sin(elapsed*1.25),55+1.4*sin(elapsed*1.6))
            path(b,float,col(0x221e1a,0.86),1.4)
            path(b.offset(0.65,0),float.offset(0.65,0),col(0xfff5d2,0.80),0.6)
            path(float.offset(0,-4),float.offset(0,24),ink,1.6)
            oval(bx(float.x-4.6,float.y-1,9.2,22),ink)
            oval(bx(float.x-3.6,float.y,7.2,20),col(0xfff3d3))
            oval(bx(float.x-3.7,float.y,7.4,11),col(0xe4522a))
            fill(bx(float.x-3.7,float.y+5,7.4,5),col(0xe4522a))
        }
        path(a,b,col(0xfff7d4,dark ? 0.55:0.24),5.6,through:elbow)
        // The tapered bamboo blank uses continuous strokes, with narrow metal ferrules.
        let danger = game.stage == .fight && game.tension >= 0.64
        for pass in 0...2 {
            for i in 0..<40 {
                let f = CGFloat(i)/40
                let thick = 4.9-f*3.75
                let width = [thick+1.2,thick,max(0.35,thick*0.24)][pass]
                let color = [col(0x281f19),danger ? col(0xff5a2c):col(rod.shaft),col(rod.gleam,0.91)][pass]
                let off = pass == 2 ? -thick*0.23 : 0.0
                path(sample(f).offset(0,off),sample(f+0.025).offset(0,off),color,width)
            }
        }
        let delta = sample(0.04)
        let angle = atan2(delta.y-a.y,delta.x-a.x)
        let len = a.distance(sample(0.215))
        if let ctx = NSGraphicsContext.current?.cgContext {
            ctx.saveGState()
            ctx.translateBy(x:a.x,y:a.y)
            ctx.rotate(by:angle)
            fill(bx(-4.2,-5.2,len+7,10.4),col(0x39241b),3.2)
            fill(bx(0,-4,len,8),col(rod.grip),1.3)
            for n in 1...9 {
                let k = len*CGFloat(n)/10
                path(Point(x:k-0.8,y:2.7),Point(x:k+0.8,y:-2.7),col(rod.wrap),0.56)
            }
            fill(bx(0,0.9,len,1.1),col(rod.gleam,0.68))
            fill(bx(len,-3.1,1.1,6.2),col(0xf8cc80))
            ctx.restoreGState()
        }
        for f in [0.39,0.61,0.79,0.945] {
            let p = sample(f)
            let d = sample(f+0.01)
            let o = atan2(d.y-p.y,d.x-p.x)
            let v = (2.55-f*1.42)
            path(p.offset(sin(o)*v,-cos(o)*v),p.offset(-sin(o)*v,cos(o)*v),col(0x382823),1.8)
            let q = sample(f+0.012)
            path(q.offset(sin(o)*v*0.8,-cos(o)*v*0.8),q.offset(-sin(o)*v*0.8,cos(o)*v*0.8),col(rod.gleam),0.85)
        }
        if game.stage == .idle && aim == nil {visitor(at:b)}
    }
    // Infrequent ambient movement, strictly inside the widget.
    func visitor(at b:Point) {
        let u = (elapsed + 52).truncatingRemainder(dividingBy:97)
        guard u<8 else {return}
        if place == .sea {
            for j in 0...2 {
                let q = (u-0.62*Double(j))/2.2
                if q <= 0 || q >= 1 {continue}
                let w = 4+q*6
                let x = 73 + 5*sin(q*6+Double(j))
                let r = bx(x,184-q*35,w,w)
                oval(r,col(0x326072,0.4*(1-q)),outline:1.8)
                oval(r,col(0xe1fafd,0.95*(1-q)),outline:1.1)
                oval(bx(x+1,r.minY+1,2,2),col(0xffffff,1-q))
            }
            return
        }
        let fly = pow(max(0,1-u/1.8),2)+pow(max(0,(u-6.3)/1.7),2)
        let g = NSGraphicsContext.current!.cgContext
        g.saveGState()
        g.translateBy(x:b.x+108*fly,y:b.y-4-70*fly+sin(u*9)*min(1,fly*12)*5)
        g.rotate(by:-0.18)
        let wing = 0.52 + sin(u*17)*min(0.45,fly*12+0.035)
        for sign in [-1.0,1.0] {
            for offset in [0.0,0.52] {
                g.saveGState()
                g.rotate(by:sign*(wing+offset))
                let r = bx(0,-2.6,18,5.2)
                oval(r,col(0xc8e6df,0.78))
                oval(r,col(0x365358,0.78),outline:0.8)
                g.restoreGState()
            }
        }
        path(Point(x:-3,y:0),Point(x:23,y:0),col(0x603529),3.1)
        path(Point(x:-3,y:0),Point(x:22,y:0),col(0xe25c34),2)
        oval(bx(-6,-3,6,6),ink)
        oval(bx(-5,-2,2,2),col(0xf2bb7c))
        g.restoreGState()
    }
    func overlays() {
        let t = game.time
        func label(_ title:String, width:CGFloat = 210, warning:Bool = false) {
            let r = bx((300-width)/2,18,width,32)
            fill(r,warning ? col(0xac4029,0.98):col(0x0d373b,0.95),16)
            text(title,r,16,paper,.medium,.center)
        }
        if !hints && (game.stage == .idle || game.stage == .nibble || game.stage == .hooked || aim != nil) {return}
        if flex > 0 {return}
        if aim != nil { label("松开抛竿",width:111); return }
        switch game.stage {
        case .idle:
            if let p = hover, bucket.contains(p) { label("点桶查看 · 拖桶移动",width:190) }
            else if elapsed < 7 && showTips && first { label("轻点抛竿 · 拖到桌面选点",width:229) }
        case .nibble: label("点一下逗鱼",width:132)
        case .hooked:
            if t < 5 || wireReveal > 0.05 { label("咬钩了，点钓台提竿") }
        case .fight:
            let danger = game.tension >= 0.64
            if hints && (game.holding || danger || t < 4 || wireReveal > 0.05) {
                if danger {label("松手卸力！",warning:true)}
                else if game.perfect && t<0.68 {label("漂亮的提竿",width:136)}
                else {label(game.needsFight ? (game.warning ? "要冲了，准备松手":"按住收线 · 竿红松手"):"再点一下或按住收线")}
            }
            fill(bx(76,54,148,4),col(0x15342e,0.5),2)
            fill(bx(76,54,148*game.line,4),col(0xffdf87),2)
        case .lost: label("鱼挣脱了，下次早点松手",width:235)
        case .landed where t < 0.8:
            if hints && game.perfect && game.load == .light && game.opponent != nil {label("漂亮的提竿",width:136)}
        case .landed where t >= 0.8:
            let fg = dark ? paper:ink
            let sub = dark ? mint:jade
            let accent = dark ? col(0xffc98a):ochre
            func panel(_ r:Box) {
                fill(r.offsetBy(dx:0,dy:2),col(0x15302a,0.20),14)
                fill(r,dark ? col(0x142834,0.98):col(0xfffdf5,0.98),14)
            }
            if let m = moment, game.trinket != nil || (m.kind == .koi && t>1.98) {
                panel(bx(11,13,278,77))
                art(assets.picture(m),in:bx(21,21,68,60))
                text(m.name,bx(98,22,114,26),17,fg,.semibold)
                text(store.dirty ? "存档异常":"奇遇录",bx(209,22,64,25),13,accent,.medium,.right)
                let caption = m.kind == .bottle ? "点鱼桶，读一封来信" : m.lines.first!
                text(caption,bx(98,51,182,24),15,sub,.medium)
            } else if let f = game.opponent {
                panel(bx(11,13,278,77))
                art(assets.fishes[f.species.rawValue],in:bx(19,22,91,55))
                text(f.species.name,bx(117,22,86,26),f.species.name.count >= 5 ? 15:18,fg,.semibold)
                text(banner,bx(194,22,84,26),13,accent,.medium,.right)
                let sizes = f.length+"  ·  "+f.weight
                let growth = moment?.kind == .friend && t>2.65 ? moment?.lines.last:nil
                text(growth ?? sizes,bx(117,50,169,24),growth == nil ? 15:13,sub,.medium)
            }
            if !unlocked.isEmpty && t > 1.75 && !store.dirty {
                fill(bx(22,194,256,33),col(0x123d39,0.96),16)
                text(unlocked,bx(22,194,256,33),14,col(0xffe5a3),.medium,.center)
            }
        default: break
        }
    }
}
