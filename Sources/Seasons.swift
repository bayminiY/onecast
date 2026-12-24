import AppKit

enum Daylight:Int,CaseIterable {
    case auto, dawn, day, sunset, night, late
    var name:String {["随时间","清晨","白昼","黄昏","夜晚","深夜"][rawValue]}
    var lamp:Bool {self == .night || self == .late || self == .sunset}
    func resolve(_ hour:Int)->Daylight {
        guard self == .auto else {return self}
        switch hour {
        case 5..<8: return .dawn
        case 8..<17: return .day
        case 17..<19: return .sunset
        case 19..<23: return .night
        default: return .late
        }
    }
}
enum Weather:Int,CaseIterable {
    case auto, clear, rain, wind, snow
    var name:String {["随时变","晴朗","细雨","微风","小雪"][rawValue]}
    func resolve(_ date:Date)->Weather {
        guard self == .auto else {return self}
        let slot = Int(date.timeIntervalSince1970/1800)
        let pattern:[Weather] = [.clear,.wind,.rain,.clear,.snow,.clear,.wind,.clear,.rain,.wind,.clear]
        return pattern[abs(slot)%pattern.count]
    }
}

// Ordinary bundled effects only. Never substitute a system alert or change system volume.
final class Effects {
    enum Cue:String,CaseIterable {case cast="Cast", plop="Plop", reel="Reel", rush="Rush", pail="Pail"}
    static let available = Cue.allCases.contains{Bundle.main.url(forResource:$0.rawValue,withExtension:"wav") != nil}
    private var clips = [Cue:NSSound]()
    private var enabled = false
    func configure(_ on:Bool, _ volume:Double) {
        enabled = on && Self.available && volume > 0
        guard enabled else {silence();return}
        if clips.isEmpty {
            for cue in Cue.allCases {
                guard let url = Bundle.main.url(forResource:cue.rawValue,withExtension:"wav"),
                      let sound = NSSound(contentsOf:url,byReference:false) else {continue}
                sound.loops = cue == .reel
                clips[cue] = sound
            }
        }
        for sound in clips.values {sound.volume = Float(clamp(volume,0,1))}
    }
    func play(_ cue:Cue) {
        guard enabled, let sound = clips[cue], !sound.isPlaying else {return}
        sound.currentTime = 0
        sound.play()
    }
    func reel(_ running:Bool) {
        if running {play(.reel)} else if clips[.reel]?.isPlaying == true {clips[.reel]?.stop()}
    }
    func silence(){for sound in clips.values {sound.stop()}}
}

extension Pond {
    func refreshSky(_ date:Date = Date()) {
        skyAge = 0
        sun = light.resolve(Calendar.current.component(.hour,from:date))
        sky = weather.resolve(date)
    }
    func drawAtmosphere() {
        let colors = [0,0xffb780,0,0xf2864d,0x233f72,0x142247]
        let opacityByTime = [0.0,0.21,0,0.34,0.51,0.7]
        if sun != .day && sun != .auto && opacity>0 {
            let g = NSGraphicsContext.current!.cgContext
            g.saveGState()
            g.clip(to:bx(0,0,300,240),mask:assets.wash[0])
            fill(bx(0,0,300,240),col(colors[sun.rawValue],opacityByTime[sun.rawValue]*opacity))
            g.restoreGState()
        }
        if sky == .clear && sun.lamp {
            for i in 0..<5 {
                let s = Double(i)
                let x = 57+s*41+8*cos(s+elapsed)
                let y = 55+20*sin(s*8+elapsed*0.4)
                let a = (0.55+0.45*sin(elapsed*1.7+s*4))
                oval(bx(x-3,y-3,6,6),col(0xffbd55,a*0.24))
                oval(bx(x-1.25,y-1.25,2.5,2.5),col(0xffef9e,a))
            }
        }
    }
    func drawWeather() {
        let t = elapsed
        if sun.lamp {
            let p = Point(x:82,y:157)
            let glow = 0.9+0.07*sin(t*3)+0.03*sin(t*7)
            NSGradient(starting:col(0xffb238,0.56*glow),ending:col(0xffb238,0))?.draw(fromCenter:p,radius:1,toCenter:p,radius:58,options:[])
            art(assets.gear[3],in:bx(59,116,46,69))
            oval(bx(73,148,18,17),col(0xffed98,0.31*glow))
        }
        if sky == .snow && snow>0 {
            for i in 0..<10 {
                let x = Double(i)
                let y = 100 - 9*sin(.pi*x/9)
                oval(bx(180+x*8,y-3*snow,10,5*snow),col(0xf7fcff,0.94))
                oval(bx(73+x*8,182+2*sin(x*3)-4*snow,14,6*snow),col(0xf6fcff,0.89))
            }
        }
        if sky == .rain || sky == .snow {
            let rain = sky == .rain
            for i in 0..<(rain ? 22:17) {
                let v = Double(i)
                let speed = rain ? 1.28:0.18+0.025*sin(v)
                let f = (v*0.726+t*speed).truncatingRemainder(dividingBy:1)
                let x = 36+(v*81.7).truncatingRemainder(dividingBy:225)+(rain ? 16-28*f:11*sin(v+t))
                let p = Point(x:x,y:25+f*183)
                let a = min(1,6*min(f,1-f))
                if rain {
                    path(p,p.offset(-2.6,10),col(dark || sun.lamp ? 0xb0d9ff:0x557f9f,0.64*a),1.45)
                } else {
                    oval(bx(x-0.5,p.y+0.4,4.3,4.3),col(0x96aeca,0.53*a))
                    oval(bx(x,p.y,3.5,3.5),col(0xffffff,a))
                }
            }
        }
        if sky == .wind {
            for i in 0..<3 {
                let p = (Double(i)*0.34+t*0.16).truncatingRemainder(dividingBy:1)
                let x = 26+243*p, y = 62+40*Double(i)+14*sin(p*10+Double(i))
                let a = sin(.pi*p)
                let g = NSGraphicsContext.current!.cgContext
                g.saveGState()
                g.translateBy(x:x,y:y)
                g.rotate(by:cos(t*1.6+Double(i)))
                oval(bx(-6,-2.6,12,5.2),col(i == 1 ? 0xbb5d39:0xcf982d,0.9*a))
                path(.init(x:-8,y:0),.init(x:4,y:0),col(0x85593b,a),0.75)
                g.restoreGState()
            }
        }
    }
}
