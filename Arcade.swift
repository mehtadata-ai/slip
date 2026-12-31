import Foundation

/// Immutable values for the interface. Read Ride.arcadeHUD once per displayed frame.
struct ArcadeHUD {
    let charge:Double, sweetSpot:ClosedRange<Double>, armed:Bool, inZone:Bool
    let perfect:Bool, flow:Double, focusActive:Bool, focusReady:Bool
    let timeScale:Double, stylePoints:Int, styleLabel:String
    let rotation:Double, spin:Double, catchReady:Bool
}

struct Arcade {
    static let zone=0.68...0.90
    static let drain=20.0
    private(set) var charge=0.0, holding=false, buffer=0.0
    private(set) var perfect=false, flow=0.0, focus=false
    private(set) var style=0, label="", recent=[String]()
    private var focusedJump=false
    private var bend=0.0, lastDirection=0, carving=0, interrupted=0.0
    // One award per sustained turn. Alternate directions to earn another.
    mutating func carve(_ dt:Double,lean:Double,lateral:Double,eligible:Bool){
        guard eligible && !focus else {bend=0;carving=0;interrupted=0;return}
        let sign=lean>0 ? 1:-1
        guard abs(lean)>0.18 && abs(lean)<0.86 && abs(lateral)>0.75 && lateral*lean>0 else{
            interrupted+=dt
            if interrupted>0.06 {bend=0;carving=0}
            return
        }
        interrupted=0
        if carving != sign {carving=sign;bend=0}
        bend+=dt
        if bend>=0.42 && lastDirection != sign {
            flow=min(100,flow+3);lastDirection=sign
        }
    }
    var armed:Bool {holding || buffer>0}
    var inZone:Bool {armed && Self.zone.contains(charge)}
    var ready:Bool {flow>=20}
    mutating func hold(_ down:Bool) {
        guard down != holding else{return}
        holding=down
        if down {charge=0;buffer=0}
        else {buffer=0.24}
    }
    mutating func cancelCharge(){holding=false;charge=0;buffer=0}
    mutating func suspend(){cancelCharge();focus=false}
    mutating func toggleFocus(){
        if focus {focus=false}
        else if ready {focus=true}
    }
    mutating func tick(_ wall:Double,airborne:Bool){
        if holding {charge=min(1,charge+wall/0.85)}
        else if buffer>0 {
            buffer=max(0,buffer-wall)
            if buffer==0 {charge=0}
        }
        if focus {
            if airborne {focusedJump=true}
            flow=max(0,flow-Self.drain*wall)
            if flow<0.000001 {flow=0;focus=false}
        }
    }
    mutating func launch(_ raw:Double)->Double{
        perfect=inZone
        focusedJump=focus
        style=0;label=""
        let bonus=perfect ? 0.40:charge*0.22
        cancelCharge()
        return min(1,max(0,raw)+bonus)
    }
    mutating func crash(){
        suspend();lastDirection=0;bend=0;flow=max(0,flow-25);style=0;label="BAIL";recent=[];perfect=false
    }
    mutating func land(_ name:String,grade:Touchdown,technical:Bool,late:Bool,manualCatch:Bool,rolling:Bool){
        guard grade != .bail else{crash();return}
        let fresh = !recent.contains(name)
        let repeatLast = recent.last==name
        recent.append(name)
        if recent.count>3 {recent.removeFirst()}
        guard grade == .clean else {
            flow=max(0,flow-8);if flow==0 {focus=false}
            style=0;label="ROUGH";return
        }
        var tags=[String]()
        style=0
        if perfect {style+=100;tags.append("PERFECT")}
        if fresh && recent.count>1 {style+=40;tags.append("VARIETY")}
        if late {style+=60;tags.append("LATE")}
        if manualCatch {style+=75;tags.append("CATCH")}
        if technical {style+=50;tags.append("TECH")}
        label=tags.isEmpty ? "CLEAN":tags.joined(separator:" + ")
        // Never refill from tricks that used Focus, even if it ran out before landing.
        guard rolling && !focusedJump && !focus else{return}
        let gain=repeatLast ? 2:(fresh ? 12:6)+(technical ? 5:0)+(perfect ? 6:0)+(manualCatch ? 4:0)
        flow=min(100,flow+Double(gain))
    }
}

extension Ride {
    var arcadeHUD:ArcadeHUD {
        ArcadeHUD(charge:arcade.charge,sweetSpot:Arcade.zone,armed:arcade.armed,inZone:arcade.inZone,
                  perfect:arcade.perfect,flow:arcade.flow,focusActive:arcade.focus,focusReady:arcade.ready,
                  timeScale:rate,stylePoints:arcade.style,styleLabel:arcade.label,
                  rotation:flight.bank.angle/(2 * .pi),spin:flight.spin.angle/(2 * .pi),
                  catchReady:air>0 && flight.turning && flight.catchable)
    }
    mutating func chargeButton(_ down:Bool){
        if !down {arcade.hold(false);return}
        guard started, !finished,air==0,recovery<=0,riding else{return}
        arcade.hold(true)
    }
    mutating func focusButton(){
        guard started,!finished,recovery<=0 else{return}
        if !arcade.ready && !arcade.focus {message("NEED 20 FLOW");return}
        arcade.toggleFocus()
        message(arcade.focus ? "FOCUS ON":"FOCUS OFF")
    }
    // The app passes wall seconds here. step() remains an unscaled simulation primitive.
    mutating func update(_ seconds:Double){
        guard started,!finished,seconds>0 else{return}
        var left=seconds
        while left>1e-9 && !finished {
            var wall=min(left,1.0/120)
            if timed {wall=min(wall,scoreLeft)}
            if arcade.focus {wall=min(wall,arcade.flow/Arcade.drain)}
            let scale=rate
            kickWait=max(0,kickWait-wall)
            arcade.tick(wall,airborne:air>0)
            let before=time
            let onGround=air==0
            step(wall*scale)
            arcade.carve(wall*scale,lean:lean,lateral:vx,eligible:onGround && air==0 && riding && speed>2 && recovery<=0 && abs(x)<4.35 && !finished)
            if race || timed {time=before+wall}
            if timed && scoreLeft<1e-8 {endScoreRun()}
            if finished {arcade.suspend()}
            left-=wall
        }
    }
}
