import AppKit
import ImageIO

func capture(_ view:NSView,_ url:URL, scale:Int=2) {
    let w = Int(view.bounds.width), h = Int(view.bounds.height)
    let canvas = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w*scale,pixelsHigh:h*scale,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    let ctx = NSGraphicsContext(bitmapImageRep:canvas)!
    let g = ctx.cgContext
    NSGraphicsContext.saveGraphicsState()
    g.translateBy(x:0,y:CGFloat(h*scale))
    g.scaleBy(x:CGFloat(scale),y:-CGFloat(scale))
    NSGraphicsContext.current = NSGraphicsContext(cgContext:g,flipped:true)
    view.draw(view.bounds)
    ctx.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    try! canvas.representation(using:.png,properties:[:])!.write(to:url)
}

func runTests(_ url:URL) {
    let store = Store(file:url.appendingPathComponent("journal.json"))
    let art = Artwork(Bundle.main.resourceURL!)
    let pond = Pond(art:art,store:store), pane = Notebook(art:art,store:store)
    func save(_ view:NSView,_ name:String) {capture(view,url.appendingPathComponent(name+".png"))}
    func tap(_ view:NSView,_ x:CGFloat,_ y:CGFloat) {
        let p = Point(x:x,y:y)
        if view === pond {pond.begin(pond.local(p));pond.endDrag()}
        else {pane.click(p,p)}
    }
    func size(_ n:CGFloat) {
        let w = clamp(n,120,360)
        pond.frame = bx(0,0,w,w*0.8)
    }
    func frame(_ count:Int) {for _ in 0..<count {pond.update(1.0/30)}}
    let now = Date()
    func fish(_ s:Species,_ n:Int) -> Catch { Catch(species:s,mm:n,grams:s.weight(at:n,condition:1),when:now) }
    precondition(!store.blocked && store.book.entries.isEmpty)
    size(300)
    precondition(pond.bounds.width == 300)
    pond.showTips = false
    pond.koiRoll = {1}
    save(pond,"rest")

    save(pane,"blank")
    precondition(pond.accepts(.init(x:120,y:83)))
    precondition(!pond.accepts(.init(x:0,y:0)))
    tap(pond,95,71)
    precondition(pond.game.stage == .flying)
    frame(29)
    precondition(pond.game.stage == .waiting)
    tap(pond,59,93)
    precondition(pond.game.stage == .waiting && pond.game.tease != nil)
    pond.game.cancel()
    precondition(store.book.entries.isEmpty)
    let small = fish(.bitterling,60)
    pond.target = pond.map.landing(Point(x:455,y:373))
    pond.game.cast(fish:small,seconds:2,fight:false)
    frame(30)
    save(pond,"waiting")
    frame(68)
    precondition(pond.game.stage == .nibble)
    frame(70)
    precondition(pond.game.stage == .hooked)
    save(pond,"hook")
    precondition(pond.scene()?.lineAlpha == 1)
    pond.update(7200)
    precondition(pond.game.stage == .hooked)
    tap(pond,126,117)
    precondition(pond.scene()?.progress == 0)
    frame(10)
    precondition(pond.scene()!.progress > 0)
    frame(25)
    precondition(store.book.entries.count == 1)
    precondition(store.book.held.count == 1)
    precondition(store.book.standing(small) == "重量第 1  ·  长度第 1")
    save(pond,"first")
    pond.dark = true
    save(pond,"night-result")
    pond.dark = false
    frame(155)
    precondition(pond.game.stage == .idle)
    pond.game.cast(fish:fish(.grass,680),seconds:1,fight:true)
    frame(110)
    tap(pond,99,91)
    precondition(pond.game.stage == .fight)
    pond.game.pull()
    frame(35)
    save(pond,"tension")
    let progress = pond.game.line
    pond.stopHold()
    pond.update(250)
    precondition(pond.game.line == progress && pond.game.tension == 0)
    pond.game.pull()
    frame(98)
    precondition(pond.game.stage == .lost)
    precondition(store.book.entries.count == 1)
    pond.game.cast(fish:fish(.carp,550),seconds:1,fight:true)
    frame(121)
    for _ in 0..<12 where pond.game.stage != .landed {
        pond.strike()
        frame(26)
        pond.stopHold()
        frame(23)
    }
    precondition(pond.game.stage == .landed)
    precondition(!store.dirty && store.book.entries.count == 2)
    let cat = fish(.catfish,610)
    store.change { j in
        j.add(fish(.crucian,242))
        j.add(cat)
        j.add(fish(.grass,436))
        j.add(fish(.snakehead,460))
    }
    precondition(store.book.best(.weight).first!.species == .carp)
    precondition(store.book.best(.length).first!.id == cat.id)
    precondition(store.book.discovered.count == 6)
    precondition(store.book.standing(cat) == "重量第 2  ·  长度第 1")
    save(pane,"pail")
    tap(pane,180,76)
    precondition(pane.tab == 1)
    save(pane,"album")
    tap(pane,68,287)
    precondition(pane.detail == .bitterling)
    save(pane,"detail")
    tap(pane,265,75)
    precondition(pane.tab == 2)
    save(pane,"weight")
    tap(pane,311,121)
    precondition(pane.mode == .length)
    save(pane,"length")
    tap(pane,317,482)
    precondition(pane.page == 1)
    save(pane,"second")
    tap(pane,64,75)
    save(pane,"pail")
    tap(pane,324,173)
    precondition(store.book.held.count == 5)
    save(pane,"less")
    tap(pane,295,119)
    save(pane,"confirm")
    tap(pane,250,289)
    precondition(store.book.held.isEmpty && store.book.entries.count == 6)
    let reload = Store(file:store.file)
    precondition(!reload.dirty && !reload.blocked)
    precondition(reload.book.countToday() == 6)
    precondition(reload.book.countToday(now.addingTimeInterval(172800)) == 0)
    precondition(reload.book.held.isEmpty && reload.book.discovered.count == 6)
    precondition(reload.book.best(.weight).first!.species == .carp)
    precondition(reload.book.best(.length).first!.id == cat.id)
    precondition(reload.book.returning(.catfish,now:now).isEmpty)
    precondition(reload.book.returning(.catfish,now:now.addingTimeInterval(1200)).count == 1)
    var twin = cat
    twin.id = UUID()
    twin.when = now.addingTimeInterval(1800)
    store.change{$0.add(twin)}
    precondition(store.book.returning(.catfish,now:now.addingTimeInterval(3600)).isEmpty)
    precondition(store.book.best(.length).first!.id == cat.id)
    store.change{ j in
        for i in 0..<6 {j.add(fish(.grass,380+i))}
    }
    let tiny = fish(.bitterling,43)
    pond.game.cancel()
    pond.game.cast(fish:tiny,seconds:1,fight:false)
    frame(110)
    pond.strike()
    frame(33)
    precondition(store.book.standing(tiny) == "重量第 14  ·  长度第 14")
    precondition(store.book.best(.length).count == 10 && !store.book.best(.length).contains(where:{$0.id==tiny.id}))
    save(pond,"small")
    pane.show(2)
    save(pane,"outside")
    size(115)
    precondition(pond.bounds.width == 120)
    save(pond,"mini")
    size(595)
    precondition(pond.bounds.width == 360)
    pond.mirror = true
    save(pond,"mirror")
    pond.game.cancel()
    pond.press = Point(x:182,y:130)
    pond.begin(Point(x:88,y:53))
    precondition(pond.drag == .aim)
    pond.track(to:Point(x:1100,y:781))
    precondition(pond.scene()?.center == Point(x:1100,y:781))
    pond.endDrag()
    precondition(pond.game.stage == .flying && pond.target == Point(x:1100,y:781))
    frame(78)
    precondition(pond.scene()?.lineAlpha == 0)
    pond.hover = Point(x:166,y:166)
    frame(2)
    precondition(pond.scene()!.lineAlpha > 0.1)
    let before = pond.target
    pond.frame = bx(103,385,190,152)
    pond.mirror = false
    precondition(pond.target == before && pond.scene()?.center == before)
    pond.areas.append(bx(-1240,-230,1240,980))
    let extra = Point(x:-1133,y:-105)
    precondition(pond.map.landing(extra) == extra)
    precondition(pond.map.landing(Point(x:-3900,y:-280)) == Point(x:-1232,y:-215))
    for m in [true,false] {
        pond.mirror = m
        precondition(pond.map.local(pond.map.global(pond.rim)).distance(pond.rim)<0.001)
        precondition(pond.map.depth(at:extra)>pond.map.depth(at:pond.map.global(pond.rim)))
    }
    pond.update(3.1)
    precondition(pond.wireReveal == 0)
    pond.game.cancel()
    precondition(pond.scene() == nil)
    var openCount = 0
    pond.openBucket = {openCount += 1}
    pond.begin(Point(x:262,y:145))
    pond.endDrag()
    pond.begin(Point(x:220,y:145))
    pond.track(to:Point(x:445,y:763))
    precondition(pond.drag == .move)
    pond.endDrag()
    precondition(openCount == 1)
    pane.show(3)
    var updated = Options()
    pane.updateOptions = { updated = $0 }
    save(pane,"settings")
    tap(pane,248,96)
    precondition(updated.dark)
    pane.slider = 1
    pane.setSlider(at:Point(x:186,y:190))
    pane.slider = 2
    pane.setSlider(at:Point(x:344,y:249))
    pane.slider = 0
    precondition(updated.opacity == 0.5 && updated.size == 360)
    save(pane,"night-settings")
    tap(pane,322,405)
    precondition(updated.pass)
    let domain = "local.onecast.tests."+UUID().uuidString
    let prefs = UserDefaults(suiteName:domain)!
    updated.save(prefs)
    let restored = Options(from:prefs)
    precondition(restored.dark && !restored.pass && restored.size == 360 && restored.opacity == 0.5)
    prefs.removePersistentDomain(forName:domain)
    tap(pane,224,476)
    precondition(!updated.dark && !updated.pass && updated.size == 190)
    for wash in art.wash {
        let pixels = wash.dataProvider!.data!
        let bytes = CFDataGetBytePtr(pixels)!
        func alpha(_ x:Int,_ y:Int) -> UInt8 { bytes[y*wash.bytesPerRow+x*4+3] }
        precondition(alpha(0,240)==0 && alpha(0,0)==0 && alpha(300,240)==255)
        precondition(alpha(30,240)<alpha(55,240) && alpha(55,240)<alpha(85,240))
    }
    save(DesktopPreview(assets:art,store:store),"preview")
    let bad = url.appendingPathComponent("damaged.json")
    try! Data("incomplete".utf8).write(to:bad)
    let corrupt = Store(file:bad)
    corrupt.change{$0.add(tiny)}
    let bytes = try! Data(contentsOf:bad)
    precondition(corrupt.blocked && bytes == Data("incomplete".utf8))
    runExpansionTests(url,art)
    runNewTests(url,art)
    for s in Species.allCases {
        var last = 0
        for n in 0...1000 {
            let mm = s.sampleSize(Double(n)/1000)
            let w = s.weight(at:mm,condition:1)
            precondition((s.sizes.low...s.sizes.high).contains(mm) && w >= max(1,last))
            last = w
        }
    }
    try! Data("passed".utf8).write(to:url.appendingPathComponent("OK"))
}

