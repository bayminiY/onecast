import AppKit

struct Options {
    var place = Habitat.fresh
    var rod = Rod.bamboo
    var light = Daylight.auto
    var weather = Weather.auto
    var pail = Pail.ivory
    var audio = false, volume = 0.32
    var dark = false
    var opacity:CGFloat = 0.8
    var size:CGFloat = 190
    var pinned = true
    var mirror = false
    var pass = false
    var hints = true

    init() {}
    init(from d:UserDefaults) {
        place = Habitat(rawValue:d.string(forKey:"place") ?? "") ?? .fresh
        rod = Rod(rawValue:d.integer(forKey:"rod")) ?? .bamboo
        light = Daylight(rawValue:d.integer(forKey:"light")) ?? .auto
        weather = Weather(rawValue:d.integer(forKey:"weather")) ?? .auto
        pail = Pail(rawValue:d.integer(forKey:"pail")) ?? .ivory
        audio = d.bool(forKey:"audio")
        if d.object(forKey:"volume") != nil {volume = clamp(d.double(forKey:"volume"),0,1)}
        dark = d.bool(forKey:"dark")
        if d.object(forKey:"tint") != nil {opacity = clamp(d.double(forKey:"tint"),0,1)}
        if d.object(forKey:"stationSize") != nil {size = clamp(d.double(forKey:"stationSize"),120,360)}
        pinned = !d.bool(forKey:"unpinned")
        mirror = d.bool(forKey:"mirror")
        hints = !d.bool(forKey:"muteHints")
    }
    func save(_ d:UserDefaults) {
        d.set(place.rawValue,forKey:"place")
        d.set(rod.rawValue,forKey:"rod")
        d.set(light.rawValue,forKey:"light")
        d.set(weather.rawValue,forKey:"weather")
        d.set(pail.rawValue,forKey:"pail")
        d.set(audio,forKey:"audio")
        d.set(volume,forKey:"volume")
        d.set(dark,forKey:"dark")
        d.set(opacity,forKey:"tint")
        d.set(size,forKey:"stationSize")
        d.set(!pinned,forKey:"unpinned")
        d.set(mirror,forKey:"mirror")
        d.set(!hints,forKey:"muteHints")
        // Full click-through is deliberately reset when opening the app.
    }
}

extension Notebook {
    func select(_ change:(inout Options)->Void) {
        change(&options)
        updateOptions(options)
        needsDisplay = true
    }
    func setSlider(at p:Point) {
        let t = clamp((p.x-28)/316,0,1)
        if slider == 3 {select{$0.volume = (t*100).rounded()/100}}
        if slider == 1 {select{$0.opacity = (t*100).rounded()/100}}
        if slider == 2 {select{$0.size = (120+t*240).rounded()}}
    }
    func settings() {
        text("钓台设置",bx(22,12,170,32),21,ink,.semibold,.left,serif:true)
        button("完成",bx(285,12,65,29),primary:true){$0.closeBook()}
        button("地点与装备 ›",bx(154,12,116,29)){$0.show(5)}
        let scope = bx(21,54,330,87)
        fill(scope,col(0xe8efe9),12)
        for i in 0..<2 {
            let r = bx(25+CGFloat(i)*164,58,158,79)
            let chosen = options.dark == (i==1)
            if chosen {fill(r,jade,10)}
            let swatch = r.insetBy(dx:2,dy:2)
            fill(swatch,i==0 ? col(0xf8f4e8):col(0x223848),9)
            let txt = i==0 ? ink:paper
            let x = r.minX
            text(i == 0 ? "浅色":"深色",bx(x+14,72,61,25),15,txt,.semibold)
            let q = bx(x+16,103,14,14)
            oval(q,txt,outline:1)
            if chosen {oval(q.insetBy(dx:3,dy:3),txt)}
            art(assets.station(options.place),in:bx(x+60,69,95,64))
            path(Point(x:x+104,y:115),Point(x:x+67,y:69),col(0x2f2119),2.5)
            path(Point(x:x+104,y:115),Point(x:x+67,y:69),col(options.rod.grip),1.3)
            path(Point(x:x+67,y:69),Point(x:x+67,y:87),txt,0.75)
            oval(bx(x+65,86,4,10),col(0xeb603c))
            action(r){v in v.select{$0.dark = i==1}}
        }
        func rail(_ name:String,_ value:String,_ fraction:CGFloat,_ y:CGFloat) {
            text(name,bx(23,y,184,24),13.5,ink,.medium)
            text(value,bx(211,y,136,24),12.5,muted,.medium,.right)
            fill(bx(28,y+36,316,4),col(0xd7e4de),2)
            fill(bx(28,y+36,316*fraction,4),jade,2)
            oval(bx(20+316*fraction,y+30,16,16),jade)
            oval(bx(23+316*fraction,y+33,10,10),paper)
        }
        rail("背景不透明度","\(Int((options.opacity*100).rounded()))%",options.opacity,152)
        rail("钓台尺寸","\(Int(options.size)) × \(Int((options.size*0.8).rounded()))",(options.size-120)/240,211)
        fill(bx(22,271,328,1),col(0xdfe6dd))
        let rows = [("窗口置顶",options.pinned),("鱼桶靠左",options.mirror),("操作提示",options.hints),("鼠标穿透",options.pass)]
        for (i,row) in rows.enumerated() {
            let y = CGFloat(278+36*i)
            text(row.0,bx(23,y,230,34),13,ink,.medium)
            fill(bx(310,y+7,38,21),row.1 ? jade:col(0xb1c1be),10.5)
            oval(bx(row.1 ? 329:312,y+9,17,17),paper)
            action(bx(19,y,333,34)){v in v.select { opt in
                switch i {
                case 0: opt.pinned.toggle()
                case 1: opt.mirror.toggle()
                case 2: opt.hints.toggle()
                default: opt.pass.toggle()
                }
            }}
        }
        text(options.pass ? "穿透已开启，可从菜单栏小鱼图标恢复" : "背景边缘渐隐，钓具始终清晰",bx(15,431,342,22),12,muted,.regular,.center)
        button("环境与声音 ›",bx(23,462,149,29)){$0.show(6)}
        button("恢复默认设置",bx(196,462,149,29)){ v in v.select { o in let p = o.place, r = o.rod, b = o.pail; o = Options(); o.place = p; o.rod = r; o.pail = b } }
    }

