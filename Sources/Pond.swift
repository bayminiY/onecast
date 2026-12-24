import AppKit

// Positions outside the widget are global AppKit points (Y up), never scaled
// with the tackle. View-local drawing is Y down, in a 300 x 240 design space.
struct CastingMap {
    var panel: Box
    var screens: [Box]
    var mirror: Bool
    func global(_ p: Point) -> Point {
        Point(x: panel.minX + (mirror ? 300-p.x : p.x)*panel.width/300,
              y: panel.maxY-p.y*panel.height/240)
    }
    func local(_ p: Point) -> Point {
        let x = (p.x-panel.minX)*300/panel.width
        return Point(x:mirror ? 300-x:x,y:(panel.maxY-p.y)*240/panel.height)
    }
    var home: Box { screens.first(where:{$0.contains(Point(x:panel.midX,y:panel.midY))}) ?? screens[0] }
    func landing(_ p:Point) -> Point {
        // Keep the float visible at the menu bar, dock and screen edges.
        let candidates = screens.map { screen -> Point in
            let r = screen.insetBy(dx:8,dy:15)
            return Point(x:clamp(p.x,r.minX,r.maxX),y:clamp(p.y,r.minY,r.maxY))
        }
        return candidates.min(by:{$0.distance(p)<$1.distance(p)}) ?? p
    }
    static func zone(_ seconds:Double, roll:Double = .random(in:0..<1))->Int {
        if seconds < 0.25 {return roll < 0.35 ? 0:roll < 0.75 ? 1:2}
        return seconds < 0.8 ? 0:seconds < 1.4 ? 1:2
    }
    func randomDrop(hold:Double = 0) -> Point {
        let screen = home.insetBy(dx:18,dy:22)
        let zone = Self.zone(hold)
        let ideal = [0.25,0.52,0.82][zone]
        var nearest: Point?, error = Double.infinity
        func sample(_ p:Point)->Bool {
            guard !panel.insetBy(dx:-18,dy:-18).contains(p) else {return false}
            let d = depth(at:p)
            if abs(d-ideal) < error {nearest = p;error = abs(d-ideal)}
            return zone == (d < 0.36 ? 0:d < 0.68 ? 1:2)
        }
        for _ in 0..<128 {
            let p = Point(x:CGFloat.random(in:screen.minX...screen.maxX),y:CGFloat.random(in:screen.minY...screen.maxY))
            if sample(p) {return p}
        }
        for i in 0...16 {
            for j in 0...12 {
                let p = Point(x:screen.minX+CGFloat(i)*screen.width/16,y:screen.minY+CGFloat(j)*screen.height/12)
                if sample(p) {return p}
            }
        }
        return nearest ?? landing(screen.origin)
    }
    func depth(at p:Point) -> CGFloat {
        let rod = global(Point(x:160,y:185))
        let s = home
        let maxRange = hypot(max(abs(rod.x-s.maxX),abs(rod.x-s.minX)),max(abs(rod.y-s.maxY),abs(rod.y-s.minY)))
        return clamp(rod.distance(p)/max(1,maxRange),0,1)
    }
}