class DesktopPreview:NSView {
    let pond:Pond
    init(assets:Artwork,store:Store) {
        pond = Pond(art:assets,store:store)
        super.init(frame:bx(0,0,820,262))
        pond.showTips = false
    }
    required init?(coder:NSCoder) {fatalError()}
    override var isFlipped:Bool {true}
    override func draw(_ dirtyRect:NSRect) {
        let g = NSGraphicsContext.current!.cgContext
        let area = bx(0,0,410,262)
        for i in 0...1 {
            let dark = i == 1
            g.saveGState()
            g.translateBy(x:area.width*CGFloat(i),y:0)
            g.clip(to:area)
            let bg = dark ? [0x4f6477,0x304956] : [0xcddfda,0x94b5b8]
            let gradient = CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:bg.map{col($0).cgColor} as CFArray,locations:[0,1])!
            g.drawLinearGradient(gradient,start:.zero,end:Point(x:395,y:262),options:[.drawsAfterEndLocation])
            let ink = dark ? col(0xeef6f4,0.10):col(0xf9ffff,0.24)
            for n in 0...17 {
                let p = CGFloat(n*24)+13
                path(Point(x:p,y:0),Point(x:p,y:262),ink,0.65)
                path(Point(x:0,y:p),Point(x:410,y:p),ink,0.65)
            }
            pond.areas = [area]
            pond.frame = dark ? bx(186,24,200,160) : bx(105,51,200,160)
            pond.place = dark ? .sea:.fresh
            pond.rod = dark ? .ink:.green
            pond.dark = dark
            pond.game.cancel()
            if dark {
                pond.target = Point(x:60,y:197)
                pond.game.cast(fish:Catch(species:.scad,mm:183,grams:55),seconds:7,fight:false)
                pond.update(0.95)
                pond.update(0.3)
            }
            g.saveGState()
            g.translateBy(x:pond.frame.minX,y:area.maxY-pond.frame.maxY)
            pond.paint()
            g.restoreGState()
            if let f = pond.scene() {
                f.wire(in:area)
                f.sprite(pond.assets,at:f.point(f.center,in:area))
            }
            g.restoreGState()
        }
    }
}

