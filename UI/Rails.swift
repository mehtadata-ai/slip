import Foundation
import QuartzCore

/// Where the board will meet a rail if the player pops now, or where it is about to meet one.
/// Every limit here is one that Ride.freeStep or Ride.railContact applies.
struct RailGuide {
    enum Call {case far,left,right,wait,now,late,on,off,flip}
    var index = -1                 // feature index, or -1 for the School drill rails
    var offset=0.0                 // metres to the rider's right of the rail at the meeting point
    var half=0.30                  // how far off still locks on
    var angle=0.0                  // heading against the rail, radians. Positive points right.
    var slide=false,armed=false
    var ahead=0.0,popIn=0.0        // metres to the rail, and metres to roll before popping
    var over=0.0                   // in the air: metres short (negative) or long (positive) of the rail
    var airborne=false,call=Call.far
    /// Worth showing. A rail that is only nearby stays quiet.
    var close:Bool {
        switch call {
        case .far:return false
        case .left,.right:return ahead<9 && abs(offset)<1.3
        case .late:return abs(offset)<0.5
        default:return true
        }
    }
}

enum RailReader {
    private struct Bar {let index:Int,side:Double,along:Double,s:Double,c:Double,reach:Double}
    /// Seconds until a board at this height and climb rate falls through rail height.
    static func fall(_ h:Double,_ v:Double,to y:Double=Balance.top)->Double? {
        if h<y && v<=0 {return nil}
        let q=v*v+2*Flight.gravity*(h-y)
        return q<0 ? nil:(v+sqrt(q))/Flight.gravity
    }
    /// `lift` is the player's usual launch speed, learned from recent pops.
    static func read(_ a:Ride,lift:Double)->RailGuide? {
        guard !a.balance.locked,a.balance.drop==0,a.recovery<=0,!a.finished,a.speed>1.2 else {return nil}
        var bars=[Bar](),half=a.manual ? 0.16:0.30
        if let m=a.arena {
            for (i,f) in m.features.enumerated() where f.kind == .rail && a.ignoredRail != i {
                let q=f.local(a.x,a.z),d=a.bearing-f.angle
                bars.append(Bar(index:i,side:q.side,along:q.along,s:sin(d),c:cos(d),reach:f.length/2))
            }
        } else if a.school,a.railMode != nil {
            half=a.manual ? 0.14:0.28
            let d=atan2(a.vx,a.speed)
            bars=[Bar(index:-1,side:a.x,along:a.z-a.railStart-Balance.length/2,s:sin(d),c:cos(d),reach:Balance.length/2)]
        } else {return nil}
        let flying=a.air>0
        var best:(Double,RailGuide)?
        func offer(_ score:Double,_ g:RailGuide){if best==nil || score<best!.0 {best=(score,g)}}
        let pace=a.speed
        var climb=lift
        #if SLIP_ARCADE
        let h=a.arcadeHUD
        if h.armed {climb+=1.46*(h.inZone ? 0.40:h.charge*0.22)}
        #endif
        climb+=max(0,a.speed*(a.arena==nil ? 0:a.incline)*0.55)
        guard let t=flying ? fall(a.flight.altitude,a.flight.vertical):fall(a.ground,climb) else {return nil}
        let lead=pace*t,rise=pace*0.22
        for b in bars {
            let sign=b.c>=0 ? 1.0:-1.0
            var g=RailGuide(index:b.index,half:half,angle:atan2(sign*b.s,sign*b.c),airborne:flying)
            g.armed=a.slideArmed;g.slide=a.arena==nil ? a.railMode == .slide:a.slideArmed || abs(b.s)>0.40
            if flying {
                // Contact counts over a 10 cm drop, so the board has a short stretch in which to meet the rail.
                let end=pace*(fall(a.flight.altitude,a.flight.vertical,to:Balance.top-0.10) ?? t),frame=pace/120
                var from=lead,upto=end
                if abs(b.s)>0.0001 {let p=(-half-b.side)/b.s,q=(half-b.side)/b.s;from=max(from,min(p,q));upto=min(upto,max(p,q))} else if abs(b.side)>=half {upto=from-1}
                if abs(b.c)>0.0001 {let p=(-b.reach-b.along)/b.c,q=(b.reach-b.along)/b.c;from=max(from,min(p,q));upto=min(upto,max(p,q))} else if abs(b.along)>b.reach {upto=from-1}
                let meets=upto-from>frame,at=meets ? from:lead
                let side=b.side+at*b.s,along=b.along+at*b.c,past=abs(along)-b.reach
                guard abs(side)<1.6,past<3 else {continue}
                g.offset=side*sign;g.ahead=lead
                g.over = !meets && past>0 ? past*(along*b.c>0 ? 1:-1):0
                g.call=a.flight.turning ? .flip:meets ? .on:.off
                offer(abs(side)+max(0,past),g);continue
            }
            // Part of the straight path ahead that runs level with the rail.
            var lo=0.0,hi=14+lead
            let edge=b.reach-0.15
            if abs(b.c)>0.02 {
                let p=(-edge-b.along)/b.c,q=(edge-b.along)/b.c
                lo=max(lo,min(p,q));hi=min(hi,max(p,q))
            } else if abs(b.along)>edge {continue}
            guard hi>lo else {continue}
            let bends=abs(b.s)>0.0001,root=bends ? -b.side/b.s:lo
            let at=min(hi,max(lo,root)),off=b.side+at*b.s
            guard at<14,abs(off)<2.2 else {continue}
            g.offset=off*sign;g.ahead=at
            let m=half-(a.manual ? 0.05:0.055)
            var u=lo,v=hi,hit=lo,gone=hi
            if bends {
                let w=m/abs(b.s),k=0.15/abs(b.s)
                u=max(lo,root-w);v=min(hi,root+w);hit=max(lo,root-k);gone=min(hi,root+k)
            } else if abs(b.side)>=m {v=u-1}
            // Pops vary. Open the window a little inside the rail so a soft one still reaches it.
            if v>u {u+=min(0.7,(v-u)*0.35)}
            // On the way up the deck is still below the rail, so a pop too close clips it.
            let clips=(bends || abs(b.side)<0.15) && gone>hit && hit<rise
            g.popIn=max(0,u-lead)
            if v<=u {g.call=at>11 || lo==0 ? .far:g.offset>0 ? .left:.right}
            else if clips || lead>v {g.call = .late}
            else {g.call=lead>=u ? .now:at>12 ? .far:.wait}
            offer(abs(off)*2.2+at*0.3+(g.call == .late ? 2:0),g)
        }
        return best?.1
    }
}

