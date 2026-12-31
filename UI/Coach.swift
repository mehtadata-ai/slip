import Foundation

// Two separate questions after every attempt: did the game read the gesture, and did the board land?
// This file reads Ride. It never changes it.

enum Cause:String,Codable,CaseIterable {
    case none,popShort,popDiagonal,otherFinger,flickFirst                 // never read
    case flickSlow,flickLate                                              // pop read, flick not
    case underTurn,overTurn,missedCatch,lostTouch,obstacle,balance        // read, not landed
    case railWide,railShort,railLong,railFlip,railHit                     // aimed at a rail, never locked on
    var title:String {
        switch self {
        case .none:return ""
        case .popShort:return "Pop flick too short"
        case .popDiagonal:return "Pop flick went sideways"
        case .otherFinger:return "Both fingers moved"
        case .flickFirst:return "Sideways flick before the pop"
        case .flickSlow:return "Flick too slow"
        case .flickLate:return "Flick too late"
        case .underTurn:return "Board stopped short"
        case .overTurn:return "Board turned too far"
        case .missedCatch:return "Missed the catch"
        case .lostTouch:return "Fingers off at landing"
        case .obstacle:return "Hit an obstacle"
        case .balance:return "Lost balance"
        case .railWide:return "Wide of the rail"
        case .railShort:return "Came down before the rail"
        case .railLong:return "Came down past the rail"
        case .railFlip:return "Still flipping at the rail"
        case .railHit:return "Hit the rail on the way up"
        }
    }
    var fix:String {
        switch self {
        case .none:return ""
        case .popShort:return "Snap the finger past the yellow line."
        case .popDiagonal:return "Flick straight out along the board, then flick sideways."
        case .otherFinger:return "Hold one finger still and flick only the other."
        case .flickFirst:return "Pop first. The sideways flick comes a moment after."
        case .flickSlow:return "Make the sideways flick quicker. It can be small."
        case .flickLate:return "Flick on the way up, while the arc is white."
        case .underTurn:return "Flick a little faster, or charge the pop for more air."
        case .overTurn:return "Ease off. A shorter flick turns the board less."
        case .missedCatch:return "Lift one finger after the flick, then touch down on yellow."
        case .lostTouch:return "Have both fingers back on the pad before the wheels touch."
        case .obstacle:return "Pop earlier, or steer around it."
        case .balance:return "Shift both fingers against the lean, in small moves."
        case .railWide:return "Steer until the board sits inside the bracket, then pop."
        case .railShort:return "Let it roll closer. Pop when the bracket turns yellow."
        case .railLong:return "Pop sooner, or flick less hard."
        case .railFlip:return "Only a plain pop locks on. Save the flip for the way off."
        case .railHit:return "Pop sooner, so the board is above the rail when it gets there."
        }
    }
    var rail:Bool {[.railWide,.railShort,.railLong,.railFlip,.railHit].contains(self)}
    var unread:Bool {[.popShort,.popDiagonal,.otherFinger,.flickFirst].contains(self)}
}

struct Attempt {
    enum Kind {case clean,rough,bailed,partial,unread}
    var kind=Kind.clean,name="",cause=Cause.none
    var reach=1.0                    // unread: how much of the needed flick was made
    var tilt=0.0,twist=0.0           // radians away from level and straight at touchdown
    var turned=0,needed=0            // degrees, for flips or spins
    var points=0
    var offset=0.0,over=0.0          // rail attempts: metres wide, and metres short or long
    var read:Bool {kind != .unread}
    var landed:Bool {kind == .clean || kind == .rough || kind == .partial}
}