func runExpansionTests(_ url:URL,_ art:Artwork) {
    func save(_ view:NSView,_ name:String){capture(view,url.appendingPathComponent(name+".png"))}
    let oldURL = url.appendingPathComponent("legacy.json")
    var legacy = Journal()
    let dt = Date().addingTimeInterval(-4000)
    for s in Species.allCases.prefix(6) {
        let mm = s.sizes.high
        legacy.add(Catch(species:s,mm:mm,grams:s.weight(at:mm,condition:1),when:dt))
    }
    legacy.release(at:dt)
    let data = try! JSONEncoder().encode(["entries":legacy.entries])
    try! data.write(to:oldURL)
    let store = Store(file:oldURL)
    let v = Notebook(art:art,store:store)
    func tap(_ x:CGFloat,_ y:CGFloat){let p = Point(x:x,y:y);v.click(p,p)}
    precondition(!store.blocked && store.book.discovered.count == 6)
    precondition(store.book.moments.isEmpty && store.book.held.isEmpty)
    precondition(Rod.ink.available(store.book) && Rod.green.available(store.book))
    precondition(!Rod.ink.available(Journal()) && !Rod.green.available(Journal()))
    v.show(5)
    save(v,"gear")
    tap(192,161)
    tap(156,329)
    precondition(v.options.place == .sea && v.options.rod == .green)
    v.lineBusy = {true}
    save(v,"gearbusy")
    tap(70,148)
    precondition(v.options.place == .sea)
    let domain = "local.onecast.test."+UUID().uuidString
    let defaults = UserDefaults(suiteName:domain)!
    defer { defaults.removePersistentDomain(forName:domain) }
    v.options.save(defaults)
    let back = Options(from:defaults)
    precondition(back.place == .sea && back.rod == .green)
    let fresh = store.book
    precondition(fresh.find(roll:0) == nil)
    precondition(art.fishes.count == 25 && art.shadows.count == 25)
    for h in Habitat.allCases {
        var seen = Set<Species>()
        for d in [0.1,0.50,0.86] {
            for prob in [0.0,0.25,0.9] {
                for n in 0..<200 {
                    let s = Fishery.select(depth:d,habitat:h,book:Journal(),roll:prob,pick:Double(n)/200)
                    seen.insert(s)
                    precondition(s.habitat == h)
                    if d>0.68 { precondition(s != .bitterling && s != .whiting) }
                }
            }
        }
        precondition(seen == Set(h.species))
    }
    precondition(Fishery.rareChance(40)>Fishery.rareChance(19))
    var busy = Journal()
    let t = Catch(species:.carp,mm:338,grams:528)
    for _ in 0..<25 {busy.add(t)}
    precondition(Fishery.select(depth:0.5,habitat:.fresh,book:busy,roll:0.18).profile.rarity == .rare)
    precondition(Fishery.select(depth:0.5,habitat:.sea,book:busy,roll:0.18).profile.rarity != .rare)
    precondition(Fishery.select(depth:0.95,habitat:.fresh,book:Journal(),roll:0.08) == .mandarin)
    precondition(Fishery.select(depth:0.15,habitat:.fresh,book:Journal(),roll:0.08) != .mandarin)
    let p = Pond(art:art,store:store)
    p.frame = bx(0,0,300,240)
    p.place = .sea
    p.rod = .green
    p.showTips = false
    p.koiRoll = {0}
    save(p,"reef")
    p.elapsed = 48; p.place = .fresh;save(p,"visit");p.place = .sea
    func pull(_ fish:Catch?,_ kind:Surprise? = nil) {
        p.game.cancel()
        p.game.cast(fish:fish,seconds:0.1,fight:false,find:kind)
        p.update(1);p.update(1);p.update(2)
        p.strike()
        precondition(p.game.stage == .landed)
        p.update(1.1)
        precondition(!store.dirty)
    }
    for s in Species.allCases.dropFirst(6) {
        p.place = s.habitat
        let n = s.sizes.typical
        pull(Catch(species:s,mm:n,grams:s.weight(at:n,condition:1)))
    }
    precondition(store.book.moments.count == 10 && store.book.discovered.count == 25)
    precondition(try! Data(contentsOf:oldURL.appendingPathExtension("before-0.3")) == data)
    pull(Catch(species:.scad,mm:150,grams:32))
    precondition(store.book.find(roll:0.99) == .bottle)
    let count = store.book.entries.count
    pull(nil,.bottle)
    precondition(store.book.entries.count == count && store.book.find(roll:0) == nil)
    precondition(store.book.moments.last?.kind == .bottle)
    save(p,"bottle")
    var opened = false
    p.openMoment = {m in opened = true; v.show(4); v.memory = m}
    p.begin(Point(x:220,y:142)); p.endDrag()
    precondition(opened)
    save(v,"letter")
    tap(47,119)
    save(v,"log")
    tap(134,77)
    precondition(v.tab == 1)
    save(v,"ocean")
    tap(160,116)
    precondition(v.water == .fresh)
    save(v,"lake")
    var letters = Journal()
    precondition(Letters.all.count == 24)
    for _ in Letters.all {_ = letters.discover(.bottle,at:.fresh)}
    precondition(Set(letters.moments.map(\.note)).count == Letters.all.count)
    for kind in [Surprise.boot,.leaf,.branch,.key,.coin,.boot] {pull(nil,kind)}
    precondition(store.book.moments.last!.title != nil)
    p.place = .fresh
    let f = fresh.entries.first!
    let again = Catch(fishID:f.fishID,species:f.species,mm:f.mm+12,grams:f.grams+8,reunion:true)
    p.koiRoll = {1}
    pull(again)
    precondition(p.moment?.kind == .friend && p.moment!.note.contains("1.2 cm"))
    p.update(1.8)
    save(p,"reunion")
    p.koiRoll = {0}
    pull(Catch(species:.carp,mm:310,grams:395))
    precondition(p.celebrating && p.scene() != nil)
    p.update(0.5)
    let sprite = FloatView(art)
    sprite.state = p.scene()
    save(sprite,"koi")
    p.update(1.2)
    save(p,"luck")
    precondition(store.book.entries.count == count+2)
    let reloaded = Store(file:oldURL)
    precondition(!reloaded.blocked && reloaded.book.moments.count == store.book.moments.count)
    precondition(reloaded.book.moments.last?.kind == .koi)
    precondition(reloaded.book.moments[2].note == store.book.moments[2].note)
    let other = Store(file:oldURL)
    reloaded.change{$0.release()}
    other.change{$0.add(f)}
    precondition(other.blocked && Store(file:oldURL).book.held.isEmpty)
}

