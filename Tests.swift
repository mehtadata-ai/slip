import Foundation
@main struct Tests {
 static func main(){
    func pts(_ f:Double=0.5,_ r:Double=0.5,_ fy:Double=0.7,_ ry:Double=0.4)->[AnyHashable:CGPoint]{[1:CGPoint(x:f,y:fy),2:CGPoint(x:r,y:ry)]}
    func advance(_ a:inout Ride,_ n:Int){for _ in 0..<n{a.step(0.01)}}
    func launch(_ nose:Bool=false)->Ride{
        var a=Ride();a.input(pts(),0);a.input(pts(),0.2)
        for i in 1...8{
            let d=Double(i)*0.02
            a.input(pts(0.5,0.5,nose ? 0.7+d:0.7,nose ? 0.4:0.4-d),0.2+Double(i)*0.01)
            a.step(0.01)
        }
        precondition(a.trick==(nose ? "NOLLIE":"OLLIE"))
        return a
    }
    func openPark(_ id:Int=1)->Ride{
        var a=Ride(started:true);a.park=true;a.explore(id);a.keyboard=true;a.speed=6.8
        return a
    }
    do {
        var a=openPark(), b=a
        a.keyLean=0.75;b.keyLean=0.75
        a.load.sample(0.9,stage:1)
        a.update(0.09);b.update(0.09)
        precondition(a.bearing>b.bearing && !a.load.sliding)
        a.update(0.19);b.update(0.19)
        precondition(a.load.sliding && a.speed<b.speed && a.yaw>0.2 && a.air==0)
        a.load.sample(0,stage:0);a.update(0.12)
        precondition(!a.load.sliding)
        a.cancelContacts();precondition(a.load.level==0 && a.load.peak==0)
        var plain=Ride(), loaded=Ride()
        loaded.load.sample(0.8,stage:1);loaded.build(0,0);plain.build(0,0)
        precondition(loaded.flight.peak>plain.flight.peak && loaded.flight.initial<=4.38)
        func grind(_ p:Double)->Ride {
            var r=Ride(started:true);r.keyboard=true;r.speed=9
            r.balance.move = .grind;r.balance.end=30;r.balance.velocity=0.6
            r.load.sample(p,stage:1);r.update(0.24);return r
        }
        precondition(grind(0.5).balance.error<grind(0).balance.error && grind(1).speed<grind(0.5).speed)
        func land(_ expert:Bool,_ hit:Bool,_ early:Bool)->Ride {
            var r=Ride(manual:expert,started:true);r.keyboard=true;r.speed=8;r.build(0,0)
            if early {r.load.sample(1,stage:1)}
            r.update(r.duration-0.11);r.flight.impact=hit
            r.load.sample(0.7,stage:1);r.update(0.12);return r
        }
        precondition(land(true,false,false).load.cushioned && !land(false,false,false).load.cushioned)
        precondition(!land(true,false,true).load.cushioned && land(true,true,false).landing == .bail)
        for id in 0..<10 {
            let s=SkateAudio.samples(id)
            precondition(s.first==0 && s.last==0 && s.allSatisfy{$0.isFinite && abs($0)<1} && s.contains{abs($0)>0.1})
        }
        let audio=SkateAudio()
        var buf=[Float](repeating:0,count:1024),r=openPark(),peak:Float=0
        for i in 0..<100 {
            if i==10 {r.build(0,0)}
            r.update(1024/44100.0);audio.events(r,0.6)
            buf.withUnsafeMutableBufferPointer{audio.mix($0)}
            peak=max(peak,buf.map{abs($0)}.max()!)
        }
        precondition(peak>0.1 && peak<1)
        audio.stop();buf.withUnsafeMutableBufferPointer{audio.mix($0)}
        precondition(buf.allSatisfy{$0==0})
        print("PASS offline mix and silence on pause, peak",peak)
        print("PASS carving, slide entry and release, pop height, rail grip and drag, Expert squeeze, impact and ten sound buffers")
    }
    for id in 0...3 {
        var a=openPark(id)
        let m=a.arena!
        for f in m.features {
            precondition(hypot(f.x,f.z)+hypot(f.width,f.length)/2 < Arena.radius)
            if f.kind == .ramp {
                a=openPark(id);a.x=f.x;a.z=f.z;a.bearing=f.angle
                precondition(abs(a.ground-f.height/2)<0.001)
                a.update(f.length/13.6+0.12)
                precondition(a.rampAir && a.air>0,"ramp \(id) at \(f.x) \(f.z)")
            }
        }
        a=openPark(id)
        for point in m.secrets {a.x=point.x;a.z=point.y;a.update(0.01)}
        precondition(a.found.count==3)
        a=openPark(id);a.keyLean=1
        for _ in 0..<1500 {
            a.update(0.01)
            precondition(hypot(a.x,a.z)<=32.001 && a.height.isFinite)
        }
        precondition(abs(a.bearing)>6.28 && a.odometer>30)
    }
    for angle in [0.0,Double.pi,0.69,-0.69] {
        var a=openPark()
        a.bearing=angle;a.x = -4.4*sin(angle);a.z=(cos(angle)<0 ? 7:1)-4.4*cos(angle)
        a.build(0,0);a.update(0.72)
        precondition(a.balance.move==(abs(sin(angle))>0.4 ? .slide:.grind),"entry \(angle)")
        a.update(0.18)
        a.build(1,0)
        precondition(a.air>0 && !a.balance.locked && a.chain==1 && a.flight.origin==Balance.top)
        a.update(1)
        precondition(!a.balance.locked && a.landing == .clean && a.chain==2)
    }
    var fingerRail=openPark();fingerRail.z = -3
    fingerRail.input(pts(),0);fingerRail.build(0,0);fingerRail.update(0.48)
    fingerRail.input(pts(0.6,0.4,0.56,0.54),0.48)
    fingerRail.update(0.27)
    precondition(fingerRail.balance.move == .slide)
    fingerRail.input(pts(),0.76);fingerRail.update(0.16)
    fingerRail.input(pts(),0.92);fingerRail.input(pts(0.5,0.5,0.7,0.28),0.98)
    precondition(fingerRail.air>0 && fingerRail.flight.origin==Balance.top)
    // Riding on the ground into a rail must turn the board back, never hold it there.
    for id in 0...3 {
        func keepsRolling(_ start:Ride,_ name:String){
            var a=start
            for _ in 0..<7 {
                let x=a.x,z=a.z
                var far=0.0
                for _ in 0..<180 {a.update(1.0/60);far=max(far,hypot(a.x-x,a.z-z))}
                precondition(far>0.5,"stuck in park \(id), \(name)")
            }
        }
        keepsRolling(openPark(id),"straight from the start")
        for f in openPark(id).arena!.features where f.kind == .rail {
            for i in 0..<16 {
                var a=openPark(id)
                a.bearing=Double(i)*Double.pi/8
                a.x=f.x-(f.length/2+1.5)*sin(a.bearing);a.z=f.z-(f.length/2+1.5)*cos(a.bearing)
                keepsRolling(a,"rail at \(f.x) \(f.z) from \(i*45/2) degrees")
            }
        }
    }
    print("PASS no rail traps the board, 16 directions at every rail and straight from every start")
    print("PASS four arenas, all ramps, wheels, full turns, rail both directions, angled and twist slides, flick pop-outs")
    func pulses(_ id:Int)->[Pulse]{
        var engine=FeedbackEngine(),a=openPark(id),out=[Pulse]()
        for i in 0...200 {
            a.x=24;a.z=Double(i)*0.06
            if let p=engine.sample(a,0.01){out.append(p)}
        }
        return out
    }
    precondition(pulses(1) != pulses(2) && pulses(2) != pulses(3))
    var impact=FeedbackEngine(),crashed=openPark(),hits=[Pulse]()
    _=impact.sample(crashed,0.01);crashed.recovery=0.48
    for _ in 0...40 {if let p=impact.sample(crashed,0.01){hits.append(p)}}
    precondition(hits==[.snap,.knock,.tick])
    print("PASS material cadence and three-stage bail feedback")
    var push=Ride();push.school=true;push.input(pts(),0);push.update(2)
    let baseline=push.speed
    var three=pts();three[3]=CGPoint(x:0.85,y:0.56)
    push.input(three,2)
    precondition(push.speed>baseline+2 && push.front==AnyHashable(1) && push.rear==AnyHashable(2))
    push.update(1);push.input(three,3)
    precondition(push.kicks==1 && push.speed>baseline)
    for i in 1...8 {
        let t=3+Double(i)*0.55
        push.input(pts(),t-0.4);push.update(0.55);push.input(three,t)
    }
    precondition(push.speed==13 && push.kicks==9 && push.air==0)
    push.input(pts(),8);push.input(pts(0.5,0.5,0.7,0.34),8.045)
    push.input(pts(0.569,0.5,0.7,0.34),8.067)
    precondition(push.trick=="KICKFLIP")
    push.input([:],8.1);push.update(2)
    precondition(push.landing == .bail && push.bank==0)
    var tilted=Ride();tilted.build(1,0,frontGain:1.105);tilted.update(1)
    precondition(tilted.landing == .bail)
    print("PASS pushes, stance, one kick per tap, speed cap, quick flick, lost board and over-rotation")
    var park=Ride(started:true);park.keyboard=true;park.park=true
    park.z=11;park.speed=7;precondition(park.height>0.4 && park.pitch>0)
    park.update(0.32);precondition(park.rampAir && park.air>0 && park.height>0.8)
    park.build(1,0);park.update(1);precondition(park.landing == .clean && park.bank>0)
    park.z=33;park.x=0;park.speed=6.8;park.build(0,0);park.update(0.72)
    precondition(park.balance.locked);park.update(1.7);precondition(!park.balance.locked)
    park.x = -2.6;park.z=23.9;park.update(0.1);precondition(park.recovery>0 && park.bank==0)
    print("PASS ramp launch, flip, rail lock and exit, barrier hit")
    var passive=Ride(started:true);passive.keyboard=true;passive.park=true
    passive.update(4);precondition(passive.score==0 && passive.bank==0 && passive.chain==0)
    print("PASS no passive ramp score")
    var timer=Ride();timer.timed=true;timer.park=true;timer.update(5)
    precondition(timer.scoreLeft==60)
    timer.started=true;timer.update(59.98);timer.bank=550;timer.remaining=1;timer.build(1,0)
    timer.update(0.1);precondition(timer.time==60 && timer.finished && timer.score==550 && timer.bank==0)
    timer.update(1);precondition(timer.score==550 && timer.time==60)
    var clockRun=Ride(started:true);clockRun.timed=true;clockRun.park=true;clockRun.keyboard=true
    for _ in 0..<3600 {clockRun.update(1.0/60)}
    precondition(clockRun.finished && clockRun.time==60)
    print("PASS 60-second start, expiry, pending combo payout, no late score and full course loop")
    _=launch(true)
    for hard in [false,true] {
        var a=Ride(manual:hard)
        a.input([1:CGPoint(x:0,y:0)],0);advance(&a,80);precondition(a.z==0)
        a.input(pts(),1);advance(&a,90);precondition(a.speed>6)
        a.input(pts(0.58,0.58),2);advance(&a,10)
        precondition(a.air==0 && a.lean>0.8 && a.x>0)
        a.input(pts(0.42,0.42),2.04);precondition(a.lean < -0.8 && a.air==0)
        a.input(pts(0.55,0.45),2.07);precondition(a.lean>0.8 && a.air==0)
        a.input(pts(0.5,0.5,0.5,0.2),2.10);precondition(a.air==0)
        a.input([:],3);advance(&a,125);precondition(a.speed==0)
    }
    for (r,f,trick) in [(0.5,0.64,"KICKFLIP"),(0.5,0.36,"HEELFLIP"),(0.5,0.75,"DOUBLE KICKFLIP"),(0.64,0.64,"VARIAL FLIP"),(0.75,0.64,"TRE FLIP"),(0.36,0.64,"HARDFLIP"),(0.35,0.36,"VARIAL HEEL"),(0.75,0.36,"360 INWARD HEEL"),(0.25,0.36,"LASER FLIP"),(0.64,0.36,"INWARD HEEL"),(0.25,0.64,"360 HARDFLIP")]{
        var a=launch()
        a.input(pts(0.5,r,0.7,0.24),0.34);advance(&a,6);a.input(pts(f,r,0.7,0.24),0.4)
        precondition(a.trick==trick,"\(a.trick) vs \(trick)")
        advance(&a,80);precondition(a.combo==[trick])
        a.build(1,0);advance(&a,80);precondition(a.chain==2)
        a.input([:],2);advance(&a,280);precondition(a.score>=600 && a.chain==0)
    }
    var b=Ride(race:true,started:true);b.keyboard=true
    advance(&b,3200);precondition(b.finished && b.gates==4 && b.penalty==18)
    var c=launch();advance(&c,30);c.input(pts(0.5,0.5,0.7,0.24),0.58);c.input(pts(0.65,0.5,0.7,0.24),0.64)
    precondition(c.trick=="LATE KICKFLIP")
    for rate in [30,60,90,120] {
        var run=Ride()
        let dt=1.0/Double(rate)
        for i in 0...rate*3{
            let t=Double(i)*dt
            let wave=sin(22*t)
            run.input(pts(0.5+0.19*wave,0.5-0.09*wave,0.7+0.02*wave,0.4-0.03*wave),t)
            run.step(dt)
            precondition(run.air==0,"steering triggered a jump")
        }
        run.input([:],3.1);run.input(pts(),3.2)
        for i in 0...Int(ceil(0.44/dt)){
            let t=Double(i)*dt
            let ry=0.4-min(0.16,max(0,t-0.12)*2)
            let r=0.5+min(0.25,max(0,t-0.21)*2.2)
            let f=0.5+min(0.13,max(0,t-0.30)*1.6)
            run.input(pts(f,r,0.7,ry),3.2+t);run.step(dt)
        }
        precondition(run.trick=="TRE FLIP" || run.trick=="LATE TRE FLIP","streamed scoop failed at \(rate) Hz: \(run.trick)")
    }
    for angle in [-88.0,-65,-45,-25,0,25,45,65,88,-90]{
        for aspect in [1.45,1.6,1.85]{
            let radians=angle*Double.pi/180
            let u=sin(radians),v=cos(radians)
            func stance(_ tail:Double=0,_ nose:Double=0,_ flick:Double=0,_ shift:Double=0)->[AnyHashable:CGPoint]{
                let fx=0.5+((0.16+nose)*u+flick*v)/aspect+shift
                let fy=0.5+(0.16+nose)*v-flick*u
                let rx=0.5-(0.16+tail)*u/aspect+shift
                let ry=0.5-(0.16+tail)*v
                return pts(fx,rx,fy,ry)
            }
            var a=Ride();a.aspect=aspect
            a.input(stance(),0)
            a.input(stance(0,0,0,0.095),0.10)
            precondition(a.air==0 && a.lean>0.95)
            a.input(stance(),0.15)
            a.input(stance(),0.35)
            a.input(stance(0.075),0.44)
            precondition(a.trick=="OLLIE","pop at \(angle)")
            advance(&a,6)
            a.input(stance(0.075,0,aspect*0.12),0.50)
            precondition(a.trick=="KICKFLIP","flip at \(angle)")
            var b=Ride();b.aspect=aspect
            b.input(stance(),0);b.input(stance(0,0.075),0.09)
            precondition(b.trick=="NOLLIE")
            var d=Ride();d.aspect=aspect;d.input(stance(),0)
            d.input(stance(0,0,0.17),0.10)
            precondition(d.air==0)
        }
    }
    var swap=Ride()
    swap.input(pts(0.37,0.63,0.5,0.5),0)
    precondition(swap.front==AnyHashable(1))
    swap.swapEnds()
    precondition(swap.front==AnyHashable(2))
    swap.input(pts(0.32,0.63,0.5,0.5),0.10)
    precondition(swap.trick=="OLLIE")
    var school=Ride()
    school.school=true
    for (index,lesson) in Lesson.list.enumerated(){
        school.lesson=index
        school.build(lesson.flip,lesson.scoop,lesson.nose)
        advance(&school,85)
        precondition(school.trick==lesson.title && school.learned.contains(lesson.title),lesson.title)
        precondition(school.tip.hasPrefix("Landed"))
    }
    precondition(school.learned.count==18 && school.rate==0.55)
    school.keyboard=true;school.z=14;school.speed=6.8
    advance(&school,30);precondition(school.speed==6.8 && school.z>15)
    school.lesson=1
    school.build(0,0);school.missedLate=true;advance(&school,80)
    precondition(school.tip.contains("sooner"))
    school.build(-1,0);advance(&school,80)
    precondition(school.tip.contains("Reverse"))
    school.tune(10,pop:true);school.tune(-10,pop:false)
    precondition(school.popAdjust==4 && school.flickAdjust == -4)
    var tape=PracticeTape()
    for i in 0..<500 {school.x=Double(i);tape.record(school,pts(),Double(i)/100)}
    precondition(tape.frames.count<=176)
    tape.start()
    let start=tape.advance(0.15)!
    precondition(start.state.x>140 && start.touches.count==2)
    precondition(tape.advance(0.15)!.state.x>start.state.x)
    for _ in 0..<90 {_=tape.advance(0.1)}
    precondition(tape.playhead==nil)
    // Compare real input traces, not just different launch parameters.
    var low=Ride(),high=Ride()
    low.input(pts(),0);low.input(pts(0.5,0.5,0.7,0.33),0.105)
    high.input(pts(),0);high.input(pts(0.5,0.5,0.7,0.22),0.060)
    precondition(low.air>0 && high.air>0 && high.flight.peak>low.flight.peak+0.35)
    precondition(high.duration>low.duration)
    for hz in [30,60,120,240] {
        var jump=Flight(power:0.7),peak=0.0
        jump.bank.impulse(2 * .pi,remaining:jump.duration,gain:1)
        jump.spin.impulse(-Double.pi,remaining:jump.duration,gain:1)
        for _ in 0..<hz {
            jump.advance(1/Double(hz));peak=max(peak,jump.altitude)
        }
        precondition(abs(jump.peak-peak)<0.002 && jump.altitude<0.00001)
        precondition(jump.bank.error<0.00001 && jump.spin.error<0.00001)
    }
    var catchTest=Ride(manual:true);catchTest.school=true
    catchTest.input(pts(),0);catchTest.input(pts(0.5,0.5,0.7,0.25),0.1)
    advance(&catchTest,6);catchTest.input(pts(0.65,0.5,0.7,0.25),0.18)
    precondition(catchTest.flip==1)
    var missed=catchTest
    missed.score=710;missed.bank=400;missed.chain=2
    advance(&missed,90)
    precondition(missed.landing == .bail && missed.chain==0 && missed.bank==0 && missed.score==710 && missed.learned.isEmpty)
    missed.build(0,0);precondition(missed.air==0)
    advance(&missed,55);missed.build(0,0);advance(&missed,80)
    precondition(missed.landing == .clean)
    advance(&catchTest,37)
    catchTest.input([1:CGPoint(x:0.65,y:0.7)],0.55)
    catchTest.input(pts(),0.61)
    advance(&catchTest,60)
    precondition(catchTest.flight.caught && catchTest.landing == .clean && catchTest.chain==1)
    var weak=launch(),strong=weak
    weak.input(pts(0.595,0.5,0.7,0.24),0.357)
    strong.input(pts(0.68,0.5,0.7,0.24),0.357)
    precondition(weak.flip==1 && strong.flip==1 && strong.flight.bank.omega>weak.flight.bank.omega)
    var release=Ride(manual:true);release.input(pts(),0);release.build(1,0)
    advance(&release,34);release.input([:],0.34);release.input(pts(),0.35)
    precondition(release.flight.requested)
    release.input([:],0.36);advance(&release,55)
    precondition(release.landing == .bail)
    var carry=Ride();carry.vx=3;carry.speed=6;carry.build(0,0)
    advance(&carry,25)
    precondition(carry.vx>2 && carry.vx<3 && carry.speed<6 && carry.speed>5.9)
    precondition(carry.clearance<carry.height)
    var rough=Ride();rough.speed=6
    rough.build(1,0,frontGain:1.08);advance(&rough,75)
    precondition(rough.landing == .rough && rough.bank==150 && rough.speed<5)
    var edge=Ride();edge.z=14.94;edge.speed=6;edge.build(0,0);advance(&edge,80)
    precondition(edge.landing == .bail && edge.bank==0)
    var wild=Ride(manual:true);wild.build(1,0,frontGain:1.16)
    var saved=wild
    advance(&wild,80);advance(&saved,48)
    saved.flight.attemptCatch();advance(&saved,32)
    precondition(wild.landing == .bail && saved.landing == .clean)
    func charged(_ hold:Double,_ delay:Double)->Ride{
        var a=Ride();a.school=true;a.input(pts(),0)
        a.chargeButton(true);a.update(hold);a.chargeButton(false)
        a.update(delay)
        a.input(pts(),hold+delay);a.input(pts(0.5,0.5,0.7,0.33),hold+delay+0.1)
        return a
    }
    var perfect=charged(0.66,0.12)
    let early=charged(0.25,0),expired=charged(0.66,0.25),over=charged(1.1,0)
    precondition(perfect.arcadeHUD.perfect && !perfect.arcadeHUD.armed)
    precondition(!early.arcade.perfect && !over.arcade.perfect && !expired.arcade.perfect)
    precondition(perfect.flight.peak>over.flight.peak && over.flight.peak>early.flight.peak && early.flight.peak>expired.flight.peak)
    perfect.update(1.8)
    precondition(perfect.landing == .clean && perfect.arcade.style==100 && perfect.arcade.flow==18)
    perfect.build(1,0);perfect.update(1.6)
    precondition(perfect.arcade.ready && perfect.arcade.style==40)
    let startFlow=perfect.arcade.flow
    perfect.focusButton();precondition(perfect.rate==0.38)
    perfect.build(-1,0);perfect.update(0.25)
    precondition(abs(perfect.arcade.flow-startFlow+5)<0.00001)
    perfect.focusButton();let balance=perfect.arcade.flow
    perfect.update(1.6);precondition(abs(perfect.arcade.flow-balance)<0.0001)
    perfect.focusButton();perfect.cancelContacts()
    precondition(!perfect.arcade.focus && perfect.rate==0.55)
    for hz in [30,60,120,240] {
        var r=Ride(race:true,started:true);r.keyboard=true
        r.focusButton();precondition(!r.arcade.focus)
        for _ in 0..<2 {r.arcade.land("TEST",grade:.clean,technical:false,late:false,manualCatch:false,rolling:true)}
        precondition(r.arcade.flow==14)
        r.arcade.land("NEW",grade:.clean,technical:false,late:false,manualCatch:false,rolling:true)
        r.focusButton()
        for _ in 0..<(hz*2){r.update(1.0/Double(hz))}
        precondition(!r.arcade.focus && r.arcade.flow==0 && abs(r.time-2)<0.00001)
        precondition(r.z<7 && r.z>4)
    }
    var meter=Arcade()
    for i in 0..<22 {meter.land(String(i),grade:.clean,technical:true,late:true,manualCatch:true,rolling:true)}
    precondition(meter.flow==100 && meter.style==225)
    meter.crash();precondition(meter.flow==75 && meter.style==0)
    meter.land("TEST",grade:.rough,technical:false,late:false,manualCatch:false,rolling:true)
    precondition(meter.flow==67)
    var drop=Ride();drop.input(pts(),0);drop.chargeButton(true);drop.update(0.67);drop.input([:],0.67)
    precondition(!drop.arcade.armed && drop.air==0)
    var turns=Ride()
    turns.input(pts(),0);turns.update(1)
    turns.input(pts(0.54,0.54),1.1);turns.update(0.9)
    precondition(turns.arcade.flow==3)
    turns.update(0.5);precondition(turns.arcade.flow==3)
    turns.input(pts(0.46,0.46),2.5);turns.update(0.8)
    precondition(turns.arcade.flow==6)
    var wheel=Ride();wheel.school=true;wheel.input(pts(),0);wheel.update(1)
    wheel.toggleManual(false);wheel.update(0.15)
    precondition(wheel.pitch>0 && wheel.height>0)
    wheel.toggleManual(false);precondition(wheel.bank==0)
    wheel.toggleManual(true);wheel.update(0.6)
    precondition(wheel.pitch<0 && wheel.balance.distance>1)
    wheel.toggleManual(true);precondition(wheel.bank>0 && wheel.chain==1)
    wheel.toggleManual(false);wheel.update(0.5);wheel.build(0,0)
    precondition(!wheel.balance.active && wheel.air>0 && wheel.chain==2)
    var wobble=Balance(move:.grind);wobble.error=0.4
    var corrected=wobble;corrected.correction = -0.52
    for _ in 0..<45 {wobble.advance(0.01,0.05,false);corrected.advance(0.01,0.05,false)}
    precondition(abs(corrected.error)<abs(wobble.error))
    for mode in [BalanceMove.grind,.slide] {
        var r=Ride();r.railMode=mode;r.school=true;r.slow=false;r.input(pts(),0)
        r.speed=6.8;r.z=10;r.build(0,0);r.update(0.74)
        precondition(r.balance.locked && r.height==Balance.top && r.balance.move==mode)
        var fail=r;fail.balance.correction=1;fail.update(0.95)
        precondition(fail.landing == .bail && fail.bank==0)
        r.update(1.6)
        precondition(!r.balance.active && r.bank>0 && r.chain==1 && r.height==0)
        var clip=Ride();clip.school=true;clip.slow=false;clip.railMode=mode;clip.input(pts(),0)
        clip.z=11.9;clip.speed=6;clip.update(0.05)
        precondition(clip.recovery>0 && !clip.balance.active)
        var miss=Ride();miss.school=true;miss.railMode=mode;miss.x=1;miss.input(pts(),0)
        miss.z=10;miss.speed=6;miss.build(0,0);miss.update(1.6)
        precondition(!miss.balance.active && miss.landing == .clean)
    }
    print("PASS manuals, nose manuals, pop out, correction, rail lock, grind, slide, missed rail, crash, roll off")
    print("PASS smooth turn rewards, direction change and anti-repeat")
    print("PASS charge, sweet spot, release buffer, cap, style, no Focus refill exploit, depletion, pause, race clock")
    print("PASS variable pop, drag, 30–240 Hz, Expert catch, bailout, recovery, rough score, ledge impact")
    print("PASS 18 lessons, discovery, free lane, coaching, calibration, replay")
    print("PASS diagonal pops, nollies, kickflips, sideways flick rejection and steering at 10 angles x 3 pad ratios")
    print("PASS two-finger drive, coast, shift, turn, fast steering, swipes, pop, nollie, compound tricks, late flip, combos, gates")
 }
}
