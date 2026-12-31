import Foundation

enum Touchdown:String { case clean="CLEAN", rough="ROUGH", bail="BAIL" }

// Angles are radians. Integrate linear angular drag exactly over each step.
struct Rotor {
    var angle=0.0, omega=0.0, target=0.0
    static let drag=1.75
    func coast(_ seconds:Double)->Double { -expm1(-Self.drag*seconds)/Self.drag }
    mutating func impulse(_ goal:Double, remaining:Double, gain:Double){
        let delta=goal-target
        guard delta != 0 else{return}
        omega+=delta*gain/coast(max(0.04,remaining))
        target=goal
    }
    mutating func advance(_ dt:Double){
        angle+=omega*coast(dt)
        omega*=exp(-Self.drag*dt)
    }
    // A catch applies a braking impulse. It cannot salvage an upside-down board.
    mutating func brake(_ remaining:Double){
        let desired=(target-angle)/coast(max(remaining,0.025))
        omega=desired*0.85+omega*0.15
    }
    var error:Double {abs(angle-target)}
}

struct Flight {
    static let gravity=9.81
    var origin=0.0
    var elapsed=0.0, initial=3.65, vertical=3.65, altitude=0.0
    var bank=Rotor(),spin=Rotor()
    var pitch=0.0,pitchRate=0.0
    var caught=false, lifted=false, requested=false, impact=false
    var duration:Double {(initial+sqrt(initial*initial+2*Self.gravity*origin))/Self.gravity}
    var remaining:Double {max(0,duration-elapsed)}
    var phase:Double {min(1,elapsed/duration)}
    var turning:Bool {bank.target != 0 || spin.target != 0}
    var peak:Double {origin+initial*initial/(2*Self.gravity)}
    var catchable:Bool {phase>=0.53 && phase<0.99 && !caught && bank.error<1.40 && spin.error<1.12}
    init(power:Double=0.5,nose:Bool=false){
        initial=2.92+1.46*min(1,max(0,power));vertical=initial
        pitchRate=(nose ? -1:1)*initial*1.7
    }
    mutating func advance(_ interval:Double){
        let dt=min(interval,remaining)
        altitude=max(0,altitude+vertical*dt-0.5*Self.gravity*dt*dt)
        vertical-=Self.gravity*dt
        bank.advance(dt);spin.advance(dt)
        // Analytic damped pitch response to pushing down the nose or tail.
        elapsed+=dt
        pitch=pitchRate*exp(-5*elapsed)*sin(8*elapsed)/8
        if requested && catchable {attemptCatch()}
    }
    mutating func attemptCatch(){
        guard catchable else{return}
        bank.brake(remaining);spin.brake(remaining)
        caught=true;requested=false
    }
    func grade(expert:Bool)->Touchdown{
        if impact || (expert && turning && !caught) {return .bail}
        if bank.error>0.61 || spin.error>0.49 || hypot(bank.error,spin.error)>0.68 {return .bail}
        if bank.error>0.24 || spin.error>0.22 {return .rough}
        return .clean
    }
}

// Ground balance and optional Skate School rails.