class EditionView:NSView {
    let p:Pond
    init(_ art:Artwork,_ store:Store) {
        p = Pond(art:art,store:store)
        super.init(frame:bx(0,0,900,374))
        p.showTips = false; p.frame = bx(0,0,270,216)
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ dirtyRect:NSRect) {
        fill(bounds,col(0xf8f5ed))
        if let icons = CGImageSourceCreateWithURL(Bundle.main.resourceURL!.appendingPathComponent("Float.icns") as CFURL,nil),
           let icon = (0..<CGImageSourceGetCount(icons)).compactMap({CGImageSourceCreateImageAtIndex(icons,$0,nil)}).max(by:{$0.width<$1.width}) {
            precondition(icon.width >= 512)
            NSGraphicsContext.current?.imageInterpolation = .high
            art(icon,in:bx(24,17,51,51))
        }
        text("一竿",bx(88,18,74,44),28,col(0x1d314b),.semibold,.left,serif:true)
        text("桌面钓鱼   /   0.4.0",bx(165,23,200,36),13,col(0x5a6b80),.medium)
        text("把桌面当作水面",bx(630,27,238,26),15,col(0x68564d),.regular,.right,serif:true)
        let g = NSGraphicsContext.current!.cgContext
        for i in 0..<3 {
            let x = 24+CGFloat(i)*288
            p.place = Habitat.allCases[i]
            p.rod = [Rod.bamboo,.ink,.star][i]
            p.pail = [Pail.camellia,.mist,.oak][i]
            p.sun = [Daylight.dawn,.day,.night][i]
            p.sky = [Weather.wind,.rain,.snow][i]
            p.snow = i == 2 ? 1:0
            p.elapsed = 3.1
            p.dark = i==2
            fill(bx(x,86,276,218),col([0xf1dfc7,0xc4d8e5,0x283954][i]),17)
            g.saveGState()
            g.translateBy(x:x+3,y:86)
            p.paint()
            g.restoreGState()
            text(p.place.name,bx(x+4,314,83,37),19,col(0x233248),.semibold,.left,serif:true)
            text(p.sun.name+" · "+p.sky.name+"  /  "+p.pail.name+"桶",bx(x+70,314,202,37),13,col(0x5e6572),.medium,.right)
        }
    }
}

