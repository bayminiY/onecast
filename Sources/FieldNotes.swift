import AppKit

extension Notebook {
    func tackle() {
        let b = store.book
        let busy = lineBusy()
        text("地点与装备",bx(22,12,165,32),21,ink,.semibold,.left,serif:true)
        button("钓台设置",bx(183,12,90,29)){$0.show(3)}
        button("完成",bx(285,12,65,29),primary:true){$0.closeBook()}
        let seen = b.discovered
        let stream = Habitat.stream.available(b)
        let message = busy ? "正在垂钓，收竿后可换地点":stream ? "点击钓点，带上喜欢的装备":"山溪 · 湖海各发现 3 种，或累计钓获 30 尾"
        text(message,bx(22,49,330,24),12,busy || !stream ? ochre:muted,.medium)
        for (i,h) in Habitat.allCases.enumerated() {
            let x = 21+CGFloat(i)*112
            let r = bx(x,80,106,116)
            let active = options.place == h
            let available = h.available(b)
            fill(r,active ? jade:col(0xe0e6dd),14)
            fill(r.insetBy(dx:active ? 2:1,dy:active ? 2:1),[col(0xf7eedb),col(0xe2eef4),col(0xe6ebe2)][i],12)
            art(assets.station(h),in:bx(x+2,84,102,68),alpha:available ? 1:0.55)
            text(h.name,bx(x+4,148,98,23),15,ink,.semibold,.center,serif:true)
            let progress = available ? "\(h.species.filter(seen.contains).count) / \(h.species.count) 种":"未解锁 · \(b.entries.count)/30"
            text(progress,bx(x+4,168,98,22),11,muted,.medium,.center)
            if active {
                oval(bx(x+7,87,16,16),jade)
                path(Point(x:x+11,y:95),Point(x:x+14,y:98),paper,1.6)
                path(Point(x:x+14,y:98),Point(x:x+19,y:92),paper,1.6)
            }
            if available {action(r){v in
                guard !v.lineBusy() else {return}
                v.select{$0.place = h}
                v.water = h
            }}
        }
        button("鱼竿",bx(21,208,74,27),primary:!pails){$0.pails = false}
        button("鱼桶",bx(100,208,74,27),primary:pails){$0.pails = true}
        text("装备只改变外观",bx(184,208,164,27),12,muted,.regular,.right)
        for (i,rod) in Rod.allCases.enumerated() {
            let pail = Pail.allCases[i]
            let y = 245+CGFloat(i)*56
            let r = bx(21,y,330,52)
            let active = pails ? pail == options.pail:rod == options.rod
            let owned = pails ? pail.available(b):rod.available(b)
            fill(r,active ? mint:col(0xf5f3ec),10)
            fill(bx(29,y+4,68,44),paper,8)
            if pails {
                art(i == 0 ? assets.ivory:assets.gear[i-1],in:bx(38,y+5,50,41))
            } else {
                let a = Point(x:88,y:y+39), z = Point(x:38,y:y+13)
                path(a,z,col(0x29291e),4.2)
                path(a,z,col(rod.shaft),3.3)
                path(a,a.to(z,0.31),col(rod.grip),6.2)
                for f in [0.3,0.55,0.78,0.95] {
                    let p = a.to(z,f)
                    path(p.offset(-0.7,1.6),p.offset(0.7,-1.6),col(rod.gleam),1.6)
                }
                path(z,z.offset(0,16),ink,0.8)
                oval(bx(36,y+25,4,8),col(0xe57349))
            }
            text(pails ? pail.name:rod.name,bx(109,y+4,120,22),14,owned ? ink:muted,.semibold)
            text(pails ? pail.clue:rod.clue,bx(109,y+25,182,22),11.5,muted)
            text(active ? "使用中":owned ? "换上":"未解锁",bx(272,y+9,65,32),12,owned ? jade:muted,.medium,.right)
            if owned {action(r){v in
                let bucket = v.pails
                v.select{if bucket {$0.pail = pail} else {$0.rod = rod}}
            }}
        }
        text("累计钓获 \(b.entries.count) 尾  ·  已放生 \(b.entries.filter{$0.released != nil}.count) 尾",bx(14,470,344,24),12,muted,.regular,.center)
    }

    func stories(_ book:Journal) {
        let notes = Array(book.moments.reversed())
        if let m = memory, let index = notes.firstIndex(where:{$0.id == m.id}) {
            button("‹  奇遇录",bx(20,105,82,27)){v in v.memory = nil;v.page = index/5}
            text(m.place.name+"  ·  "+stamp.string(from:m.when),bx(111,105,237,27),12,muted,.medium,.right)
            let letter = m.kind == .bottle
            let tone = m.kind == .koi ? col(0xffefc6):col(0xf7eed9)
            fill(bx(21,145,330,305),tone,14)
            for j in 0..<4 {fill(bx(44,318+CGFloat(j)*29,284,0.7),col(0xd6cfb9,0.75))}
            art(assets.picture(m),in:bx(97,158,178,94))
            text(letter ? "给捡到瓶子的你":m.name,bx(36,256,300,32),18,ink,.semibold,.center,serif:true)
            for (i,line) in m.lines.prefix(2).enumerated() {
                text(line,bx(39,292+CGFloat(i)*29,294,25),14,ink,.regular,.center)
            }
            if letter, m.lines.count>2 {
                text("—— "+m.lines[2],bx(44,378,282,25),13,ochre,.medium,.right)
            }
            oval(bx(43,409,22,22),col(0xba603b),outline:1)
            text("竿",bx(43,409,22,22),12,ochre,.medium,.center,serif:true)
            if index+1<notes.count {button("早一篇",bx(20,466,80,27)){$0.memory = notes[index+1]}}
            if index>0 {button("晚一篇",bx(271,466,80,27)){$0.memory = notes[index-1]}}
            return
        }
        text("沿途拾到的故事",bx(22,103,247,31),15,ink,.semibold,.left,serif:true)
        if notes.isEmpty {return}
        paging(notes.count,footer:notes.count>5 ? "\(page+1) / \((notes.count+4)/5)" : "下一竿，又会遇见什么呢")
        for (i,m) in notes.dropFirst(page*5).prefix(5).enumerated() {
            let y = 143+CGFloat(i)*63
            let r = bx(21,y,330,60)
            if m.kind == .koi {fill(r,col(0xfaf1d4),10)}
            else {fill(bx(21,y,330,0.8),col(0xd9e3d9))}
            art(assets.picture(m),in:bx(25,y+5,53,50))
            text(m.name,bx(93,y+6,146,23),14,ink,.semibold)
            text(m.place.name+"  "+fmt.string(from:m.when),bx(208,y+6,129,23),10.5,muted,.medium,.right)
            text(m.lines.first ?? "",bx(93,y+30,242,22),12,muted)
            text("›",bx(333,y+17,16,25),17,jade,.regular,.center)
            action(r){$0.memory = m}
        }
    }
}
