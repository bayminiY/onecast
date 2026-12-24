import Foundation

// Keep integer measurements throughout the game. Rank at the displayed precision.
enum Species: Int, Codable, CaseIterable {
    case crucian, carp, grass, bitterling, catfish, snakehead
    // Appended IDs only: the first six are also used in the v0.1 / v0.2 journal.
    case yellow, mandarin, knifejaw, scad, blackBream, redBream, mackerel, seabass, rockfish, whiting, flounder
    case minnow, chub, goby, barb, ayu, barbel, rainbow, brook
    var name:String { profile.name }
    var latin:String { profile.latin }
    var hint:String { ["近处","中段","远处"][profile.zone] + " · " + profile.water }
    var sizes:(low:Int,typical:Int,high:Int) { profile.sizes }
    var habitat:Habitat { profile.habitat }
    var profile:FishProfile { Fishery.list[rawValue] }
    func sampleSize(_ roll: Double) -> Int {
        let s = sizes
        let q = min(1,max(0,roll))
        let mm = q < 0.42 ? Double(s.low) + Double(s.typical-s.low)*sqrt(q/0.42)
            : Double(s.typical) + Double(s.high-s.typical)*(1-pow((1-q)/0.58,0.48))
        return Int(mm.rounded())
    }
    // Length–mass coefficients use mm or cm, per source. See docs/Fish.md.
    func mass(_ mm: Int) -> Double {
        let l = Double(mm), cm = l/10
        return profile.a * pow(profile.mmUnits ? l : cm,profile.b)
    }
    func weight(at mm: Int, condition: Double) -> Int {
        max(1, Int((mass(mm)*min(1.09,max(0.91,condition))).rounded()))
    }
}

struct Catch: Codable, Identifiable {
    var id = UUID()
    var fishID = UUID()
    var species: Species
    var mm: Int
    var grams: Int
    var when = Date()
    var released: Date?
    var reunion = false
    var length: String { String(format:"%.1f cm",Double(mm)/10) }
    var weight: String {
        if grams < 1000 { return "\(grams) g" }
        let tail = String(format:"%03d", grams % 1000).replacingOccurrences(of:"0+$",with:"",options:.regularExpression)
        return "\(grams / 1000)" + (tail.isEmpty ? "" : "." + tail) + " kg"
    }
}

enum Metric { case weight, length }

struct Journal: Codable {
    private(set) var entries = [Catch]()
    var moments = [Moment]()
    var sinceUpgrade = 0
    var held: [Catch] { entries.reversed().filter{$0.released == nil} }
    func countToday(_ now:Date = Date(), calendar:Calendar = .current) -> Int {
        entries.reduce(0) { $0 + (calendar.isDate($1.when,inSameDayAs:now) ? 1 : 0) }
    }
    var hasFish: Bool { entries.last(where:{$0.released == nil}) != nil }
    var discovered: Set<Species> { Set(entries.map(\.species)) }
    func ranked(_ metric: Metric, for species: Species? = nil) -> [Catch] {
        let list = entries.filter { species == nil || $0.species == species }
        return list.sorted { a,b in
            if metric == .weight && a.grams != b.grams { return a.grams > b.grams }
            if a.mm != b.mm { return a.mm > b.mm }
            if a.grams != b.grams { return a.grams > b.grams }
            return a.when < b.when
        }
    }
    func best(_ metric:Metric, for species:Species? = nil) -> [Catch] {
        Array(ranked(metric,for:species).prefix(10))
    }
    func standing(_ item:Catch) -> String {
        guard let w = ranked(.weight).firstIndex(where:{$0.id == item.id}),
              let l = ranked(.length).firstIndex(where:{$0.id == item.id}) else {return ""}
        return "重量第 \(w+1)  ·  长度第 \(l+1)"
    }
    mutating func add(_ item: Catch) { entries.append(item) }
    mutating func release(_ id: UUID? = nil, at date: Date = Date()) {
        for i in entries.indices where entries[i].released == nil && (id == nil || entries[i].id == id) {
            entries[i].released = date
        }
    }
    func returning(_ species: Species, now: Date) -> [Catch] {
        var seen = Set<UUID>()
        return entries.reversed().filter { item in
            guard item.species == species, seen.insert(item.fishID).inserted,
                  (species.sizes.low...species.sizes.high).contains(item.mm), item.grams > 0,
                  let date = item.released else { return false }
            return now.timeIntervalSince(date) >= 900
        }
    }
    func draw(depth: Double, habitat:Habitat = .fresh, now: Date = Date()) -> Catch {
        let s = Fishery.select(depth:depth,habitat:habitat,book:self)
        if Int.random(in:0..<5) == 0, let old = returning(s,now:now).randomElement(), let freed = old.released {
            let increment = min(0.12,now.timeIntervalSince(freed)/86400 * 0.004)
            let size = max(old.mm,min(s.sizes.high, Int((Double(old.mm)*(1 + increment)).rounded())))
            let build = Double(old.grams)/s.mass(old.mm)
            return Catch(fishID:old.fishID,species:s,mm:size,grams:max(old.grams,s.weight(at:size,condition:build)),when:now,reunion:true)
        }
        let mm = s.sampleSize(Double.random(in:0...1))
        return Catch(species:s,mm:mm,grams:s.weight(at:mm,condition:Double.random(in:0.91...1.09)),when:now)
    }
}

