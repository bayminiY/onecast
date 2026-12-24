import AppKit
import Carbon

final class LakePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect:NSRect,to screen:NSScreen?) -> NSRect {frameRect}
    init(_ view:NSView, shadow:Bool = false) {
        super.init(contentRect:view.bounds,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        contentView = view
        level = .floating
        backgroundColor = .clear
        isOpaque = false
        hasShadow = shadow
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isMovable = false
        isRestorable = false
        collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        animationBehavior = .none
    }
}

final class Desk: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var status: NSStatusItem!
    var pond: Pond!
    var sheet: Notebook!
    var lake: LakePanel!
    var diary: LakePanel!
    var timer: Timer?
    var menu = NSMenu()
    var saved = UserDefaults.standard
    var prefs = Options()
    var visuals: DesktopCast!
    var hotkey: EventHotKeyRef?
    var lastTime = 0.0
    var gearLocked = false
    var releasedSince:Double?
    var interval = 0.0
    var top: NSScreen { NSScreen.main ?? NSScreen.screens[0] }
    var current: NSScreen { lake.screen ?? top }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let fm = FileManager.default
        let base = fm.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("OneCast")
        let store = Store(file:base.appendingPathComponent("journal.json"))
        let assets = Artwork(Bundle.main.resourceURL!)
        pond = Pond(art:assets,store:store)
        sheet = Notebook(art:assets,store:store)
        lake = LakePanel(pond)
        diary = LakePanel(sheet,shadow:true)
        visuals = DesktopCast(assets)
        prefs = Options(from:saved)
        resetAreas()
        sheet.updateOptions = { [weak self] value in self?.apply(value) }
        pond.requestFrame = { [weak self] in self?.renderCast() }
        sheet.closeBook = { [weak self] in self?.diary.orderOut(nil) }
        sheet.sendBack = { [weak self] s in
            guard let self else {return}
            pond.lastRelease = (s,pond.elapsed)
        }
        pond.openBucket = { [weak self] in self?.book() }
        pond.openMoment = { [weak self] m in
            guard let self else {return}
            sheet.show(4)
            sheet.memory = m
            placeDiary()
            diary.orderFrontRegardless()
        }
        sheet.lineBusy = { [weak self] in
            guard let p = self?.pond else {return false}
            return p.game.hasLine || p.isEngaged || !p.game.canCast || p.celebrating
        }
        pond.resize = { [weak self] width in self?.setSize(width) }
        pond.showMenu = { [weak self] e in
            guard let self else {return}
            let here = NSMenu()
            menuNeedsUpdate(here)
            NSMenu.popUpContextMenu(here,with:e,for:pond)
        }
        pond.didMove = { [weak self] in self?.arrange(follow:true) }
        pond.refreshJournal = { [weak self] in
            guard let self else {return}
            sheet.page = 0
            sheet.confirming = false
            sheet.needsDisplay = true
        }
        let frame = top.visibleFrame
        let width = prefs.size
        let height = width*0.8
        let placed = saved.object(forKey:"left") != nil
        let x = placed ? saved.double(forKey:"left") : frame.maxX-width-8
        let y = placed ? saved.double(forKey:"bottom") : frame.minY+8
        pond.showTips = store.book.entries.isEmpty
        lake.setFrame(bx(x,y,width,height),display:false)
        apply(prefs)
        arrange()
        status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        let icon = NSImage(systemSymbolName:"fish.fill",accessibilityDescription:"一竿") ?? NSImage(systemSymbolName:"water.waves",accessibilityDescription:"一竿")
        icon?.isTemplate = true
        status.button?.image = icon
        if icon == nil { status.button?.title = "竿" }
        status.button?.toolTip = "一竿 · 点开可隐藏、缩放或查看鱼桶"
        menu.delegate = self
        status.menu = menu
        let center = NSWorkspace.shared.notificationCenter
        for flag in [NSWorkspace.willSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
            center.addObserver(self,selector:#selector(rest),name:flag,object:nil)
        }
        for flag in [NSWorkspace.didWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
            center.addObserver(self,selector:#selector(resume),name:flag,object:nil)
        }
        registerShortcut()
        menuNeedsUpdate(menu)
        lake.orderFrontRegardless()
        start()
    }
    @objc func rest(_ event:Notification) {
        pond.stopHold()
        pond.sounds.silence()
        timer?.invalidate()
        timer = nil
        visuals.hide()
    }
    @objc func resume(_ event:Notification) {
        guard lake.isVisible else {return}
        resetAreas()
        pond.refreshSky()
        start()
        renderCast()
    }
    func registerShortcut() {
        var kind = EventTypeSpec(eventClass:OSType(kEventClassKeyboard), eventKind:UInt32(kEventHotKeyPressed))
        let id = EventHotKeyID(signature:0x5949474E,id:1)
        let handler: EventHandlerUPP = { _,event,data in
            guard let data else { return OSStatus(eventNotHandledErr) }
            Unmanaged<Desk>.fromOpaque(data).takeUnretainedValue().toggleVisible()
            return noErr
        }
        let ok = InstallEventHandler(GetApplicationEventTarget(),handler,1,&kind,Unmanaged.passUnretained(self).toOpaque(),nil)
        if ok == noErr {
            let result = RegisterEventHotKey(UInt32(kVK_ANSI_F),UInt32(controlKey | optionKey),id,GetApplicationEventTarget(),0,&hotkey)
            if result != noErr { hotkey = nil }
        }
    }
    func menuNeedsUpdate(_ menu:NSMenu) {
        menu.removeAllItems()
        func item(_ title:String,_ cmd:Selector?,_ on:Bool = false,_ tag:Int = 0) {
            let m = NSMenuItem(title:title,action:cmd,keyEquivalent:"")
            m.target = self
            m.state = on ? .on:.off
            m.tag = tag
            menu.addItem(m)
        }
        item("今日钓获  \(pond.store.book.countToday()) 尾",nil)
        menu.addItem(.separator())
        item((lake.isVisible ? "隐藏一竿":"显示一竿")+(hotkey != nil ? "     ⌃⌥F":""),#selector(toggleVisible))
        item("鱼桶与图鉴",#selector(book))
        item("个人纪录",#selector(records))
        if pond.game.hasLine {item("收竿，结束这一竿",#selector(cancel))}
        menu.addItem(.separator())
        item("地点与装备…     \(prefs.place.name) · \(prefs.rod.name)",#selector(tackle))
        item("环境与声音…     \(pond.sun.name) · \(pond.sky.name)",#selector(seasons))
        item("设置…",#selector(settings))
        item("深色背景",#selector(toggleDark),prefs.dark)
        item("窗口置顶",#selector(togglePin),prefs.pinned)
        item("鼠标穿透",#selector(pass),prefs.pass)
        item("鱼桶靠左",#selector(flip),pond.mirror)
        let sizes = NSMenuItem(title:"钓台大小  ·  \(Int(lake.frame.width)) 点",action:nil,keyEquivalent:"")
        let options = NSMenu()
        for (v,title) in [(120,"迷你"),(155,"小巧"),(190,"默认"),(260,"舒展"),(360,"最大")] {
            let action = NSMenuItem(title:"\(title)   \(v) × \(v*4/5)",action:#selector(scale(_:)),keyEquivalent:"")
            action.target = self
            action.tag = v
            action.state = abs(lake.frame.width-Double(v)) < 1 ? .on:.off
            options.addItem(action)
        }
        sizes.submenu = options
        menu.addItem(sizes)
        item("移回右下角",#selector(reset))
        menu.addItem(.separator())
        if prefs.hints {
            item("轻点随机投，长按蓄力，拖动选点",nil)
            item("试探时点一下逗鱼，弯竿后再提竿",nil)
            item("大鱼按住收线，竿红时松手",nil)
            item("拖鱼桶移动钓台，滚动缩放",nil)
            menu.addItem(.separator())
        }
        item("退出一竿",#selector(quit))
    }
    func resetAreas() {
        let areas = NSScreen.screens.map(\.visibleFrame)
        if !areas.isEmpty {pond.areas = areas}
        if pond.game.hasLine {pond.target = pond.map.landing(pond.target)}
    }
    func renderCast() {
        if diary.isVisible && sheet.tab == 5 && gearLocked != sheet.lineBusy() {
            gearLocked = sheet.lineBusy()
            sheet.needsDisplay = true
        }
        if lake.isVisible {visuals.render(pond,level:lake.level)}
        else {visuals.hide()}
    }
    func apply(_ value:Options) {
        var next = value
        if sheet.lineBusy() {next.place = prefs.place}
        if !next.place.available(pond.store.book) {next.place = .fresh}
        if !next.pail.available(pond.store.book) {next.pail = .ivory}
        if !next.rod.available(pond.store.book) {next.rod = .bamboo}
        if pond.place != next.place {
            pond.lastRelease = nil
            if pond.game.stage == .landed {pond.game.cancel()}
        }
        pond.place = next.place
        pond.rod = next.rod
        pond.pail = next.pail
        pond.light = next.light
        pond.weather = next.weather
        pond.refreshSky()
        pond.sounds.configure(next.audio,next.volume)
        if prefs.pass != next.pass {pond.sounds.silence()}
        if prefs.pass != next.pass || prefs.mirror != next.mirror {pond.stopHold()}
        prefs = next
        sheet.options = next
        pond.dark = next.dark
        pond.opacity = next.opacity
        pond.mirror = next.mirror
        pond.hints = next.hints
        let level:NSWindow.Level = next.pinned ? .floating:.normal
        if lake.level != level {lake.level = level}
        lake.ignoresMouseEvents = next.pass
        if abs(lake.frame.width-next.size)>0.5 {
            let r = lake.frame, w = next.size
            let h = (w*0.8).rounded()
            lake.setFrame(bx(r.midX-w/2,r.midY-h/2,w,h),display:true)
            arrange(follow:sheet.tab != 3)
        }
        next.save(saved)
        sheet.needsDisplay = true
        pond.needsDisplay = true
        renderCast()
    }
    func change(_ update:(inout Options)->Void) {
        var next = prefs
        update(&next)
        apply(next)
    }
    @objc func cancel() {pond.stopHold();pond.game.cancel();sheet.needsDisplay = true;renderCast()}
    @objc func tackle() {open(5)}
    @objc func seasons() {open(6)}
    @objc func settings() {open(3)}
    @objc func toggleDark() {change{$0.dark.toggle()}}
    @objc func flip() {change{$0.mirror.toggle()}}
    @objc func scale(_ item:NSMenuItem) {setSize(CGFloat(item.tag))}
    @objc func togglePin() {change{$0.pinned.toggle()}}
    @objc func quit() { NSApp.terminate(nil) }
    @objc func pass() {change{$0.pass.toggle()}}
    @objc func reset() {
        let f = top.visibleFrame
        if prefs.pass {pass()}
        lake.setFrameOrigin(Point(x:f.maxX-lake.frame.width-8,y:f.minY+8))
        arrange(follow:true)
        if !lake.isVisible {toggleVisible()}
    }
    @objc func toggleVisible() {
        pond.stopHold()
        pond.sounds.silence()
        if lake.isVisible {
            diary.orderOut(nil)
            visuals.hide()
            lake.orderOut(nil)
            timer?.invalidate()
            timer = nil
        } else {
            arrange()
            lake.orderFrontRegardless()
            renderCast()
            start()
        }
    }
    @objc func book() { open(0) }
    @objc func records() { open(2) }
    func open(_ tab:Int) {
        sheet.water = prefs.place
        if !lake.isVisible {toggleVisible()}
        if diary.isVisible && sheet.tab == tab { diary.orderOut(nil);return }
        sheet.show(tab)
        placeDiary()
        diary.orderFrontRegardless()
    }
    func placeDiary() {
        let frame = current.visibleFrame
        let s = diary.frame.size
        let r = lake.frame
        let x = r.minX-frame.minX >= s.width+10 ? r.minX-s.width-8 : r.maxX+8
        let y = r.midY-s.height*0.5
        diary.setFrameOrigin(Point(x:clamp(x,frame.minX,frame.maxX-s.width),y:clamp(y,frame.minY,frame.maxY-s.height)))
    }
    func arrange(follow:Bool = false) {
        let r = lake.frame
        let frame = current.visibleFrame
        let x = clamp(r.minX,frame.minX,frame.maxX-r.width)
        let y = clamp(r.minY,frame.minY,frame.maxY-r.height)
        lake.setFrameOrigin(Point(x:x,y:y))
        saved.set(x,forKey:"left")
        saved.set(y,forKey:"bottom")
        if follow && diary.isVisible {placeDiary()}
    }
    func setSize(_ w:CGFloat) {
        let width = clamp(w.rounded(),120,360)
        if prefs.size != width {change{$0.size = width}}
    }
    func applicationDidChangeScreenParameters(_ notification: Notification) {
        guard lake != nil, visuals != nil else {return}
        resetAreas()
        arrange(follow:true)
        renderCast()
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        if prefs.pass {pass()}
        if !lake.isVisible {toggleVisible()} else {lake.orderFrontRegardless()}
        return false
    }
    func applicationWillTerminate(_ notification: Notification) {
        pond?.sounds.silence()
        pond?.store.flush()
        if let key = hotkey {UnregisterEventHotKey(key)}
    }
    func start() {
        lastTime = ProcessInfo.processInfo.systemUptime
        schedule(1.0/24)
    }
    func schedule(_ step:Double) {
        interval = step
        timer?.invalidate()
        let t = Timer(timeInterval:step,target:self,selector:#selector(tick),userInfo:nil,repeats:true)
        t.tolerance = step*0.09
        RunLoop.main.add(t,forMode:.common)
        timer = t
    }
    @objc func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = min(0.18,now-lastTime)
        lastTime = now
        let p = pond.local(pond.convert(lake.mouseLocationOutsideOfEventStream,from:nil))
        let inside = bx(0,0,300,240).contains(p)
        if !pond.isEngaged {
            releasedSince = nil
            pond.hover = inside && !prefs.pass && pond.accepts(p) ? p : nil
        } else if NSEvent.pressedMouseButtons & 1 == 0 {
            // AppKit may already have queued a normal mouseUp for this press.
            // Release tension immediately but do not swallow a fast click.
            pond.game.holding = false
            if let since = releasedSince {
                if now-since > 0.22 {
                    let moved = pond.drag == .move
                    pond.stopHold()
                    if moved {arrange(follow:true)}
                    renderCast()
                    releasedSince = nil
                }
            } else {releasedSince = now}
        } else {releasedSince = nil}
        let action = pond.game.stage
        let moving = pond.isEngaged || action == .flying || (action == .fight && pond.game.tension>0) || action == .nibble ||
            (action == .landed && pond.game.time < 2.7) || (action == .hooked && pond.game.time < 4) || pond.lastRelease != nil
        let step = moving ? 1.0/36 : (inside || action == .waiting ? 1.0/18 : 1.0/9)
        if abs(step-interval) > 0.001 {schedule(step)}
        if !lake.occlusionState.contains(.visible) && !pond.game.active && !pond.isEngaged && pond.lastRelease == nil {return}
        pond.update(dt)
        renderCast()
    }
}

#if SELFTEST
let base = URL(fileURLWithPath:CommandLine.arguments.last!,isDirectory:true)
runTests(base)
#else
let app = NSApplication.shared
let desk = Desk()
app.setActivationPolicy(.accessory)
app.delegate = desk
app.run()

#endif