final class Pond: NSView {
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    let assets: Artwork
    let store: Store
    var game = Fishing()
    var target = Point(x:245,y:285)
    let handle = Point(x:161,y:187)
    let bucket = bx(172,91,95,98)
    let rim = Point(x:219,y:110)
    var elapsed = 0.0
    var lastRelease: (Species,Double)?
    var first = true
    var banner = ""
    var place = Habitat.fresh
    var rod = Rod.bamboo
    var pail = Pail.ivory
    var light = Daylight.auto, weather = Weather.auto
    var sun = Daylight.day, sky = Weather.clear
    var skyAge = 60.0
    var snow = 0.0
    let sounds = Effects()
    var visualLine = 0.0
    var pressedAt = 0.0, castFlex = 0.0
    var heldFor:Double {drag == .aim && aim == nil ? min(2,max(0,elapsed-pressedAt)):0}
    var flex:Double {heldFor < 0.25 ? 0:min(1,heldFor/2)}
    var moment:Moment?
    var unlocked = ""
    var openMoment: (Moment)->Void = {_ in}
    var koiRoll:()->Int = {Int.random(in:0..<1000)}
    var celebrating:Bool {game.stage == .landed && moment?.kind == .koi && game.time < 2.65}
    var result:Moment? {game.stage == .landed ? moment:nil}
    var openBucket: () -> Void = {}
    var showMenu: (NSEvent) -> Void = {_ in}
    var resize: (CGFloat) -> Void = {_ in}
    var didMove: () -> Void = {}
    var refreshJournal: () -> Void = {}
    var requestFrame: () -> Void = {}
    enum Drag { case none, move, aim, bucket, strike, fight }
    var drag = Drag.none
    var press = Point.zero
    var origin = Point.zero
    var aim: Point?
    var hover: Point? {
        didSet {
            if let p = hover, oldValue == nil || p.distance(oldValue!) > 1 {lastHover = elapsed}
        }
    }
    var lastHover = -10.0
    var wireReveal: CGFloat { hoverAmount*clamp(lastHover+2.8-elapsed,0,1) }
    var hoverAmount: CGFloat = 0
    var showTips = true
    var hints = true
    var isEngaged: Bool { drag != .none }
    var mirror = false
    var dark = false
    var opacity: CGFloat = 0.80
    var areas = [bx(0,0,1440,900)]
    var board: Box { window?.frame ?? frame }
    var map: CastingMap { CastingMap(panel:board,screens:areas,mirror:mirror) }
    var tip: Point {
        let rest = Point(x:41,y:32+0.50*sin(elapsed*1.4))
        if flex>0 {return rest.offset(112*flex+sin(elapsed*26)*pow(flex,6),-16*flex)}
        guard game.hasLine || aim != nil else { return rest }
        let pos = map.local(aim ?? target)
        let t = game.time
        let direction = atan2(pos.x-handle.x, max(70,abs(pos.y-handle.y)))
        var end = Point(x:110+79*sin(direction),y:24+abs(direction)*18)
        if aim != nil { return end.offset(0,-3) }
        switch game.stage {
        case .flying:
            let f = min(1,t/0.9)
            let up = Point(x:178,y:19)
            end = f < 0.26 ? rest.offset(112*castFlex,-16*castFlex).to(up,sin(f/0.26*Double.pi/2)) : up.to(end,1-pow((1-f)/0.74,4)).offset(0,7*sin((f-0.26)*13)*(1-f))
        case .nibble: end.y += 3.1*abs(sin(t*6))
        case .hooked: end.y += 21 + (t < 4 ? 3.7:1.5)*sin(t*(t < 4 ? 14:3))
        case .fight: end = end.offset((game.warning ? 17:7)*sin(t*4.5),14 + 18*game.tension + (game.rushing ? 8:3)*sin(t*12))
        default: end.y += sin(elapsed*1.7)
        }
        return end
    }
    init(art:Artwork, store:Store) {
        assets = art
        self.store = store
        super.init(frame:bx(0,0,190,152))
        setAccessibilityLabel("一竿，点钓台抛投或收竿，拖鱼桶移动，点桶看鱼获")
    }
    required init?(coder: NSCoder) { fatalError() }
    func update(_ dt: Double) {
        elapsed += dt
        skyAge += dt
        if skyAge >= 15 {refreshSky()}
        snow = clamp(snow + (sky != .snow || hover != nil ? -dt*4:dt*0.075),0,1)
        let last = game.stage, rush = game.rushing, age = game.time
        game.advance(dt)
        if game.stage == .fight || game.stage == .landed {visualLine += (game.line-visualLine)*min(1,dt*12)}
        if last == .flying && game.stage == .waiting {sounds.play(.plop)}
        if !rush && game.rushing && game.holding {sounds.play(.rush)}
        if last == .landed && age < 0.8 && game.time >= 0.8 && game.opponent != nil {sounds.play(.pail)}
        sounds.reel(game.holding && game.stage == .fight)
        hoverAmount += ((hover != nil || aim != nil ? 1:0)-hoverAmount)*min(1,dt*12)
        processTransition(last)
        if let (_,time) = lastRelease, elapsed-time > 1.15 {lastRelease = nil}
        needsDisplay = true
    }
    func processTransition(_ last: Fishing.Stage) {
        guard game.stage == .landed, last != .landed else { return }
        let b = store.book
        moment = nil
        unlocked = ""
        if let kind = game.trinket {
            store.change{moment = $0.discover(kind,at:place)}
            banner = "奇遇录"
        } else if var fish = game.opponent {
            fish.when = Date()
            banner = fish.reunion ? "好久不见" : !b.discovered.contains(fish.species) ? "初次相遇" :
                (fish.grams > (b.best(.weight,for:fish.species).first?.grams ?? 0) ||
                 fish.mm > (b.best(.length,for:fish.species).first?.mm ?? 0) ? "个人新纪录" : "")
            store.change{moment = $0.land(fish,koiRoll:koiRoll())}
        }
        let after = store.book
        var rewards = Rod.allCases.filter{!$0.available(b) && $0.available(after)}.map(\.name)
        rewards += Pail.allCases.filter{!$0.available(b) && $0.available(after)}.map{$0.name+"桶"}
        if !Habitat.stream.available(b) && Habitat.stream.available(after) {rewards.insert("山溪",at:0)}
        if !rewards.isEmpty {unlocked = "解锁「" + rewards.joined(separator:"、") + "」"}
        sounds.reel(false)
        if store.dirty { banner = "存档异常" }
        refreshJournal()
    }
    func cast(to point:Point?, hold:Double = 0) {
        guard game.canCast && !celebrating else { return }
        lastRelease = nil
        let field = map
        target = point.map(field.landing) ?? field.randomDrop(hold:hold)
        visualLine = 0
        castFlex = hold < 0.25 ? 0:min(1,hold/2)
        moment = nil
        let find = store.book.find()
        let item = find == nil ? store.book.draw(depth:field.depth(at:target),habitat:place):nil
        let grams = item?.grams ?? 0
        let load = Fishing.load(for:grams,tutorial:store.book.entries.isEmpty)
        game.cast(fish:item,seconds:first ? Double.random(in:2.5...4) : Double.random(in:4...13),fight:load == .heavy,find:find,medium:load == .medium)
        sounds.play(.cast)
        first = false
        needsDisplay = true
    }
    func local(_ p: Point) -> Point {
        let x = p.x*300/bounds.width
        return Point(x:mirror ? 300-x:x,y:p.y*240/bounds.height)
    }
    func accepts(_ p:Point) -> Bool {
        let d = hypot(max(0,abs(p.x-150)-97),max(0,abs(p.y-120)-67))
        return d <= 48
    }
    func stopHold() {
        drag = .none
        aim = nil
        game.holding = false
        sounds.reel(false)
        hover = nil
        needsDisplay = true
    }
    override func mouseDown(with event:NSEvent) {
        press = NSEvent.mouseLocation
        origin = board.origin
        begin(local(convert(event.locationInWindow,from:nil)),moving:event.modifierFlags.contains(.option))
        requestFrame()
    }
    func begin(_ point:Point,moving:Bool=false) {
        guard accepts(point) else {return}
        if moving { drag = .move }
        else if bucket.contains(point) { drag = .bucket }
        else if game.canCast && !celebrating { drag = .aim; pressedAt = elapsed }
        else if game.stage == .fight || game.stage == .hooked {
            drag = .fight
            strike()
        } else if game.stage == .waiting || game.stage == .nibble { drag = .strike; strike() }
    }
    func strike() {
        let last = game.stage
        game.pull()
        if game.stage == .fight && game.holding {sounds.reel(true)}
        if last == .hooked && game.perfect && game.stage == .landed && game.opponent != nil {sounds.play(.rush)}
        processTransition(last)
        needsDisplay = true
    }
    override func mouseDragged(with event:NSEvent) { track(to:NSEvent.mouseLocation); requestFrame() }
    func track(to now:Point) {
        if press.distance(now) < (drag == .aim ? 5:3) && aim == nil && drag != .move { return }
        switch drag {
        case .aim: aim = map.landing(now)
        case .move,.bucket:
            drag = .move
            window?.setFrameOrigin(origin.offset(now.x-press.x,now.y-press.y))
        default: break
        }
        needsDisplay = true
    }
    override func mouseUp(with event:NSEvent) {
        if drag == .aim || drag == .bucket {track(to:NSEvent.mouseLocation)}
        endDrag()
        requestFrame()
    }
    func endDrag() {
        let acted = drag
        let point = aim, duration = heldFor
        stopHold()
        switch acted {
        case .bucket:
            if let m = result,game.time >= 0.8 {openMoment(m)}
            else {openBucket()}
        case .aim: cast(to:point,hold:duration)
        case .move: didMove()
        default: break
        }
    }
    override func rightMouseDown(with event:NSEvent) { stopHold(); requestFrame(); showMenu(event) }
    override func scrollWheel(with event:NSEvent) {
        guard !isEngaged,event.momentumPhase.isEmpty else { return }
        let step = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY*0.7 : event.deltaY*10
        if step != 0 { resize(bounds.width+step) }
    }
    override func magnify(with event:NSEvent) { if !isEngaged {resize(bounds.width*(1+event.magnification))} }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.clear.setFill()
        dirtyRect.fill(using:.copy)
        paint()
    }
    func paint() {
        guard let g = NSGraphicsContext.current?.cgContext else { return }
        g.saveGState()
        g.scaleBy(x:bounds.width/300,y:bounds.height/240)
        if mirror { g.translateBy(x:300,y:0); g.scaleBy(x:-1,y:1) }
        NSGraphicsContext.current?.imageInterpolation = .high
        // Leave a barely perceptible input floor even when the backing is switched off.
        fill(bx(5,5,290,230),col(0x777777,0.008),48)
        let amount = min(1,opacity*(1+0.18*hoverAmount))
        if amount > 0 {art(assets.wash[dark ? 1:0],in:bx(0,0,300,240),alpha:amount)}
        drawAtmosphere()
        drawTackle()
        drawWeather()
        if mirror { g.translateBy(x:300,y:0); g.scaleBy(x:-1,y:1) }
        overlays()
        g.restoreGState()
    }
}