extension Attempt {
    /// Judge the touchdown between two frames.
    init(landing a:Ride,points:Int){
        self.init()
        name=a.trick;self.points=points
        let b=a.flight.bank,s=a.flight.spin
        func off(_ r:Rotor)->Double {(r.angle-r.target)*(r.target<0 ? -1:1)}
        tilt=b.angle-b.target;twist=s.angle-s.target
        let useSpin=b.target==0 || (s.target != 0 && s.error>b.error)
        let r=useSpin ? s:b
        turned=Int((abs(r.angle)*180/Double.pi).rounded());needed=Int((abs(r.target)*180/Double.pi).rounded())
        switch a.landing {
        case .bail?:
            kind = .bailed
            if a.flight.impact {cause = .obstacle}
            else if a.touchLaunch && a.flight.turning && a.front==nil {cause = .lostTouch}
            else if a.manual && a.flight.turning && !a.flight.caught {cause = .missedCatch}
            else {cause=off(r)<0 ? .underTurn:.overTurn}
        case .rough?:kind = .rough;cause=off(r)<0 ? .underTurn:.overTurn
        default:kind = .clean
        }
        if kind != .bailed && a.flip==0 && a.scoop==0 && !a.rampAir && (a.missedLate || a.weakFlick) {
            kind = .partial;cause=a.missedLate ? .flickLate:.flickSlow
        }
    }
}

/// Watches the fingers on the ground for flicks that were clearly meant but never became a pop.
/// Limits mirror Ride.input so the percentage shown is the real one.
struct GestureWatch {
    private var past=[(t:Double,f:CGPoint,r:CGPoint)](),quiet=0.0,settle=0.0,placed = -1.0
    private var best:(at:Double,reach:Double,cause:Cause)?
    mutating func reset(){past=[];best=nil;quiet=0;settle=0}
    mutating func read(_ a:Ride,_ now:Double)->Attempt? {
        guard a.air==0,a.recovery<=0,a.pair.count==2,!a.balance.active,a.pushID==nil,!a.finished else {
            past=[];best=nil;quiet=now+0.24;settle=now+0.75;return nil
        }
        if a.placed != placed {placed=a.placed;past=[];best=nil;quiet=max(quiet,now+0.16)}
        let F=a.pair[0],R=a.pair[1]
        past.removeAll{now-$0.t>0.16}
        defer {past.append((now,F,R))}
        guard now>quiet else {return nil}
        for h in past where now-h.t>=0.028 {
            let dt=now-h.t,dir=a.direction(h.f,h.r),f=a.movement(F,h.f,dir),r=a.movement(R,h.r,dir)
            let nose=f.along > -r.along,out=max(f.along,-r.along),mover=nose ? f:r,other=nose ? r:f
            let limit=a.popFactor*max(a.manual ? 0.077:0.054,dt*(a.manual ? 0.77:0.51))
            // Fingers travelling together are steering, not a trick.
            let dot=f.along*r.along+f.across*r.across,together=dot>0.45*f.size*r.size && min(f.size,r.size)>0.35*max(f.size,r.size)
            if together {continue}
            let side=max(abs(f.across),abs(r.across)),still=abs(f.across)>abs(r.across) ? r.size:f.size
            var found:(Double,Cause)?
            // After a landing the flicking finger slides back to rest. That isn't a new attempt.
            if now>settle && side>0.066*a.flickFactor*a.aspect && still<side*0.4 && out<side*0.35 {found=(1,.flickFirst)}
            else if out>limit*0.45 {
                if abs(mover.across)>out*1.05 {found=(min(1,out/limit),.popDiagonal)}
                else if other.size>max(0.034,out*0.56) {found=(min(1,out/limit),.otherFinger)}
                else if out<limit {found=(out/limit,.popShort)}
            }
            if let q=found,q.0>=(best?.reach ?? 0) {best=(now,q.0,q.1)}
        }
        // Wait for the finger to stop, so a slow start is not called a miss.
        if let b=best,now-b.at>0.13 {
            best=nil;quiet=now+0.65
            guard b.reach>0.52 else {return nil}
            var x=Attempt();x.kind = .unread;x.cause=b.cause;x.reach=b.reach
            return x
        }
        return nil
    }
}
