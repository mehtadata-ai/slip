import Foundation

struct Lesson {
    let title:String
    let cue:String
    let flip:Int
    let scoop:Int
    let nose:Bool
    init(_ title:String,_ cue:String,_ flip:Int=0,_ scoop:Int=0,_ nose:Bool=false){
        self.title=title;self.cue=cue;self.flip=flip;self.scoop=scoop;self.nose=nose
    }
    static let list:[Lesson]=[
        Lesson("OLLIE","R out along tail. Hold F still."),
        Lesson("KICKFLIP","Pop, then F right.",1),
        Lesson("HEELFLIP","Pop, then F left.",-1),
        Lesson("BS SHOVE-IT","Pop, then R right.",0,1),
        Lesson("FS SHOVE-IT","Pop, then R left.",0,-1),
        Lesson("NOLLIE","F out along nose. Hold R still.",0,0,true),
        Lesson("VARIAL FLIP","Pop, R right then F right.",1,1),
        Lesson("HARDFLIP","Pop, R left then F right.",1,-1),
        Lesson("VARIAL HEEL","Pop, R left then F left.",-1,-1),
        Lesson("INWARD HEEL","Pop, R right then F left.",-1,1),
        Lesson("DOUBLE KICKFLIP","Pop, then wide F right.",2),
        Lesson("DOUBLE HEELFLIP","Pop, then wide F left.",-2),
        Lesson("BS 360 SHOVE-IT","Pop, then wide R right.",0,2),
        Lesson("FS 360 SHOVE-IT","Pop, then wide R left.",0,-2),
        Lesson("TRE FLIP","Pop, wide R right then F right.",1,2),
        Lesson("LASER FLIP","Pop, wide R left then F left.",-1,-2),
        Lesson("360 HARDFLIP","Pop, wide R left then F right.",1,-2),
        Lesson("360 INWARD HEEL","Pop, wide R right then F left.",-1,2)
    ]
    func hint(_ a:Ride)->String {
        if a.nose != nose {return nose ? "Start with F toward the nose.":"Start with R toward the tail."}
        for (want,got,label) in [(scoop,a.scoop,"R"),(flip,a.flip,"F")] where want != got {
            if want==0 {return "Keep \(label) still after the pop."}
            if got==0 {
                if a.missedLate {return "Flick \(label) sooner, before landing."}
                if a.weakFlick {return "Flick \(label) faster across the deck."}
                return "Add \(label) " + (want>0 ? "right":"left") + " after the pop."
            }
            if want.signum() != got.signum() {return "Reverse the \(label) flick."}
            return abs(want)>abs(got) ? "Sweep \(label) wider and earlier.":"Shorten the \(label) flick."
        }
        return "Landed!  K for the next trick."
    }
}

struct PracticeTape {
    struct Frame {
        let time:Double
        let state:Ride
        let touches:[AnyHashable:CGPoint]
    }
    var frames=[Frame]()
    var playhead:Double?
    var index=0
    mutating func record(_ a:Ride,_ points:[AnyHashable:CGPoint],_ time:Double){
        guard playhead==nil else{return}
        if let last=frames.last, time-last.time<0.015 {return}
        var copy=a;copy.history=[]
        frames.append(Frame(time:time,state:copy,touches:points))
        while let first=frames.first, time-first.time>3.5 {frames.removeFirst()}
    }
    mutating func start(){
        guard frames.count>1 else{return}
        index=0;playhead=frames[0].time
    }
    mutating func advance(_ dt:Double)->Frame?{
        guard let t=playhead,let last=frames.last else{return nil}
        if t>last.time+0.12 {playhead=nil;return nil}
        while index+1<frames.count && frames[index+1].time<=t {index+=1}
        playhead=t+dt*0.55
        return frames[index]
    }
}
