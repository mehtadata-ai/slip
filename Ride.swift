import Foundation
struct Ride {
    var manual=false, race=false, started=false, finished=false
    var arena:Arena?,bearing=0.0,odometer=0.0,railIndex:Int?,ignoredRail:Int?
    var load=DeckLoad()
    var found=Set<Int>(),slideArmed=false
    var park=false,timed=false,rampAir=false,touchLaunch=false
    var kickWait=0.0,kicks=0,oldX=0.0,clearBonus=0
    var pushID:AnyHashable?
    var school=false, slow=true, lesson=1, popAdjust=0, flickAdjust=0
    var learned=Set<String>(),tip="",missedLate=false,weakFlick=false
    var goal:Lesson {Lesson.list[lesson]}
    var balance=Balance(),railMode:BalanceMove?
    var arcade=Arcade()
    var rate:Double {arcade.focus ? 0.38:(school && slow ? 0.55:1)}
    var popFactor:Double {1-Double(popAdjust)*0.08}
    var flickFactor:Double {1-Double(flickAdjust)*0.08}
    mutating func tune(_ delta:Int,pop:Bool){
        if pop {popAdjust=min(4,max(-4,popAdjust+delta))}
        else {flickAdjust=min(4,max(-4,flickAdjust+delta))}
    }
    var speed=0.0, x=0.0, z=0.0, vx=0.0, time=0.0
    var air=0.0, trick="", note="", flash=0.0
    var score=0, chain=0, bank=0, remaining=0.0, gates=0, passed=0, penalty=0.0
    var front:AnyHashable?, rear:AnyHashable?
    var neutral=0.0, lean=0.0, released=0.0
    var history=[(Double,CGPoint,CGPoint)]()
    var flip=0, scoop=0, nose=false, flipStart=0.0, scoopStart=0.0
    var heading=0.0,flight=Flight(),landing:Touchdown?,recovery=0.0
    // Lowest deck edge relative to a level deck. Keep the collision geometry in gameplay.
    var clearance:Double {
        max(0,height-0.45*abs(sin(pitch))-0.132*abs(sin(roll)*cos(pitch)))
    }
    var pitch:Double {air>0 ? flight.pitch:balance.pitch+atan(arena==nil ? (ramp?.slope ?? 0):incline)*cos(heading)}
    var catchCue:String {
        if recovery>0 {return "RECOVERING"}
        if air==0 {return steerSource}
        if flight.caught {return "CAUGHT"}
        if flight.requested {return "CATCH ARMED"}
        if air<0.53 {return "FLICK NOW"}
        if !flight.turning {return "LANDING"}
        if flight.catchable {return "CATCH NOW"}
        if manual && !flight.lifted {return "LIFT ONE"}
        return "ROTATING"
    }
    var combo=[String](),best=0, grace=0.0
    var keyboard=false, keyLean=0.0
    static let lines=[0.0,-2.4,1.8,3.0,-1.5,-3.0,0.6,2.8,-2.0,0.0]
    var height:Double {air>0 ? flight.altitude:balance.elevation+ground}
    var result:Double {time+penalty}
    var riding:Bool {front != nil || keyboard}
    var duration:Double {flight.duration}
    mutating func message(_ s:String){note=s;flash=1.15}
    var roll:Double {air>0 ? flight.bank.angle:balance.error*0.13}
    var yaw:Double {heading+(air>0 ? flight.spin.angle:balance.angle+load.yaw)}
    var name:String {
        if flip==0 && scoop==0{return nose ? "NOLLIE":"OLLIE"}
        var n=nose ? "NOLLIE ":""
        if flipStart>0.32 || scoopStart>0.32 {n+="LATE "}
        if abs(flip)==2 {n+="DOUBLE "}
        if scoop==0 {return n+(flip>0 ? "KICKFLIP":"HEELFLIP")}
        if flip==0 {return n+(scoop>0 ? "BS ":"FS ")+(abs(scoop)==2 ? "360 ":"")+"SHOVE-IT"}
        switch (scoop,flip>0){
        case (1,true):return n+"VARIAL FLIP"
        case (1,false):return n+"INWARD HEEL"
        case (-1,true):return n+"HARDFLIP"
        case (-1,false):return n+"VARIAL HEEL"
        case (2,true):return n+"TRE FLIP"
        case (2,false):return n+"360 INWARD HEEL"
        case (-2,true):return n+"360 HARDFLIP"
        default:return n+"LASER FLIP"
        }
    }
    mutating func build(_ f:Int,_ s:Int,_ n:Bool=false,power:Double=0.5,frontGain:Double=1,rearGain:Double=1){
        guard !finished && recovery<=0 && air<0.53 && balance.drop==0 else{return}
        let popOut=balance.locked
        if balance.active {
            endBalance(false)
            if popOut {balance=Balance()}
        }
        if air==0{
            let launchPower=load.takeoff(arcade.launch(power))
            flight=Flight(power:launchPower,nose:n);landing=nil
            rampAir=false;touchLaunch=front != nil;clearBonus=0
            if popOut {
                flight.origin=Balance.top;flight.altitude=Balance.top
                slideArmed=false
            } else if arena != nil {
                flight.origin=ground;flight.altitude=ground
                flight.initial+=max(0,speed*incline*0.55);flight.vertical=flight.initial
            } else if let r=ramp {
                flight.origin=ground;flight.altitude=ground
                flight.initial+=speed*r.slope*0.55;flight.vertical=flight.initial
            }
            missedLate=false;weakFlick=false;tip="";started=true;air=0.001;flip=0;scoop=0;nose=n
            flipStart=0;scoopStart=0;lean=0
        }
        if flip==0 && f != 0 {flip=f.signum();flipStart=air}
        if scoop==0 && s != 0 {scoop=s.signum();scoopStart=air}
        if abs(f)==2 && flip==f.signum() && air<0.34 {flip=f}
        if abs(s)==2 && scoop==s.signum() && air<0.34 {scoop=s}
        let left=flight.remaining
        flight.bank.impulse(Double(flip)*2*Double.pi,remaining:left,gain:frontGain)
        flight.spin.impulse(Double(scoop)*Double.pi,remaining:left,gain:rearGain)
        if (rampAir && !flight.turning) {return}
        if trick != name || air==0.001 {trick=name;message(arcade.perfect ? "PERFECT  /  "+trick:trick)}
    }
    var reversed=false
    mutating func swapEnds(){
        reversed.toggle()
        if pair.count==2 && air==0 {
            let id=front;front=rear;rear=id
            pair.reverse();calibrate(pair[0],pair[1])
            history=[(history.last?.0 ?? placed,pair[0],pair[1])];strength=0;lean=0
        }
    }
    var aspect=1.6
    var axis=CGPoint(x:0,y:1)
    var restFront=CGPoint(),restRear=CGPoint()
    // Measure in units of pad height. Normalized x and y have different physical scales.
    func direction(_ p:CGPoint,_ q:CGPoint)->CGPoint{
        let x=(p.x-q.x)*aspect, y=p.y-q.y
        let length=hypot(x,y)
        return length<0.04 ? axis:CGPoint(x:x/length,y:y/length)
    }
    func movement(_ p:CGPoint,_ q:CGPoint,_ dir:CGPoint)->(along:Double,across:Double,size:Double){
        let x=(p.x-q.x)*aspect,y=p.y-q.y
        return (x*dir.x+y*dir.y,x*dir.y-y*dir.x,hypot(x,y))
    }
    mutating func calibrate(_ p:CGPoint,_ q:CGPoint){
        restFront=p;restRear=q
        center=(p.x+q.x)*0.5
        axis=direction(p,q)
        neutral=(p.x-q.x)*axis.y-(p.y-q.y)*axis.x/aspect
        recenter=false
    }
    var steeringGain=1.0
    var center=0.0, steerSource="CENTER", strength=0.0, popTime=0.0
    var lastAction="Flick out along deck", placed=0.0
    var recenter=false
    var pair:[CGPoint]=[]
    mutating func input(_ incoming:[AnyHashable:CGPoint],_ now:Double){
        var pts=incoming
        if let id=pushID {
            if pts.removeValue(forKey:id)==nil {pushID=nil}
        } else if pts.count==3,let f=front,let r=rear,pts[f] != nil,pts[r] != nil,
                  let id=pts.keys.first(where:{$0 != f && $0 != r}) {
            pushID=id;pts.removeValue(forKey:id);push()
        }
        guard pts.count==2 else{
            load=DeckLoad()
            arcade.cancelCharge()
            if air>0 && flight.turning {
                flight.requested=false
                flight.lifted=pts.count<2
            }

            history=[];front=nil;rear=nil;lean=0;strength=0;pair=[];steerSource="CENTER";return
        }
        if air>0 && flight.lifted {
            flight.lifted=false
            if air>=0.40 && air<0.99 {
                flight.requested=true
                if flight.catchable {flight.attemptCatch()}
            } else {lastAction="Early catch / retap later"}
        }
        keyboard=false
        if front == nil || pts[front!] == nil || pts[rear!] == nil {
            let ids=pts.keys.sorted{
                let p=pts[$0]!,q=pts[$1]!
                return p.y==q.y ? p.x<q.x:p.y>q.y
            }
            front=ids[reversed ? 1:0];rear=ids[reversed ? 0:1];history=[];placed=now;recenter=true
            started=true
        }
        let a=pts[front!]!, b=pts[rear!]!
        pair=[a,b]
        if recenter {
            let takeoff=axis;calibrate(a,b);if air>0 {axis=takeoff}
        }
        if air>0 && arena != nil && !flight.turning {
            let d=direction(a,b)
            if abs(d.x*axis.y-d.y*axis.x)>0.64 {slideArmed=true}
        }
        let offset=(a.x+b.x)*0.5-center
        let home=direction(restFront,restRear)
        let tilt=((a.x-b.x)*home.y-(a.y-b.y)*home.x/aspect-neutral)*0.76
        let rotate=abs(tilt)>abs(offset)
        let v=rotate ? tilt:offset
        lean=air>0 ? 0:min(1,max(0,abs(v)-0.009)/0.082*steeringGain)*(v<0 ? -1:1)
        steerSource=lean==0 ? "CENTER":rotate ? "TURN":"SHIFT"
        if balance.active {
            balance.correction=lean
            lean=0

        }
        // Ignore stale jumps in the touch stream. Retain a short baseline for the first movement.
        if let h=history.last,now-h.0>0.16 || now<h.0 {
            history=[(now-0.018,h.1,h.2)]
        }
        history.removeAll{now-$0.0>0.15}
        defer{history.append((now,a,b))}
        guard recovery<=0,grace<=0,now-placed >= (air>0 ? 0.016:0.032) else{return}
        if air>=0.53 {
            if let h=history.first {
                let fm=movement(a,h.1,axis),rm=movement(b,h.2,axis)
                if max(abs(fm.across),abs(rm.across))>0.08*aspect {missedLate=true}
            }
            return
        }
        if air==0 {
            var best=0.0, nosePop=false, power=0.5
            for (t,p,q) in history {
                let dt=now-t
                guard dt>=0.012 else{continue}
                let dir=direction(p,q)
                let f=movement(a,p,dir),r=movement(b,q,dir)
                let nose=f.along > -r.along
                let travel=max(f.along,-r.along)
                let cross=abs(nose ? f.across:r.across)
                let other=nose ? r.size:f.size
                let limit=popFactor*max(manual ? 0.077:0.054,dt*(manual ? 0.77:0.51))
                guard travel>cross*0.95,other<max(0.034,travel*0.56) else{continue}
                if travel/limit>best {best=travel/limit;nosePop=nose;axis=dir
                    let velocity=travel/max(0.035,dt)
                    power=min(1,max(0,(velocity-0.45)/2.55))}
            }
            strength=min(1,best)
            if best>0.60 && best<1 && tip.isEmpty {tip="Pop a little faster or farther."}
            if best>=1 {
                build(0,0,nosePop,power:power);popTime=now;history=[]
                lastAction=nosePop ? "Nose out  /  Nollie":"Tail out  /  Ollie"
            }
            return
        }
        guard now-popTime>=0.015 else{return}
        for (t,p,q) in history {
            let dt=now-t
            guard dt>=0.016 else{continue}
            let limit=flickFactor*max(manual ? 0.085:0.066,dt*(manual ? 1.0:0.76))
            func flick(_ dx:Double,_ dy:Double)->Int{
                guard abs(dx)>limit,abs(dx)>abs(dy)*0.98 else{return 0}
                return (dx>0 ? 1 : -1)*(abs(dx)>0.205*flickFactor ? 2:1)
            }
            let fm=movement(a,p,axis),rm=movement(b,q,axis)
            if max(abs(fm.across),abs(rm.across))>aspect*0.028 {weakFlick=true}
            let f=flick(fm.across/aspect,fm.along/aspect),s=flick(rm.across/aspect,rm.along/aspect)
            if f != 0 || s != 0 {
                // Wider finger separation increases leverage. Speed is measured in real time.
                let span=hypot((p.x-q.x)*aspect,p.y-q.y)
                func gain(_ cross:Double,_ turns:Int)->Double{
                    let speed=abs(cross)/aspect/max(dt,0.045)
                    let torque=speed*min(1.3,max(0.75,span/0.40))
                    let ideal=abs(turns)==2 ? 2.35:1.55
                    let bias=min(1,max(-1,(torque-ideal)/1.45))
                    return 1+bias*(manual ? 0.195:0.105)
                }
                let fg=gain(fm.across,f),rg=gain(rm.across,s)
                build(f,s,frontGain:fg,rearGain:rg)
                lastAction=trick
                break
            }
        }
    }
    mutating func cancelContacts(){
        arcade.suspend();input([:],0);flight.lifted=false;flight.requested=false;keyboard=false;keyLean=0
    }
    mutating func step(_ dt:Double){
        guard started && !finished else{return}
        time+=dt;flash-=dt;grace-=dt
        released=riding ? 0:released+dt
        let cruise=manual ? 8.6:6.8
        recovery=max(0,recovery-dt)
        let turn=keyboard ? keyLean:lean
        let free=riding && recovery<=0 && air==0 && !balance.active
        load.tick(dt,turn,speed,free,manual && air>0 && flight.remaining<0.19)
        if load.sliding {speed=max(0,speed-dt*(4+5*load.level))}
        else if recovery>0 {speed*=exp(-2*dt)}
        else if air>0 {speed*=exp(-0.02*dt)}
        else if riding {speed=speed>cruise ? max(cruise,speed-dt*0.85):min(cruise,speed+dt*8.4)}
        else if air==0 && released>0.11 {speed=max(0,speed-dt*9.2)}
        let desired=turn*(free ? 1+0.36*load.level:1)*min(5.2,speed*0.86)
        if air>0 {vx*=exp(-0.65*dt)}
        else {vx+=((recovery>0 ? 0:desired)-vx)*(1-exp(-dt*(load.sliding ? 5:12)))}
        let old=z
        if arena != nil {freeStep(dt)} else {
        oldX=x;let previousGround=ground,previousSlope=ramp?.slope ?? 0
        x=min(4.4,max(-4.4,x+vx*dt))
        if abs(x)>=4.4 {vx=0}
        z+=speed*dt
        if park {parkStep(old,previousGround,previousSlope)}
        balanceStep(dt,old)
        }
        if air>0 {
            flight.advance(dt)
            if (park || arena != nil) && ground>0 && flight.altitude<ground {
                if ground-flight.altitude>0.14 {flight.impact=true}
                flight.elapsed=flight.duration
            }
            air=flight.phase
            if !manual && flight.turning && flight.catchable && air>=0.92 && riding && flight.bank.error<0.94 && flight.spin.error<0.79 {
                flight.attemptCatch()
            }
            if flight.remaining<1e-8 {
                let lost=touchLaunch && flight.turning && front==nil
                let grade:Touchdown=lost ? .bail:flight.grade(expert:manual)
                load.cushioned=manual && grade != .bail && load.squeeze>0 && load.level>0.24
                landing=grade
                air=0;slideArmed=false;history=[];grace=0.065;strength=0;lean=0
                if pair.count==2 {
                    calibrate(pair[0],pair[1])
                }
                if grade == .bail {
                    arcade.crash()
                    speed*=0.28;vx=0;bank=0;chain=0;remaining=0;combo=[]
                    recovery=0.48
                    tip=lost ? "Get both fingers back before landing.":flight.impact ? "Pop earlier to clear the ledge.":(!flight.caught && manual ? "Lift and retouch on CATCH NOW.":"Try a smaller flick or catch.")
                    lastAction="BAIL";message(flight.impact ? "BAIL  /  LEDGE":manual && !flight.caught ? "BAIL  /  MISSED CATCH":"BAIL  /  ROTATION")
                } else {
                    heading=(heading+Double(scoop)*Double.pi).remainder(dividingBy:2*Double.pi)
                    if grade == .rough {speed *= load.cushioned ? 0.94:0.76}
                    // A passive roll off the lip earns no free points or mastery.
                    if rampAir && !flight.turning && clearBonus==0 {
                        lastAction="ROLL AWAY";return
                    }
                    let landed=trick.replacingOccurrences(of:"LATE ",with:"")
                    if Lesson.list.contains(where:{$0.title==landed}) {learned.insert(landed)}
                    if school {tip=goal.hint(self)}
                    chain+=1;remaining=manual ? 1.6:2.6
                    let base=(rampAir && !flight.turning ? 0:100)+clearBonus+abs(flip)*150+abs(scoop)*85+(nose ? 65:0)
                    let value=(base+(flip*scoop != 0 ? 110:0)+(combo.last==trick ? 0:50))*min(chain,20)
                    combo.append(trick);if combo.count>4 {combo.removeFirst()}
                    arcade.land(landed,grade:grade,technical:flip*scoop != 0 || abs(flip)>1 || abs(scoop)>1,
                                late:flipStart>0.32 || scoopStart>0.32,manualCatch:manual && flight.caught,rolling:speed>1)
                    let points=grade == .rough ? value/2:value+arcade.style
                    lastAction=grade.rawValue+"  /  "+trick
                    bank+=points;message(trick+"  /  "+grade.rawValue+"  +"+String(points))
                }
            }
        } else if remaining>0 && !balance.active {
            remaining-=dt
            if remaining<=0 {score+=bank;best=max(best,bank);message("BANKED  +\(bank)");bank=0;chain=0;combo=[]}
        }
        if school || park || arena != nil {return}
        let n=Int((z+5)/20)
        let line=Double(n)*20-5
        if old<line && z>=line && n>0 {
            let center=Self.lines[(n-1)%10]
            if race {
                passed+=1
                if abs(x-center)<1.55 {gates+=1;message("GATE   \(gates)/10")}
                else {penalty+=3;message("MISS   +3 SEC")}
                if passed==10 {finished=true;score+=bank;bank=0}
            }else if abs(x-center)<1.32 {
                if clearance<0.25 {if air>0 {flight.impact=true}else if balance.active {endBalance(true)}else{arcade.crash()};speed*=0.38;chain=0;remaining=0;bank=0;combo=[];message("CLIPPED LEDGE")}
                else {bank+=300;message("CLEAR   +300")}
            }
        }
    }
}
