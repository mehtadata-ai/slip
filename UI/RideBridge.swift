import Foundation

/// Turns two consecutive Ride snapshots into interface state and events.
/// This is the only file to touch when gameplay changes its model.
struct RideBridge {
    private var prev:Ride?
    private var watch=GestureWatch(),before=0.0
    private var lift=3.45,aim:RailGuide?,miss:RailMiss?,struck=false,fell=false,under = -1
    var best=0
    mutating func reset(){prev=nil;watch.reset();aim=nil;miss=nil;struck=false;under = -1}

    mutating func read(_ a:Ride,_ points:[AnyHashable:CGPoint])->(HUDFrame,[HUDEvent]) {
        var f=HUDFrame(),events=[HUDEvent]()
        f.phase=a.recovery>0 ? .bail:a.air>0 ? .air:a.started && a.speed>0.1 ? .roll:.idle
        #if SLIP_BALANCE
        if let move=a.balance.move {
            f.phase=move.rail ? .grind:.manual
            f.balance=a.balance.error;f.balanceName=move.rawValue;f.balanceMetres=a.balance.distance
            f.balancePoints=a.balance.pending*min(20,a.chain+1)
        }
        #endif
        if a.balance.locked {
            f.railLength=a.arena==nil ? Balance.length:a.balance.end
            f.railLeft=max(0,a.arena==nil ? a.balance.end-a.z:a.balance.end-a.balance.distance)
        } else {f.rail=RailReader.read(a,lift:lift)}
        if let m=a.arena {f.map=HUDFrame.Map(arena:m,x:a.x,z:a.z,bearing:a.bearing,found:a.found,timed:a.timed)}
        f.time=a.time;f.clock=a.time;f.flip=a.flip;f.scoop=a.scoop;f.nose=a.nose
        if a.timed {f.timeLeft=a.scoreLeft}
        f.score=a.score;f.pending=a.bank;f.chain=a.chain
        f.comboLeft=clamp(a.remaining/(a.manual ? 1.6:2.6));f.comboHeld=a.air>0
        f.kmh=a.speed*3.6
        f.trick=a.trick;f.line=a.combo
        f.air=a.air;f.height=a.height;f.peak=a.air>0 ? a.flight.peak:0.6
        if a.air>0 {
            let turning=a.flight.turning
            f.catching = !turning ? .none:a.flight.caught ? .caught:a.flight.requested ? .armed:a.flight.catchable ? .now:.wait
            f.bankGoal=abs(a.flip);f.spinGoal=Double(abs(a.scoop))/2
            f.bank=abs(a.flight.bank.angle)/(2*Double.pi)
            f.spin=abs(a.flight.spin.angle)/(2*Double.pi)
        }
        if a.timed {f.race=HUDFrame.Race(time:a.scoreLeft,gate:0,total:0)}
        if a.race {f.race=HUDFrame.Race(time:a.result,gate:a.gates,total:10)}
        if a.school {
            var l=HUDFrame.Lesson(index:a.lesson,count:Lesson.list.count,title:a.goal.title,cue:a.goal.cue,tip:a.tip,
                flip:a.goal.flip,scoop:a.goal.scoop,nose:a.goal.nose)
            #if SLIP_BALANCE
            if let rail=a.railMode {
                l.drill="Rail practice";l.title=rail.rawValue
                l.cue="Pop onto the rail and keep both fingers down.";
                let d=a.railDistance
                l.tip=a.balance.locked ? "Shift against the lean to stay level.":d<0 ? "Next rail coming up.":d<3 && d>0.65 ? "Pop now.":String(format:"Rail in %.0f m",d)
                l.flip=0;l.scoop=0;l.nose=false
            }
            #endif
            f.lesson=l
        }
        f.timeScale=a.rate
        #if SLIP_ARCADE
        let h=a.arcadeHUD
        if h.armed {f.charge=h.charge}
        f.sweet=h.sweetSpot;f.inZone=h.inZone
        f.flow=h.flow/100;f.focusReady=h.focusReady;f.focusActive=h.focusActive
        #endif

        var pad=PadFrame()
        pad.aspect=a.aspect
        pad.front=a.front.flatMap{points[$0]};pad.rear=a.rear.flatMap{points[$0]}
        pad.push=a.pushID.flatMap{points[$0]};pad.pushWait=clamp(a.kickWait/0.38)
        pad.extra=points.filter{$0.key != a.front && $0.key != a.rear && $0.key != a.pushID}.map{$0.value}
        pad.steer=a.keyboard ? a.keyLean:a.lean;pad.steerSource=a.steerSource
        pad.centre=a.center;pad.travel=a.air==0 ? a.strength:0
        pad.popDistance=a.popFactor*(a.manual ? 0.077:0.054)
        pad.flip=a.air>0 ? a.flip:0;pad.scoop=a.air>0 ? a.scoop:0;pad.airborne=a.air>0
        f.pad=pad

        var onRail=false
        #if SLIP_BALANCE
        onRail=a.balance.locked
        #endif
        if let p=prev, a.time>=p.time {
            if a.kicks>p.kicks {events.append(.push((a.speed-p.speed)*3.6))}
            else if a.pushID != nil && p.pushID==nil {
                events.append(.pushRefused(a.air>0 ? "Push on the ground":a.balance.active ? "No pushing while balancing":a.recovery>0 ? "Find your feet first":a.speed>=12.9 ? "Already at top speed":"Too soon to push again"))
            }
            events+=roam(p,a,f)
            if (a.park || a.arena != nil) && a.recovery>0 && p.recovery==0 && p.air==0 && !p.balance.active {var v=Attempt();v.kind = .bailed;v.cause = .obstacle;v.name="Rolling";events.append(.verdict(v));events.append(.bail("Obstacle hit"))}
            if p.air==0 && a.air>0 {
                var perfect=false
                #if SLIP_ARCADE
                perfect=a.arcade.perfect
                #endif
                events.append(.pop(perfect:perfect));events.append(.trick(a.trick))
            } else if a.air>0 && p.trick != a.trick {events.append(.trick(a.trick))}
            #if SLIP_BALANCE
            if let was=p.balance.move,a.balance.move==nil {
                if a.recovery>0 {var v=Attempt();v.kind = .bailed;v.cause = .balance;v.name=was.rawValue;events.append(.verdict(v));events.append(.bail("Lost your balance."))}
                else if a.chain>p.chain {var v=Attempt();v.name=was.rawValue;v.points=max(0,a.bank-p.bank);events.append(.verdict(v))
                    if !was.rail {events.append(.landed(name:was.rawValue,clean:true,points:v.points,style:""))}
                }
                if was.rail && a.recovery==0 {events.append(.railDone(RailRide(index:p.railIndex ?? -1,move:was,metres:p.balance.distance,points:max(0,a.bank-p.bank),out:a.air>0)))}
            }
            #endif
            if !p.flight.caught && a.flight.caught && a.air>0 {events.append(.caught)}
            if p.air>0 && a.air==0 && !onRail && (a.landing == .bail || !a.rampAir || a.flight.turning || a.clearBonus>0) {
                var v=Attempt(landing:a,points:max(0,a.bank-p.bank))
                if v.cause == .obstacle && struck {v.cause=fell ? .railShort:.railHit}
                // Landing beside a rail you were aiming at isn't a clean run at it.
                if let m=miss,v.landed,!m.flipped,abs(m.offset)<1.1 {v.kind = .partial;v.cause=m.cause;v.offset=m.offset;v.over=m.over}
                miss=nil;struck=false
                events.append(.verdict(v))
                if a.landing == .bail {events.append(.bail(v.cause.title))}
                else {
                    var style=""
                    #if SLIP_ARCADE
                    style=a.arcade.style>0 ? a.arcade.label:""
                    #endif
                    events.append(.landed(name:a.trick,clean:a.landing == .clean,points:max(0,a.bank-p.bank),style:style))
                }
            } else if a.bank>p.bank && a.chain==p.chain {events.append(.bonus("CLEAR",a.bank-p.bank))}
            else if p.bank>0 && a.bank==0 && a.score==p.score && a.recovery==0 && p.air==0 {events.append(.bail("Clipped the ledge."))}
            if a.gates>p.gates {events.append(.bonus("GATE \(a.gates)",0))}
            else if a.passed>p.passed {events.append(.bail("Missed gate, 3 seconds added."))}
            if a.score>p.score {
                let won=a.score-p.score
                events.append(.banked(won))
                if won>best {if best>0 {events.append(.best(won))};best=won}
            }
            // A flick that started but never crossed the line.
            if p.strength>0.55 && a.strength==0 && a.air==0 && p.air==0 && a.pair.count==2 {
                _=p.strength      // GestureWatch explains these
            }
            for name in a.learned.subtracting(p.learned) {
                events.append(.discovered(name,a.learned.count,Lesson.list.count))
            }
        }
        aim=f.rail
        let now=ProcessInfo.processInfo.systemUptime
        if prev != nil,a.time>=before,let v=watch.read(a,now) {events.append(.verdict(v))}
        before=a.time
        prev=a
        return (f,events)
    }