func runNewTests(_ folder:URL,_ art:Artwork) {
    precondition(Daylight.auto.resolve(6) == .dawn && Daylight.auto.resolve(21).lamp)
    precondition(!Daylight.day.resolve(22).lamp && Weather.rain.resolve(Date()) == .rain)
    precondition(!Options().audio)
    precondition(Fishing.load(for:100,tutorial:false) == .light)
    precondition(Fishing.load(for:101,tutorial:false) == .medium)
    precondition(Fishing.load(for:600,tutorial:false) == .medium)
    precondition(Fishing.load(for:601,tutorial:false) == .heavy)
    precondition(Fishing.load(for:1200,tutorial:true) == .light)
    precondition(CastingMap.zone(0.24,roll:0.34) == 0 && CastingMap.zone(0.24,roll:0.35) == 1)
    precondition(CastingMap.zone(0.1,roll:0.75) == 2 && CastingMap.zone(0.25,roll:0.99) == 0)
    for panel in [bx(1245,5,190,152),bx(625,374,190,152)] {
        let m = CastingMap(panel:panel,screens:[bx(0,0,1440,900)],mirror:false)
        for _ in 0..<80 {
            for (z,hold) in [0.35,0.8,1.4].enumerated() {
                let p = m.randomDrop(hold:hold), d = m.depth(at:p)
                precondition(m.home.contains(p) && !panel.contains(p))
                precondition(z == (d<0.36 ? 0:d<0.68 ? 1:2))
            }
        }
    }
    let fish = Catch(species:.rainbow,mm:300,grams:320)
    func hook(_ load:Fishing.Pull = .medium)->Fishing {
        var g = Fishing()
        g.cast(fish:fish,seconds:6,fight:load == .heavy,medium:load == .medium)
        g.advance(0.91);g.advance(6.01);g.advance(1.61)
        precondition(g.stage == .hooked)
        return g
    }
    for (roll,expected) in [(0.1,6.0),(0.55,4.5),(0.95,7.0)] {
        var g = Fishing()
        g.cast(fish:fish,seconds:6,fight:false)
        g.advance(0.95);g.pull(roll:roll);g.pull()
        precondition(g.displacement == 8 && g.wait == expected)
        for _ in 0..<3 {g.advance(2.01);g.pull(roll:0.95)}
        precondition(g.displacement == 24 && g.opponent?.id == fish.id && g.wait == expected)
    }
    for pause in [0.9,1.1,7200.0] {
        var g = hook()
        g.advance(pause);g.pull();g.holding = false
        precondition(g.perfect == (pause<1))
        let l = g.line
        g.advance(7200);precondition(g.line == l && g.stage == .fight)
        g.pull();g.holding = false
        if pause>1 {precondition(g.stage == .fight);g.pull()}
        precondition(g.stage == .landed)
        var continuous = hook()
        continuous.advance(pause);continuous.pull()
        continuous.advance(pause<1 ? 0.79:1.39)
        precondition(continuous.stage == .fight)
        continuous.advance(0.02)
        precondition(continuous.stage == .landed)
    }
    var heavy = hook(.heavy)
    heavy.pull(); heavy.advance(0.2); heavy.holding = false
    let saved = heavy.line
    heavy.advance(7200)
    precondition(heavy.line == saved && heavy.tension == 0 && heavy.stage == .fight)
    let file = folder.appendingPathComponent("version3.json")
    var old = Journal()
    _ = old.discover(.key,at:.fresh)
    for _ in 0..<30 {old.add(fish)}
    old.release()
    let oldData = try! JSONEncoder().encode(old)
    try! oldData.write(to:file)
    let store = Store(file:file)
    capture(EditionView(art,store),folder.appendingPathComponent("edition.png"))
    precondition(Habitat.stream.available(store.book) && Pail.mist.available(store.book))
    precondition(!Pail.camellia.available(store.book))
    store.change{_ = $0.discover(.chest,at:.stream)}
    precondition(try! Data(contentsOf:file.appendingPathExtension("before-0.4")) == oldData)
    precondition(store.book.moments.last?.kind == .treasure && Rod.star.available(store.book))
    store.change{_ = $0.discover(.chest,at:.sea)}
    precondition(Store(file:file).book.moments.filter{$0.kind == .treasure}.count == 1)
    var reverse = Journal()
    _ = reverse.discover(.bottle,at:.fresh)
    _ = reverse.discover(.chest,at:.sea)
    _ = reverse.land(Catch(species:.scad,mm:152,grams:40,when:Date().addingTimeInterval(1)),koiRoll:1)
    precondition(reverse.find(roll:0.005,choice:50) == .key)
    precondition(!Rod.star.available(reverse))
    _ = reverse.discover(.key,at:.stream)
    precondition(Rod.star.available(reverse))
    for s in [Species.carp,.grass,.crucian,.whiting,.scad,.blackBream] {
        reverse.add(Catch(species:s,mm:200,grams:90))
    }
    precondition(Habitat.stream.available(reverse))
    let n = Notebook(art:art,store:store)
    n.show(5); n.pails = true
    capture(n,folder.appendingPathComponent("pails.png"))
    n.click(.init(x:308,y:144),.init(x:308,y:144))
    n.click(.init(x:108,y:328),.init(x:108,y:328))
    precondition(n.options.place == .stream && n.options.pail == .mist)
    n.show(6)
    capture(n,folder.appendingPathComponent("weather.png"))
    n.click(.init(x:268,y:199),.init(x:268,y:199))
    n.click(.init(x:321,y:270),.init(x:321,y:270))
    precondition(n.options.light == .night && n.options.weather == .snow)
    let domain = "local.onecast.test."+UUID().uuidString
    let defaults = UserDefaults(suiteName:domain)!
    n.options.save(defaults)
    let options = Options(from:defaults)
    precondition(options.light == .night && options.weather == .snow && options.pail == .mist && options.place == .stream)
    defaults.removePersistentDomain(forName:domain)
    let p = Pond(art:art,store:store)
    p.press = Point(x:100,y:100)
    p.begin(.init(x:68,y:63));p.update(2.8)
    precondition(p.flex == 1)
    p.track(to:.init(x:104,y:100));precondition(p.aim == nil)
    p.track(to:.init(x:105,y:100));precondition(p.aim != nil)
    p.stopHold();precondition(p.aim == nil && p.game.stage == .idle)
    p.game.cast(fish:fish,seconds:0.1,fight:false,medium:true)
    p.update(1);p.update(0.2);p.update(1.5)
    p.begin(.init(x:66,y:92));p.update(3);p.endDrag()
    precondition(p.game.stage == .hooked)
    p.begin(.init(x:66,y:92));p.endDrag()
    precondition(p.game.stage == .fight && !p.game.holding)
    p.begin(.init(x:66,y:92));p.endDrag()
    p.update(1);p.update(0.2)
    precondition(store.book.entries.count == 31)
}