    func seasons() {
        text("环境与声音",bx(22,12,165,32),21,ink,.semibold,.left,serif:true)
        button("钓台设置",bx(183,12,90,29)){$0.show(3)}
        button("完成",bx(285,12,65,29),primary:true){$0.closeBook()}
        let sun = options.light.resolve(Calendar.current.component(.hour,from:Date()))
        let sky = options.weather.resolve(Date())
        let palette = [0,0xf6dfbe,0xe4edf1,0xf5c8a1,0x253857,0x17263b]
        let fg = sun == .night || sun == .late ? paper:ink
        fill(bx(21,56,330,79),col(palette[sun.rawValue]),13)
        text(sun.name+" · "+sky.name,bx(40,65,210,32),19,fg,.semibold,.left,serif:true)
        text(sun.lamp ? "提灯已点亮，浮漂也有微光":"黄昏到深夜，提灯自动亮起",bx(40,97,228,22),12,fg)
        if sun.lamp {art(assets.gear[3],in:bx(278,62,51,66))}
        else {oval(bx(275,76,39,39),col(0xf3ac59))}
        text("昼夜",bx(23,148,121,25),14,ink,.semibold)
        text("自动模式跟随电脑时间",bx(153,148,194,25),12,muted,.regular,.right)
        for (i,d) in Daylight.allCases.enumerated() {
            button(i == 0 ? "自动":d.name,bx(21+56*CGFloat(i),180,50,30),primary:options.light == d){v in v.select{$0.light = d}}
        }
        text("天气",bx(23,229,120,25),14,ink,.semibold)
        text("离线变化，每半小时一轮",bx(129,229,218,25),12,muted,.regular,.right)
        for (i,w) in Weather.allCases.enumerated() {
            button(w == .auto ? "自动":w.name,bx(21+67*CGFloat(i),262,62,30),primary:options.weather == w){v in v.select{$0.weather = w}}
        }
        fill(bx(21,313,330,1),col(0xe3e5dc))
        text("动作音效",bx(23,327,137,28),14,ink,.semibold)
        if Effects.available {
            button(options.audio ? "已开启":"已关闭",bx(271,327,78,28),primary:options.audio){v in v.select{$0.audio.toggle()}}
            text("音量   \(Int((options.volume*100).rounded()))%",bx(23,356,220,22),12,muted)
            fill(bx(28,391,316,4),mint,2)
            fill(bx(28,391,316*options.volume,4),jade,2)
            oval(bx(20+316*options.volume,385,16,16),jade)
        } else {
            text("静音",bx(264,327,82,28),13,muted,.medium,.right)
            text("此版本未包含音效文件",bx(23,359,320,25),12,muted)
        }
        text("昼夜和天气只改变风景，不影响鱼获",bx(16,423,340,24),12,muted,.regular,.center)
        button("恢复自动变化",bx(119,461,134,29)){v in v.select{$0.weather = .auto; $0.light = .auto}}
    }
}