/// How an attempt on a rail went wrong, measured as the board fell through rail height.
struct RailMiss {
    var index = -1,offset=0.0,over=0.0,flipped=false,half=0.30
    var cause:Cause {flipped ? .railFlip:abs(offset)>half ? .railWide:over<0 ? .railShort:over>0 ? .railLong:.railWide}
}

/// Runs the three rail lessons. Grinds and pop-outs use the School's slow repeating rail.
/// The boardslide needs a rail that reads direction, so it starts at Cold Store and resets after each try.
final class RailCoach {
    enum State {case waiting,done,failed}
    private(set) var active:Int?
    private(set) var state=[State](),streak=0,message="",life=0.0,warn=false,kick=false
    private var tried=false,again = -1.0,spent=false,rode=0.0,left=false
    var onAgain:()->Void={}
    static let count=3
    var roams:Bool {active==1}
    var teaching:Teaching {Teaching.all[Lesson.list.count+(active ?? 0)]}
    var lesson:HUDFrame.Lesson {
        let t=teaching
        return HUDFrame.Lesson(index:t.index,count:RailCoach.count,title:t.lesson.title,twist:active==1)
    }
    func start(_ i:Int){active=i;streak=0;life=0;clear()}
    func stop(){active=nil}
    private func clear(){state=Array(repeating:.waiting,count:4);tried=false;again = -1;spent=false;rode=0;left=false}
    private func say(_ s:String,_ w:Bool,_ t:Double=4.5){message=s;warn=w;life=t}
    private func won(){
        guard !spent else {return}
        spent=true;streak+=1;kick=true
        state=Array(repeating:.done,count:4)
        if streak>=3 {Logbook.shared.learned(rail:active ?? 0)}
        say(streak>=3 ? (active==2 ? "Learned. That's every rail lesson.":"Learned. Press K for the next one."):streak==1 ? "Got it. Now do it again.":"Two in a row. One more.",false,5)
        again=2.0
    }
    private func lost(_ step:Int,_ why:String){
        guard !spent else {return}
        spent=true;streak=0;if step<state.count {state[step] = .failed};say(why,true,5);again=2.2
    }
    func read(_ f:HUDFrame,_ events:[HUDEvent],_ dt:Double){
        guard let k=active else {return}
        life-=dt;kick=false
        let lockAt=k==2 ? 0:2,g=f.rail
        if f.phase == .roll && !tried && k != 2 {
            // The first step follows the player's line in real time.
            state[0]=g != nil && [.wait,.now].contains(g!.call) ? .done:.waiting
            if spent && life<=2 && !roams && g != nil {let s=streak;clear();streak=s}
        } else if f.phase == .roll && k==2 && spent && life<=2 && g != nil {clear()}
        for e in events {
            switch e {
            case .pop:
                if spent {continue}
                if k==2 {if rode>=1 {state[1] = .done;state[2] = .done;left=true}}
                else if g != nil {tried=true;state[0] = .done;state[1] = .done}
            case .railOn(let move,_):
                if k==2 && left && !spent {lost(1,"You came back down on it. Wait for yellow, then pop.");continue}
                if spent && !roams {let s=streak;clear();streak=s}
                tried=true;life=0
                if k==0 && move == .slide {state[0] = .done;state[1] = .done;lost(2,"That was a boardslide. Keep your fingers pointing along the rail.")}
                else if k==1 && move == .grind {state[0] = .done;state[1] = .done;lost(2,"That was a 50-50. Turn both fingers at the top of the jump.")}
                else {for i in 0...lockAt {state[i] = .done}}
            case .railDone(let r):
                if spent {continue}
                if r.out {if k==2 && r.metres<1 {lost(1,"Ride a full metre before you pop.")}}
                else if k==2 {lost(2,"You rode off the end. Pop as soon as the bar turns yellow.")}
                else if r.metres<3 {lost(3,"Off after \(String(format:"%.1f",r.metres)) m. Stay on for 3.")}
            case .verdict(let a):
                if spent || a.landed && (a.name==BalanceMove.grind.rawValue || a.name==BalanceMove.slide.rawValue) {continue}
                if a.cause == .balance {lost(k==2 ? 1:3,Cause.balance.fix)}
                else if k==2 && left {
                    if a.landed {won()} else {lost(3,a.cause.fix)}
                } else if k != 2 && tried {
                    if a.cause == .railHit {lost(1,a.cause.fix)}
                    else if [.railShort,.railLong,.railFlip].contains(a.cause) {lost(1,a.cause.fix)}
                    else if a.cause == .railWide {lost(0,a.cause.fix)}
                    else if a.kind != .unread {lost(2,"You cleared it without locking on. Pop on yellow, with a small flick.")}
                }
            default:break
            }
        }
        if f.phase == .grind {
            rode=f.balanceMetres
            if k==2 {if rode>=1,(f.railLeft ?? 9)<3 {state[1] = .done}}
            else if !spent && rode>=3 {won()}
        }
        // Rolled past without trying.
        if roams,!spent,!tried,f.phase == .roll,let m=f.map,m.z > -8 {lost(1,"You rolled past. Pop when the bracket turns yellow.")}
        if roams && again>0 && f.phase != .grind {again-=dt;if again<=0 {let s=streak;clear();streak=s;onAgain()}}
    }
}
