import Foundation

/// Rides the menu background. It uses the public Ride API and never touches scores or saves.
struct MenuPilot {
    var ride=Ride(),scene="title",clock=0.0,lastPop=0.0
    /// Park previews ride a real line: roll in, pop, grind, flip out. Rail index and run-up in metres.
    private static let lines:[(Int,Double)]=[(1,6),(1,8),(0,8),(2,6)]
    private var park = -1,stop=0.0
    private mutating func roll(_ id:Int){
        let m=Parks.all[id],q=MenuPilot.lines[id],f=m.features[q.0],s=f.length/2+q.1
        ride=Ride();ride.park=true;ride.started=true;ride.keyboard=true;ride.speed=6.8;ride.arena=m
        ride.bearing=f.angle;ride.x=f.x-sin(f.angle)*s;ride.z=f.z-cos(f.angle)*s;stop=s+f.length/2+5;park=id
    }
    private mutating func tour(_ dt:Double){
        var left=dt*0.72
        while left>0 {
            let h=min(left,1/120.0);left-=h
            if ride.balance.active {ride.balance.correction = -clamp(ride.balance.error*3+ride.balance.velocity*1.2,-1,1)}
            if ride.balance.locked && ride.balance.end-ride.balance.distance<1.1 {ride.build(park%2==0 ? 1:0,park%2,power:0.7)}
            else if ride.air==0,!ride.balance.locked,let g=RailReader.read(ride,lift:3.65),g.call == .now {ride.build(0,0,power:0.5)}
            ride.step(h)
        }
        if ride.odometer>stop || ride.recovery>0 {roll(park)}
    }
    init(){prime()}
    private mutating func prime(){
        ride=Ride();ride.school=true;ride.slow=false;ride.started=true;ride.keyboard=true;ride.speed=6.8
    }
    mutating func show(_ s:String){
        let was=scene;scene=s
        if s.hasPrefix("arena"),let i=Int(s.dropFirst(5)) {roll(i);return}
        if ride.arena != nil {prime()}
        ride.park=s=="park" || s=="attack"
        ride.school=s != "free" && s != "trial" && !ride.park;ride.race=s=="trial"
        if s != "workshop" && ride.air>0 && was=="workshop" {ride.air=0;ride.flight=Flight();ride.speed=6.8}
        if ride.race {ride.passed=0;ride.finished=false;ride.z=ride.z.truncatingRemainder(dividingBy:20);ride.x=0}
    }
    mutating func step(_ dt:Double){
        clock+=dt
        if scene.hasPrefix("arena") {tour(dt);return}
        if scene=="workshop" {Showroom.pose(&ride,dt);return}
        let cruise=scene=="free" || scene=="trial" || ride.park
        // Finish any jump at full speed, or the board hangs out of frame.
        var left=dt*(cruise || ride.air>0 && scene != "tricks" ? 0.8:0.32)
        // Leave room for the ledge or gate ahead, then steer along the street.
        let ahead=(ride.z-15)/20,n=max(0,Int(ahead.rounded(.up)))
        let line=Ride.lines[n%10],gap=Double(n)*20+15-ride.z
        let goal=scene=="trial" ? line:cruise ? line*0.6:0
        ride.keyLean=ride.air>0 ? 0:clamp((goal-ride.x)*1.1,-0.8,0.8)
        ride.keyboard=true
        if ride.air==0 && scene=="free" && gap>1.7 && gap<2.5 && ride.recovery<=0 {ride.build(n%3==0 ? 1:0,n%3==1 ? 1:0,power:0.8)}
        if ride.park {
            // Follow a line that takes the ramps, clears a barrier and rides past the rail.
            let z=ride.parkZ,goal=z<14 ? 0.0:z<26 ? 2.8:z<48 ? 0.9:z<56 ? -2.6:1.4
            ride.keyLean=ride.air>0 ? 0:clamp((goal-ride.x)*1.0,-0.8,0.8)
            for b in Park.barriers where ride.air==0 && abs(ride.x-b.x)<b.width/2+0.3 && b.z-z>1.5 && b.z-z<2.3 && ride.recovery<=0 {ride.build(b.z>60 ? 1:0,0,power:0.9)}
            ride.speed=max(ride.speed,5.6)
        }
        if scene=="tricks" && ride.air==0 && clock-lastPop>2.6 {lastPop=clock;ride.build(1,0,power:0.9)}
        while left>0 {let h=min(left,1/120.0);ride.step(h);left-=h}
        if ride.finished {ride.finished=false;ride.passed=0;ride.z=0}
        if ride.z>4000 {ride.z=0}
    }
}

/// Plays the game by moving two imaginary fingers, so the HUD shows genuine recognition and scoring.
final class FingerPilot {
    private var t0 = -1.0,rest=0.0,n=0,charging=false
    static let set:[(Int,Int,Bool)]=[(1,0,false),(0,1,false),(1,1,false),(0,0,false),(1,2,false),(-1,0,false),(0,0,true),(1,-1,false),(2,0,false)]
    var plan=FingerPilot.set
    func fingers(_ a:inout Ride,_ now:Double,_ dt:Double)->[AnyHashable:CGPoint] {
        let base=(CGPoint(x:0.43,y:0.72),CGPoint(x:0.55,y:0.32))
        if a.air==0 && a.recovery<=0 && t0<0 {rest+=dt}
        let step=plan[n%plan.count],arcade=n%2==0
        if rest>0.62 && !charging && t0<0 {
            charging=true
            #if SLIP_ARCADE
            if arcade {a.chargeButton(true)}
            #endif
        }
        var ready=rest>1.32
        #if SLIP_BALANCE
        if a.railMode != nil {ready=rest>0.1 && a.railDistance>1.2 && a.railDistance<2.3}
        #endif
        if ready && t0<0 {t0=now}
        var f=base.0,r=base.1
        var sway=t0<0 ? 0.022*sin(now*1.7):0.0
        #if SLIP_BALANCE
        if a.railMode != nil {sway=t0<0 ? clamp(-a.x*0.09-a.vx*0.02,-0.06,0.06):0}
        #endif
        f.x+=sway;r.x+=sway
        #if SLIP_BALANCE
        if a.balance.active {
            let s = -clamp(a.balance.error*0.09+a.balance.velocity*0.045,-0.08,0.08)
            t0 = -1;rest=0.3;charging=false
            return [1:CGPoint(x:base.0.x+s,y:base.0.y),2:CGPoint(x:base.1.x+s,y:base.1.y)]
        }
        #endif
        guard t0>=0 else {return [1:f,2:r]}
        let t=now-t0,back=1-smooth((t-0.30)/0.16)
        // Along and across the deck, in pad-height units.
        let ax=(base.0.x-base.1.x)*a.aspect,ay=base.0.y-base.1.y,k=hypot(ax,ay),ux=ax/k,uy=ay/k
        func move(_ p:CGPoint,_ along:Double,_ across:Double)->CGPoint {
            CGPoint(x:p.x+(ux*along+uy*across)/a.aspect,y:p.y+uy*along-ux*across)
        }
        let pop=0.15*clamp(t/0.06)*back,go=clamp((t-0.10)/0.07)*back
        func reach(_ v:Int)->Double {v==0 ? 0:(v>0 ? 1:-1)*(abs(v)==2 ? 0.42:0.21)*go}
        f=move(base.0,step.2 ? pop:0,reach(step.0));r=move(base.1,step.2 ? 0:-pop,reach(step.1))
        if t>0.7 && a.air==0 {t0 = -1;rest=0;n+=1;charging=false}
        return [1:f,2:r]
    }
}