// A failed load never authorizes overwriting an existing journal.
final class Store {
    let file: URL
    private(set) var book = Journal()
    private var loadedData:Data?
    private(set) var blocked = false
    private(set) var dirty = false
    init(file: URL) {
        self.file = file
        do {
            let data = try Data(contentsOf:file)
            book = try JSONDecoder().decode(Journal.self,from:data)
            loadedData = data
        }
        catch let e as CocoaError where e.code == .fileReadNoSuchFile {}
        catch { blocked = true }
    }
    func change(_ edit: (inout Journal) -> Void) {
        edit(&book)
        dirty = true
        flush()
    }
    func flush() {
        guard !blocked,dirty else { return }
        do {
            try FileManager.default.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true)
            // Keep one untouched upgrade snapshot, and never overwrite another running build's save.
            if FileManager.default.fileExists(atPath:file.path) {
                let old = try Data(contentsOf:file)
                guard loadedData == old else { blocked = true; return }
                let snapshot = file.appendingPathExtension("before-0.4")
                if !FileManager.default.fileExists(atPath:snapshot.path) {
                    try old.write(to:snapshot,options:.withoutOverwriting)
                }
                let backup = file.appendingPathExtension("before-0.3")
                if !FileManager.default.fileExists(atPath:backup.path),
                   let json = try JSONSerialization.jsonObject(with:old) as? [String:Any], json["moments"] == nil {
                    try old.write(to:backup,options:.withoutOverwriting)
                }
            }
            let data = try JSONEncoder().encode(book)
            try data.write(to:file,options:.atomic)
            loadedData = data
            dirty = false
        } catch { dirty = true }
    }
}

struct Fishing {
    enum Stage { case idle, flying, waiting, nibble, hooked, fight, landed, lost }
    enum Pull { case light, medium, heavy }
    enum Tease { case follow, sooner, scatter }
    private(set) var stage = Stage.idle
    private(set) var time = 0.0, wait = 5.0, tension = 0.0, line = 0.0
    private(set) var opponent: Catch?
    private(set) var trinket: Surprise?
    private(set) var load = Pull.light
    private(set) var perfect = false
    private(set) var teaseAge = 10.0, displacement = 0.0
    private(set) var tease: Tease?
    private var trial = 1.6, held = 0.0
    var holding = false { didSet { if !holding {held = 0} } }
    var needsFight: Bool {load == .heavy}
    var hasLine: Bool { [.flying,.waiting,.nibble,.hooked,.fight].contains(stage) }
    var canCast: Bool { !hasLine && (stage != .landed || time >= 0.8) }
    var active: Bool { stage != .idle }
    var untilBite: Double {stage == .waiting ? max(0,wait-time)+trial : max(0,trial-time)}
    var phase: Double { (time + Double((opponent?.mm ?? 0)%11)/15).truncatingRemainder(dividingBy:2.8) }
    var warning: Bool {stage == .fight && needsFight && phase >= 0.86 && phase < 1.28}
    var rushing: Bool {stage == .fight && needsFight && phase >= 1.28 && phase < 1.94}
    var duration: Double { 4 + 4 * min(1,Double(max(0,(opponent?.grams ?? 0)-600))/3200) }
    static func load(for grams:Int, tutorial:Bool) -> Pull {
        tutorial || grams <= 100 ? .light : grams <= 600 ? .medium:.heavy
    }
    private mutating func enter(_ next: Stage) {
        stage = next
        time = 0
        holding = false
    }
    mutating func cast(fish: Catch?, seconds: Double, fight: Bool, find:Surprise? = nil, medium:Bool = false) {
        guard canCast, (fish == nil) != (find == nil) else { return }
        self = Fishing()
        trinket = find
        opponent = fish
        wait = seconds
        load = find != nil ? .light : fight ? .heavy : medium ? .medium:.light
        enter(.flying)
    }
    mutating func cancel() {self = Fishing()}
    mutating func lure(_ roll:Double) {
        guard (stage == .waiting || stage == .nibble), teaseAge >= 2 else {return}
        teaseAge = 0
        displacement = min(24, displacement+8)
        if tease != nil {tease = .follow; return}
        tease = roll < 0.5 ? .follow : roll < 0.8 ? .sooner:.scatter
        if tease == .sooner {
            if stage == .waiting {wait -= min(1.5,max(0,wait-time))}
            else {trial -= min(1.5,max(0,trial-time-0.35))}
        } else if tease == .scatter {
            if stage == .waiting { wait += 1 } else {trial += 1}
        }
    }
    mutating func pull(roll:Double = .random(in:0..<1)) {
        switch stage {
        case .waiting,.nibble: lure(roll)
        case .hooked:
            perfect = time <= 1
            enter(load == .light ? .landed : .fight)
            if load == .medium {line = (perfect ? 2.0:1.0)/3}
            holding = stage == .fight
        case .fight where !holding:
            holding = true
            if load == .medium {
                line = min(1,line+1.0/3)
                if line >= 0.999999 {enter(.landed)}
            }
        default: break
        }
    }
    mutating func advance(_ delta: Double) {
        guard delta>0 else {return}
        teaseAge += delta
        time += delta
        switch stage {
        case .flying where time >= 0.9: enter(.waiting)
        case .waiting where time >= wait: enter(.nibble)
        case .nibble where time >= trial: enter(.hooked)
        case .fight:
            guard holding else {
                tension = max(0,tension-delta*1.02)
                return
            }
            if load == .medium {
                let before = max(0,held-0.2)
                held += delta
                line = min(1,line + (max(0,held-0.2)-before)/1.8)
            } else {
                let tug = (rushing ? 0.83 : phase > 2 ? 0.28:0.45) + (line > 0.8 ? 0.12:0)
                tension += delta*tug*(perfect && time<=1 ? 0.5:1)
                line = min(1,line + delta/duration)
                if tension >= 1 { enter(.lost); return }
            }
            if line >= 0.999999 {line = 1; enter(.landed)}
        case .landed where time >= 5.8, .lost where time >= 2.8: cancel()
        default: break
        }
    }
}
