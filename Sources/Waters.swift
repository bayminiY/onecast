import Foundation

enum Habitat:String,Codable,CaseIterable {
    case fresh, sea, stream
    var name:String {self == .fresh ? "静湖":self == .sea ? "海礁":"山溪"}
    func available(_ b:Journal)->Bool {
        if self != .stream || b.entries.count >= 30 {return true}
        let seen = b.discovered
        return [.fresh, .sea].allSatisfy { (h:Habitat) in h.species.filter(seen.contains).count >= 3 }
    }
    var species:[Species] { Species.allCases.filter{$0.habitat == self} }
}
enum Rod:Int,CaseIterable {
    case bamboo, green, ink, star
    var name:String {["本竹","青竹","墨竹","星潮"][rawValue]}
    var clue:String {["初始拥有","发现 6 种淡水鱼","钓到一尾超过 1 kg 的鱼","集齐黄铜钥匙与宝箱"][rawValue]}
    var shaft:Int {[0x844725,0x317158,0x253145,0x41488a][rawValue]}
    var grip:Int {[0xd39754,0x73a680,0x424c63,0x23284a][rawValue]}
    var gleam:Int {[0xffdb91,0xceef93,0xf1c576,0xffdf98][rawValue]}
    var wrap:Int {[0x935626,0x28614d,0xdaa857,0xefab44][rawValue]}
    func available(_ book:Journal)->Bool {
        switch self {
        case .bamboo: return true
        case .green: return book.discovered.filter{$0.habitat != .sea}.count >= 6
        case .star: return book.moments.contains{$0.kind == .treasure}
        case .ink: return book.entries.contains{$0.grams > 1000}
        }
    }
}
enum Pail:Int,CaseIterable {
    case ivory, mist, camellia, oak
    var name:String {["白瓷","雾蓝","山茶","木纹"][rawValue]}
    var clue:String {["初始拥有","累计钓获 10 尾","累计放生 50 尾","发现 10 种鱼"][rawValue]}
    func available(_ b:Journal)->Bool {
        switch self {
        case .ivory: return true
        case .mist: return b.entries.count >= 10
        case .camellia: return b.entries.lazy.filter{$0.released != nil}.prefix(50).count == 50
        case .oak: return b.discovered.count >= 10
        }
    }
}
enum Rarity:Int {case common, uncommon, rare}
struct FishProfile {
    let name:String, latin:String, habitat:Habitat, rarity:Rarity
    let water:String, odds:[Int], sizes:(Int,Int,Int), a:Double, b:Double, mmUnits:Bool
    var zone:Int { odds.firstIndex(of:odds.max()!)! }
    init(_ name:String,_ latin:String,_ habitat:Habitat,_ rarity:Rarity,_ water:String,_ odds:[Int],
         _ range:(Int,Int,Int),_ a:Double,_ b:Double,_ mm:Bool = false) {
        self.name = name; self.latin = latin; self.habitat = habitat; self.rarity = rarity
        self.water = water; self.odds = odds; sizes = range; self.a = a; self.b = b; mmUnits = mm
    }
}

