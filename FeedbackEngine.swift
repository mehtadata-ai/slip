import Foundation

// AppKit supplies three discrete clicks. Vary rhythm, never request continuous vibration.
enum Pulse:Equatable {case tick,knock,snap}
struct FeedbackEngine {
    private var queue=[(Double,Pulse)](),distance=0.0,cooldown=0.0
    private var prior:Ride?
    mutating func sample(_ a:Ride,_ dt:Double)->Pulse? {
        defer {prior=a}
        guard let p=prior,a.started,!a.finished else{queue=[];return nil}
        cooldown-=dt
        for i in queue.indices {queue[i].0-=dt}
        func pattern(_ sequence:[Pulse],_ interval:Double,_ delay:Double=0){
            queue=sequence.enumerated().map{(delay+Double($0.offset)*interval,$0.element)}
            distance=0
        }
        // Shell already plays an initial hit on takeoff, catch, bail and touchdown.
        if a.recovery>0 && p.recovery<=0 {pattern([.snap,.knock,.tick],0.104,0.082)}
        else if a.found.count>p.found.count {pattern([.tick,.snap,.tick],0.12)}
        else if a.balance.locked && !p.balance.locked {pattern(a.balance.move == .slide ? [.snap,.tick]:[.knock,.knock],0.075)}
        else if a.air>0 && p.air==0 {pattern(a.rampAir || p.balance.locked ? [.tick,.snap]:[],0.09,0.08)}
        else if a.air==0 && p.air>0 {
            if a.load.cushioned {pattern([.tick],0,0.115)}
            else if a.landing == .rough {pattern([.knock,.tick],0.095,0.09)}
            else if a.flip != 0 && a.scoop != 0 {pattern([.tick,.snap],0.085,0.075)}
            else if a.flip != 0 {pattern([.tick],0,0.075)}
            else if a.scoop != 0 {pattern([.snap],0,0.125)}
            else {pattern([],0)}
        } else if a.air>0 && a.flip != p.flip {pattern(abs(a.flip)>1 ? [.tick,.tick]:[.tick],0.07)}
        else if a.air>0 && a.scoop != p.scoop {pattern([.knock],0)}
        else if a.load.sliding && !p.load.sliding {pattern([.snap,.tick],0.085)}
        else if a.balance.locked && a.load.grip>0.8 && p.load.grip<=0.8 {pattern([.tick],0)}
        else if a.air==0 && a.incline != 0 && p.incline==0 {pattern([.tick,.knock],0.085)}
        else if a.air==0 && a.speed>0.8 && a.recovery<=0 && queue.isEmpty {
            distance+=hypot(a.x-p.x,a.z-p.z)
            let gap=a.load.sliding ? 0.72:[4.2,2.6,1.15,0.82][a.terrain.rawValue]
            if distance>=gap && cooldown<=0 {
                if a.load.sliding {pattern([.snap],0)} else {switch a.terrain {
                case .concrete:pattern([.tick],0)
                case .wood:pattern([.knock,.tick],0.092)
                case .pavers:pattern([.knock],0)
                case .steel:pattern([a.load.level>0.68 ? .knock:a.balance.move == .slide ? .snap:.tick],0)}
                }
            }
        }
        guard cooldown<=0,let first=queue.first,first.0<=0 else{return nil}
        queue.removeFirst();cooldown=0.062
        return first.1
    }
}