enum BalanceMove:String {
    case tail="MANUAL",nose="NOSE MANUAL",grind="50-50",slide="BOARDSLIDE"
    var rail:Bool {self == .grind || self == .slide}
}
struct Balance {
    static let first=12.0, spacing=26.0, length=10.0, top=0.26
    var move:BalanceMove?
    var error=0.0,velocity=0.0,elapsed=0.0,distance=0.0,correction=0.0
    var end=0.0,drop=0.0,slideOut=false
    var active:Bool {move != nil}
    var locked:Bool {move?.rail==true}
    var pitch:Double {
        guard let move=move,!move.rail else{return 0}
        return (move == .nose ? -1:1)*min(1,elapsed*7)*(0.16+0.09*error)
    }
    var elevation:Double {
        if locked {return Self.top}
        if drop>0 {return max(0,Self.top-0.5*9.81*drop*drop)}
        return abs(sin(pitch))*0.286
    }
    var angle:Double {
        if move == .slide {return min(1,elapsed*6)*Double.pi/2}
        return slideOut && drop>0 ? max(0,1-drop*5)*Double.pi/2:0
    }
    var pending:Int {Int(distance*(locked ? 75:40))}
    mutating func advance(_ dt:Double,_ metres:Double,_ expert:Bool){
        elapsed+=dt;distance+=metres
        let drive=sin(elapsed*4.4)*0.62+0.37
        let gravity=(expert ? 4.1:2.6)+min(2,elapsed*0.22)
        velocity+=(gravity*error+drive+6.2*correction-velocity*2.7)*dt
        error+=velocity*dt
    }
}
extension Ride {
    var railStart:Double {
        let first=park ? Park.rail:Balance.first
        return first+max(0,floor((z-first+railSpacing-Balance.length)/railSpacing))*railSpacing
    }
    var railDistance:Double {railStart-z}
    mutating func toggleManual(_ nose:Bool){
        guard air==0,recovery<=0,!race,!finished,!balance.locked,balance.drop==0 else{return}
        if balance.active {endBalance(false);return}
        guard riding,speed>1 else{message("ROLL FIRST");return}
        balance=Balance(move:nose ? .nose:.tail)
        if pair.count==2 {calibrate(pair[0],pair[1])}
        history=[];lean=0
        message(balance.move!.rawValue)
    }
    mutating func endBalance(_ failed:Bool){
        guard let move=balance.move else{return}
        let old=balance
        balance=Balance()
        if move.rail {
            ignoredRail=railIndex;railIndex=nil;balance.drop=0.0001;balance.slideOut=move == .slide
            // Clear the rail laterally on a dismount before its end.
            if arena != nil && old.distance<old.end {
                bearing += old.correction < -0.08 ? -0.22:0.22
            }
        }
        if failed {
            recovery=0.48;speed*=0.28;vx=0;landing = .bail
            chain=0;combo=[];bank=0;remaining=0;arcade.crash()
            message("BAIL  /  BALANCE")
        }else if old.distance>=1 {
            chain+=1
            let points=old.pending*min(20,chain)
            bank+=points;remaining=manual ? 1.6:2.6
            combo.append(move.rawValue);if combo.count>4 {combo.removeFirst()}
            message(move.rawValue+"  +"+String(points))
        }else {message("HOLD FOR 1 M")}
        if pair.count==2 {calibrate(pair[0],pair[1])}
        history=[];lean=0
    }
    mutating func railContact(_ old:Double){
        guard school || park,let mode=park ? BalanceMove.grind:railMode,!balance.locked,balance.drop==0,recovery<=0 else{return}
        let start=railStart
        guard z>=start && z<start+Balance.length else{return}
        if old<start && abs(x)<0.17 && clearance<Balance.top {
            if air>0 {flight.impact=true}
            else {
                if balance.active {endBalance(true)}
                else {arcade.crash();speed*=0.35;bank=0;remaining=0;chain=0;combo=[];recovery=0.35}
                message("RAIL HIT  /  POP EARLIER")
            }
            return
        }
        guard air>0,flight.vertical<0,flight.altitude<=Balance.top,!flight.impact,
              abs(x)<(manual ? 0.14:0.28),abs(vx)<2.1,riding,
              !flight.turning else{return}
        balance=Balance(move:mode,end:start+Balance.length)
        air=0;landing=nil;x=0;vx=0;lean=0;history=[]
        if pair.count==2 {calibrate(pair[0],pair[1])}
        message(mode.rawValue)
    }
    mutating func balanceStep(_ dt:Double,_ old:Double,_ metres:Double?=nil){
        if balance.drop>0 {
            balance.drop+=dt
            if balance.elevation<=0 {balance.drop=0;balance.slideOut=false}
        }
        if arena==nil {railContact(old)}
        guard balance.active else{return}
        if balance.locked {if arena==nil {x=0};vx=0}
        if balance.locked && load.level>0 {
            balance.velocity *= exp(-dt*4*load.grip)
            speed=max(0,speed-dt*(0.4*load.level+13*max(0,load.level-0.68)))
        }
        balance.advance(dt,metres ?? (z-old),manual)
        if abs(balance.error)>=1 {endBalance(true)}
        else if !riding || speed<0.8 || (balance.locked && (arena==nil ? z:balance.distance)>=balance.end) {endBalance(false)}
    }
}
