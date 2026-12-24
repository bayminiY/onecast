import Foundation

enum Surprise:Int,Codable,CaseIterable {
    case bottle, boot, coin, leaf, branch, key, koi, friend, chest, treasure
    var name:String {["漂流瓶","一只旧靴子","一枚硬币","一片枫叶","一根树枝","黄铜钥匙","金色锦鲤","老朋友","上锁的宝箱","星潮出水"][rawValue]}
    var caption:String {["瓶里有一封来信。","另一只呢？","今天手气不错。","秋天寄来的。","好歹也是一竿。","不知道能打开什么。","今天会有好事发生。","好久不见。","缺一把黄铜钥匙。","箱底藏着一支星潮竿。"][rawValue]}
}
struct Moment:Codable,Identifiable {
    var id = UUID()
    var kind:Surprise
    var when:Date
    var place:Habitat
    var note:String
    var species:Species?
    var title:String? = nil
    var name:String {title ?? kind.name}
    var lines:[String] {note.components(separatedBy:"|")}
}
struct Letters {
    static let all:[String] = {
        let url = Bundle.main.resourceURL!.appendingPathComponent("Letters.txt")
        let raw = (try? String(contentsOf:url,encoding:.utf8)) ?? ""
        let valid = raw.components(separatedBy:.newlines).filter { line in
            let parts = line.split(separator:"|")
            return parts.count == 3 && parts.allSatisfy{$0.count<=20}
        }
        return valid.isEmpty ? ["刚好你也在等鱼。|那就一起坐一会儿吧。|对岸"] : valid
    }()
    static func next(in log:[Moment])->String {
        let received = log.filter{$0.kind == .bottle}.map(\.note)
        let used = Set(received.suffix(received.count % all.count))
        let candidates = all.filter{!used.contains($0) && $0 != received.last}
        return candidates.randomElement() ?? all.first!
    }
}

extension Journal {
    enum CodingKeys:String,CodingKey {case entries,moments,sinceUpgrade}
    init(from decoder:Decoder) throws {
        let c = try decoder.container(keyedBy:CodingKeys.self)
        let catches = try c.decode([Catch].self,forKey:.entries)
        self.init()
        for f in catches {add(f)}
        sinceUpgrade = try c.decodeIfPresent(Int.self,forKey:.sinceUpgrade) ?? 0
        if let log = try c.decodeIfPresent([Moment].self,forKey:.moments) {
            moments = log
        } else {
            // Earlier versions stored reunions as catches only.
            for (i,f) in catches.enumerated() where f.reunion {
                let prev = catches[..<i].last{$0.fishID == f.fishID}
                moments.append(Self.friend(f,prev))
            }
        }
    }
    static func friend(_ f:Catch,_ previous:Catch?)->Moment {
        let delta = f.mm-(previous?.mm ?? f.mm)
        let phrase = delta > 0 ? String(format:"比上次长大了 %.1f cm。",Double(delta)/10) : "还是上次放生的那一尾。"
        return Moment(kind:.friend,when:f.when,place:f.species.habitat,note:"好久不见，\(f.species.name)。|\(phrase)",species:f.species)
    }
    func find(roll:Double = Double.random(in:0..<1), choice:Int = Int.random(in:0..<100))->Surprise? {
        // A short introduction to the mail feature. Thereafter finds have 3% base odds.
        guard sinceUpgrade > 0 else {return nil}
        if let last = moments.last, last.when >= (entries.last?.when ?? .distantPast) {return nil}
        if !moments.contains(where:{$0.kind == .bottle}) {
            return sinceUpgrade >= 5 || roll < 0.03 ? .bottle:nil
        }
        guard roll < 0.03 else {return nil}
        if choice >= 50 && !moments.contains(where:{$0.kind == .treasure}) {
            if moments.contains(where:{$0.kind == .key}) {return .chest}
            if moments.contains(where:{$0.kind == .chest}) {return .key}
        }
        let pool:[Surprise] = [.bottle,.bottle,.bottle,.bottle,.bottle,.boot,.coin,.leaf]
        if choice >= 85 {
            if !moments.contains(where:{$0.kind == .treasure}) {
                return choice < 92 ? .chest:.key
            }
            return choice < 90 ? .branch:.bottle
        }
        let found:Surprise = choice >= 80 ? .branch : pool[choice/10]
        if found == .boot && moments.filter({$0.kind == .boot}).count >= 2 {return .bottle}
        return found
    }
    mutating func discover(_ kind:Surprise, at place:Habitat, when:Date = Date())->Moment {
        var m = Moment(kind:kind,when:when,place:place,note:kind.caption)
        if kind == .bottle { m.note = Letters.next(in:moments) }
        if kind == .boot && moments.contains(where:{$0.kind == .boot}) {
            m.title = "另一只旧靴子"
            m.note = "终于凑齐了。|看起来还是同一个尺码。"
        }
        moments.append(m)
        if (kind == .key || kind == .chest),
           moments.contains(where:{$0.kind == (kind == .key ? .chest:.key)}),
           !moments.contains(where:{$0.kind == .treasure}) {
            let prize = Moment(kind:.treasure,when:when,place:place,
                note:"钥匙转了半圈，锁开了。|去「地点与装备」换上星潮竿。")
            moments.append(prize)
            return prize
        }
        return m
    }
    mutating func land(_ f:Catch, koiRoll:Int = Int.random(in:0..<1000))->Moment? {
        let prior = f.reunion ? entries.last{$0.fishID == f.fishID}:nil
        add(f)
        sinceUpgrade += 1
        var found:Moment?
        if f.reunion {
            let m = Self.friend(f,prior)
            moments.append(m)
            found = m
        }
        if f.species.habitat != .sea && koiRoll == 0 {found = discover(.koi,at:f.species.habitat,when:f.when)}
        return found
    }
}
