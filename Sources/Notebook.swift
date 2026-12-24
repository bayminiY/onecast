import AppKit

final class Notebook: NSView {
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    let store: Store
    let assets: Artwork
    var closeBook: () -> Void = {}
    var sendBack: (Species) -> Void = {_ in}
    var tab = 0
    var options = Options()
    var updateOptions: (Options)->Void = {_ in}
    var slider = 0
    var pails = false
    var mode = Metric.weight
    var page = 0
    var detail: Species?
    var water = Habitat.fresh
    var memory:Moment?
    var lineBusy:()->Bool = {false}
    var confirming = false
    var items = [(Box,()->Void)]()
    var fmt = DateFormatter()
    var stamp = DateFormatter()
    var down:Point?
    init(art: Artwork, store: Store) {
        assets = art
        self.store = store
        super.init(frame:bx(0,0,372,510))
        fmt.dateFormat = "MM/dd  HH:mm"
        stamp.dateFormat = "yyyy.MM.dd"
    }
    required init?(coder:NSCoder) { fatalError() }
    func action(_ box:Box,_ run:@escaping (Notebook)->Void) {
        items.append((box,{[weak self] in
            guard let self else {return}
            run(self)
            self.needsDisplay = true
        }))
    }
    func show(_ section:Int) {
        memory = nil; slider = 0; tab = section; page = 0; detail = nil; confirming = false; needsDisplay = true
    }
    override func mouseDown(with event:NSEvent) {
        let p = convert(event.locationInWindow,from:nil)
        down = p
        if tab == 6 && Effects.available && bx(15,375,342,42).contains(p) {slider = 3; setSlider(at:p)}
        if tab == 3 {
            if bx(15,175,342,33).contains(p) {slider = 1}
            else if bx(15,233,342,33).contains(p) {slider = 2}
            if slider>0 {setSlider(at:p)}
        }
    }
    override func mouseDragged(with event:NSEvent) {
        if slider>0 {setSlider(at:convert(event.locationInWindow,from:nil))}
    }
    override func mouseUp(with event:NSEvent) {
        defer {down = nil}
        guard let p = down else {return}
        let q = convert(event.locationInWindow,from:nil)
        if slider>0 {slider = 0;return}
        click(p,q)
    }
    func click(_ p:Point,_ q:Point) {
        items.last(where:{$0.0.contains(p) && $0.0.contains(q)})?.1()
    }
    func button(_ label:String,_ box:Box,primary:Bool = false, _ run:@escaping (Notebook)->Void) {
        fill(box,primary ? jade : mint,box.height/2)
        text(label,box,12,primary ? paper:jade,.medium,.center)
        action(box,run)
    }
    override func draw(_ dirtyRect:NSRect) {
        items.removeAll()
        NSColor.clear.setFill()
        dirtyRect.fill(using:.copy)
        NSGraphicsContext.current?.imageInterpolation = .high
        fill(bounds,col(0xacbfb5),18)
        fill(bounds.insetBy(dx:0.7,dy:0.7),paper,17.3)
        if tab == 3 {settings();return}
        if tab == 6 {seasons();return}
        if tab == 5 {tackle();return}
        let book = store.book
        // Masthead and float emblem.
        for i in 0..<2 {
            oval(bx(17+CGFloat(i)*5,34+CGFloat(i),29-CGFloat(i)*10,7-CGFloat(i)*2),col(0x67a6a2),outline:1)
        }
        path(Point(x:32,y:14),Point(x:30,y:34),ink,1.2)
        oval(bx(27.5,21,8,16),ink)
        oval(bx(28.4,22,6.2,14),paper)
        oval(bx(27.4,20,8.2,9),col(0xe0643e))
        text("一竿",bx(55,11,60,34),23,ink,.semibold,.left,serif:true)
        if store.dirty || store.blocked {
            text("存档异常 · 本次仅临时保存",bx(121,17,185,26),11.5,ochre)
        } else {
            text("今日 \(book.countToday()) 尾  ·  共 \(book.entries.count) 尾",bx(116,17,201,26),12,muted)
        }
        let close = bx(323,12,34,34)
        path(Point(x:335,y:24),Point(x:345,y:34),muted,1.7)
        path(Point(x:335,y:34),Point(x:345,y:24),muted,1.7)
        action(close){$0.closeBook()}
        fill(bx(18,56,336,36),col(0xe9efe8),11)
        var tabs = [(0,"鱼桶"),(1,"图鉴"),(2,"个人纪录")]
        if !book.moments.isEmpty {tabs.append((4,"奇遇录"))}
        let step = 330/CGFloat(tabs.count)
        for (i,pair) in tabs.enumerated() {
            let box = bx(21+CGFloat(i)*step,59,step,30)
            if pair.0 == tab { fill(box,jade,8) }
            text(pair.1,box,13,pair.0 == tab ? paper:muted,.semibold,.center)
            action(box){$0.show(pair.0)}
        }
        if tab == 4 {stories(book)}
        if tab == 0 { bucket(book.held) }
        if tab == 1 {
            if let detail { speciesPage(detail,book) } else { indexPage(book) }
        }
        if tab == 2 { ranking(book.best(mode)) }
        if confirming {
            items.removeAll()
            fill(bounds,col(0x102e2c,0.34),18)
            fill(bx(31,181,310,148),paper,16)
            text("放生桶里的 \(book.held.count) 尾鱼？",bx(44,201,284,26),17,ink,.semibold,.center)
            text("图鉴和个人榜的纪录都会保留",bx(44,230,284,22),13,muted,.regular,.center)
            button("再想想",bx(59,271,113,34)){$0.confirming = false}
            button("全部放生",bx(197,271,113,34),primary:true){ v in
                v.confirming = false
                v.store.change{$0.release()}
                v.page = 0
                if let s = book.held.first?.species {v.sendBack(s)}
            }
        }
    }
    func blank(_ title:String,_ hint:String) {
        art(assets.shadows[1],in:bx(121,197,132,77),alpha:0.16)
        text(title,bx(12,293,348,28),17,ink,.semibold,.center)
        text(hint,bx(5,323,362,23),12,muted,.regular,.center)
    }
    func paging(_ count:Int, footer:String? = nil) {
        let total = max(1,(count+4)/5)
        page = max(0,min(page,total-1))
        if total <= 1 {
            text(footer ?? "放生后，图鉴和个人纪录都会保留",bx(12,469,348,25),11.5,muted,.regular,.center)
            return
        }
        let prev = bx(19,468,65,27), next = bx(288,468,65,27)
        if page>0 {button("上一页",prev){$0.page -= 1}}
        if page+1<total {button("下一页",next){$0.page += 1}}
        text(footer ?? "\(page+1) / \(total)",bx(84,468,204,27),11.3,muted,.medium,.center)
    }
    func bucket(_ catches:[Catch]) {
        text("桶中有 \(catches.count) 尾",bx(22,104,164,30),14,ink,.semibold)
        if catches.isEmpty {
            blank("鱼桶空空",store.book.entries.isEmpty ? "点击钓台抛竿，浮漂沉下后点钓台提竿" : "鱼已经游回水里了，去图鉴看看吧")
            return
        }
        button("全部放生",bx(267,106,84,27)){ $0.confirming = true }
        paging(catches.count)
        for (i,item) in catches.dropFirst(page*5).prefix(5).enumerated() {
            let y = 142+CGFloat(i)*63
            fill(bx(21,y,330,0.8),col(0xd9e3d9))
            art(assets.fishes[item.species.rawValue],in:bx(20,y+10,72,43))
            text(item.species.name,bx(107,y+8,68,22),item.species.name.count>4 ? 12:14,ink,.semibold)
            text(item.reunion ? "再次相遇" : fmt.string(from:item.when),bx(174,y+8,96,22),10.5,item.reunion ? ochre:muted,.regular,.right)
            text(item.length+"  ·  "+item.weight,bx(107,y+32,174,20),12.2,muted)
            action(bx(18,y,258,61)){ v in v.show(1); v.water = item.species.habitat; v.detail = item.species }
            button("放生",bx(292,y+17,58,28)){ v in
                v.store.change{$0.release(item.id)}
                v.sendBack(item.species)
            }
        }
    }
    func indexPage(_ book: Journal) {
        let seen = book.discovered
        text("图鉴  \(seen.count) / \(Species.allCases.count)",bx(21,102,110,29),14,ink,.semibold)
        for (i,place) in Habitat.allCases.enumerated() {
            let r = bx(126+CGFloat(i)*76,103,74,27)
            let n = place.species.filter{seen.contains($0)}.count
            if place == water {fill(r,mint,9)}
            text("\(place.name)  \(n)/\(place.species.count)",r,11,place == water ? jade:muted,.medium,.center)
            action(r){$0.water = place}
        }
        for (i,s) in water.species.enumerated() {
            let x = 18+CGFloat(i%3)*114,y = 139+CGFloat(i/3)*108
            let card = bx(x,y,108,101)
            let known = seen.contains(s)
            fill(card,known ? col(0xf4efdf):col(0xeff3ed),12)
            text(String(format:"%02d",s.rawValue+1),bx(x+8,y+3,25,16),10,muted,.medium)
            art(known ? assets.fishes[s.rawValue]:assets.shadows[s.rawValue],in:bx(x+5,y+17,98,53),alpha:known ? 1:0.22)
            text(known ? s.name : s.hint,bx(x+1,y+70,106,24),known ? 13:11.5,known ? ink:muted,known ? .semibold:.regular,.center)
            if known { action(card){$0.detail = s} }
        }
        text("近处、中段、远处，试试不同的落点",bx(13,468,346,22),11.5,muted,.regular,.center)
    }
    func speciesPage(_ s:Species,_ book:Journal) {
        let entries = book.entries.filter{$0.species == s}
        guard let first = entries.first else { return }
        button("‹  返回图鉴",bx(21,107,90,27)){$0.detail = nil}
        text(s.habitat.name+"   ·   "+s.hint,bx(118,107,230,27),12,muted,.medium,.right)
        art(assets.fishes[s.rawValue],in:bx(47,145,278,138))
        text(s.name,bx(17,289,338,34),23,ink,.bold,.center,serif:true)
        text(s.latin,bx(10,323,352,20),12,muted,.regular,.center)
        let stats = [("首次钓获",stamp.string(from:first.when)),("累计钓获","\(entries.count) 尾"),
                     ("最重",book.best(.weight,for:s).first!.weight),("最长",book.best(.length,for:s).first!.length)]
        fill(bx(20,358,332,129),mint,13)
        for (i,pair) in stats.enumerated() {
            let x = 22+CGFloat(i%2)*164,y = 367+CGFloat(i/2)*60
            text(pair.0,bx(x,y,164,19),11,muted,.regular,.center)
            text(pair.1,bx(x,y+19,164,26),16,ink,.semibold,.center)
        }
    }
    func ranking(_ catches:[Catch]) {
        let byWeight = mode == .weight
        text(catches.count<=5 ? "本机前十" : page == 0 ? "本机前十 · 1–5" : "本机前十 · 6–10",bx(21,104,170,30),14,ink,.semibold)
        for (i,title) in ["重量榜","长度榜"].enumerated() {
            let r = bx(206+CGFloat(i)*75,104,70,29)
            let selected = (i==0) == byWeight
            if selected { fill(r,mint,14) }
            text(title,r,12.5,selected ? jade:muted,selected ? .semibold:.regular,.center)
            action(r){v in v.page = 0; v.mode = i == 0 ? .weight:.length}
        }
        if catches.isEmpty { blank("还没有纪录","第一次钓到鱼，就能在这里看到自己的成绩"); return }
        let last = store.book.entries.last!
        paging(catches.count,footer:"上竿 " + last.species.name + "  ·  " + store.book.standing(last).replacingOccurrences(of:"  ·  ",with:"  "))
        for (i,item) in catches.dropFirst(page*5).prefix(5).enumerated() {
            let y = 143+CGFloat(i)*63
            let number = page*5+i+1
            let top = number==1
            if top {fill(bx(17,y,338,60),col(0xf6edd3),11)}
            else { fill(bx(21,y+60,330,0.8),col(0xe0e6dd)) }
            text("\(number)",bx(20,y,28,60),16,number<4 ? ochre:muted,.bold,.center)
            art(assets.fishes[item.species.rawValue],in:bx(54,y+10,69,40))
            text(item.species.name,bx(137,y+8,104,23),14,ink,.semibold)
            text(stamp.string(from:item.when),bx(137,y+31,104,18),11,muted)
            text(byWeight ? item.weight:item.length,bx(227,y+6,111,26),16,top ? ochre:jade,.semibold,.right)
            text(byWeight ? item.length:item.weight,bx(227,y+31,111,18),11.5,muted,.regular,.right)
            action(bx(19,y,334,60)){v in v.show(1);v.water = item.species.habitat;v.detail = item.species}
        }
    }
}