    /// Events that only exist around rails and in the free-roam parks.
    private mutating func roam(_ p:Ride,_ a:Ride,_ f:HUDFrame)->[HUDEvent] {
        var out=[HUDEvent]()
        if a.balance.locked && !p.balance.locked {miss=nil;struck=false;out.append(.railOn(a.balance.move!,a.railIndex ?? -1))}
        if p.air==0 && a.air>0 {
            miss=nil;struck=false
            // Learn how hard this player pops, so the marker shows where their jump will come down.
            if a.touchLaunch && !a.rampAir && a.flight.origin==0 {lift+=(min(4.4,max(3.0,a.flight.initial))-lift)*0.3}
        }
        // The moment it fell through rail height, while aimed at one.
        if a.air>0,p.air>0,a.flight.vertical<0,p.flight.altitude>Balance.top,a.flight.altitude<=Balance.top,!a.balance.locked,let g=aim,g.airborne,g.call != .on {
            miss=RailMiss(index:g.index,offset:g.offset,over:g.over,flipped:g.call == .flip,half:g.half)
        }
        if a.flight.impact && !p.flight.impact && a.air>0 {
            fell=a.flight.vertical<0
            struck=a.arena?.features.contains{$0.kind == .rail && abs($0.local(a.x,a.z).side)<0.3 && abs($0.local(a.x,a.z).along)<$0.length/2+0.3} ?? (a.railMode != nil)
        }
        guard let m=a.arena,p.arena?.id==m.id else {return out}
        for i in a.found.subtracting(p.found).sorted() {out.append(.wheel(i,a.found.count,!a.timed))}
        if a.clearBonus>p.clearBonus,let i=m.features.indices.filter({m.features[$0].kind == .block}).min(by:{hypot(m.features[$0].x-a.x,m.features[$0].z-a.z)<hypot(m.features[$1].x-a.x,m.features[$1].z-a.z)}) {out.append(.cleared(i))}
        func on(_ r:Ride,_ k:Feature.Kind)->Int? {m.features.firstIndex{$0.kind==k && $0.inside(r.x,r.z)}}
        if p.air==0,a.air>0,p.incline>0.02,let i=on(p,.ramp) {out.append(.feature(i))}
        let deck=a.air==0 && a.recovery<=0 && !a.balance.locked ? on(a,.deck) ?? -1:-1
        if deck>=0 && deck != under {out.append(.feature(deck))}
        under=deck
        return out
    }
}