enum Fishery {
    // Units: mm in the size profile. Mass uses cm unless marked true, see docs/Fish.md.
    static let list:[FishProfile] = [
        .init("鲫鱼","Carassius auratus",.fresh,.common,"芦苇边",[48,14,5],(105,165,269),7.65e-6,3.13,true),
        .init("鲤鱼","Cyprinus carpio",.fresh,.common,"泥底",[6,20,45],(172,300,620),8.83e-6,3.07,true),
        .init("草鱼","Ctenopharyngodon idella",.fresh,.uncommon,"水草间",[2,25,19],(334,428,860),5.19e-6,3.14,true),
        .init("高体鳑鲏","Rhodeus ocellatus",.fresh,.common,"浅水",[38,9,0],(43,51,66),0.01225,3),
        .init("鲶鱼","Silurus asotus",.fresh,.uncommon,"深水",[3,6,37],(193,360,610),0.00840,2.908),
        .init("乌鳢","Channa argus",.fresh,.uncommon,"草影下",[11,27,9],(250,342,517),0.00650,3.069),
        .init("黄颡鱼","Tachysurus fulvidraco",.fresh,.common,"石缝",[10,35,17],(87,140,206),0.0001,2.6121,true),
        .init("鳜鱼","Siniperca chuatsi",.fresh,.rare,"沉木旁",[1,6,12],(175,305,436),0.0112,3.069),
        .init("条石鲷","Oplegnathus fasciatus",.sea,.rare,"礁壁",[4,12,2],(140,212,394),0.03503,3),
        .init("竹荚鱼","Trachurus japonicus",.sea,.common,"暖流",[16,37,12],(104,187,280),0.00950,2.98),
        .init("黑鲷","Acanthopagrus schlegelii",.sea,.common,"暗礁",[25,30,14],(105,191,287),0.04,2.95),
        .init("真鲷","Pagrus major",.sea,.rare,"深礁",[1,3,14],(175,325,658),0.0191,2.92),
        .init("鲐鱼","Scomber japonicus",.sea,.common,"外海",[1,16,40],(153,245,395),0.0102,3),
        .init("花鲈","Lateolabrax maculatus",.sea,.uncommon,"浪口",[4,17,33],(220,388,675),0.015,3),
        .init("褐菖鲉","Sebastiscus marmoratus",.sea,.uncommon,"礁洞",[32,12,3],(116,185,323),0.0113,3.13),
        .init("日本鱚","Sillago japonica",.sea,.common,"沙底",[42,10,0],(110,164,235),0.0078,3),
        .init("牙鲆","Paralichthys olivaceus",.sea,.uncommon,"海床",[5,24,18],(191,328,520),0.00440,3.243),
        .init("马口鱼","Opsariichthys bidens",.stream,.common,"石滩",[18,35,26],(85,148,224),0.0102,3),
        .init("宽鳍鱲","Zacco platypus",.stream,.common,"缓流",[30,25,9],(65,104,163),0.011,3),
        .init("大吻鰕虎","Rhinogobius gigas",.stream,.common,"卵石底",[42,8,0],(40,58,79),0.012,3),
        .init("光唇鱼","Acrossocheilus fasciatus",.stream,.common,"潭边",[7,32,45],(88,165,239),0.0135,3),
        .init("香鱼","Plecoglossus altivelis",.stream,.uncommon,"急流",[33,41,13],(112,181,261),0.0102,3),
        .init("中华倒刺鲃","Spinibarbus sinensis",.stream,.uncommon,"深潭",[4,17,45],(165,294,475),0.014,3),
        .init("虹鳟","Oncorhynchus mykiss",.stream,.rare,"瀑下",[2,9,18],(235,354,532),0.0115,3),
        .init("溪鳟","Salvelinus fontinalis",.stream,.rare,"树荫下",[9,13,5],(145,245,395),0.011,3)
    ]
    static func rareChance(_ misses:Int)->Double {
        min(0.55,7.0/97+Double(max(0,misses-19))*0.024)
    }
    static func select(depth:Double, habitat:Habitat, book:Journal,
                       roll:Double = .random(in:0..<1), pick:Double = .random(in:0..<1))->Species {
        let zone = depth < 0.36 ? 0 : depth < 0.68 ? 1:2
        let water = habitat.species
        let here = book.entries.lazy.reversed().filter{$0.species.habitat == habitat}
        let streak = here.prefix(42).prefix(while:{$0.species.profile.rarity != .rare}).count
        let recent = Array(here.prefix(2).map(\.species))
        let unseen = Set(water).subtracting(book.discovered)
        let lastFew = (1...2).contains(unseen.count)
        let bonus = lastFew && unseen.contains(where:{$0.profile.rarity == .rare && $0.profile.zone == zone}) ? 0.045:0
        let adjustment:Double = habitat == .fresh ? [-0.037,0,0.037][zone] : [-0.025,0.01,0.015][zone]
        let rare = rareChance(streak)+bonus+adjustment
        let rarity:Rarity = roll < rare ? .rare : roll < rare+(1-rare)*25/90 ? .uncommon:.common
        let choices = water.filter{$0.profile.rarity == rarity && $0.profile.odds[zone] > 0}
        let weights = choices.map { s -> Double in
            var n = Double(s.profile.odds[zone])
            if lastFew && unseen.contains(s) && zone == s.profile.zone {n *= 2.5}
            if recent.count == 2 && recent.allSatisfy({$0 == s}) {n *= 0.12}
            return n
        }
        var t = weights.reduce(0,+) * pick
        for (s,w) in zip(choices,weights) {
            t -= w
            if t < 0 {return s}
        }
        return choices.last!
    }
}
