import Cocoa
import SceneKit

final class SlipGame:NSObject,GameLink {
    let world=World(),scn:SCNView,shell:Shell
    var ride=Ride(),bridge=RideBridge(),idle=MenuPilot(),auto=FingerPilot()
    var inRun=false,paused=false,demoRun=false
    var raw=[AnyHashable:CGPoint](),frame=HUDFrame(),last=CACurrentMediaTime(),clock=0.0
    let performance=Performance()
    let practice=PracticeScene()
    let sounds=SkateAudio()
    var previousVolume=0.6
    func pressure(_ value:Double,_ stage:Int){
        if inRun && !paused && tape.playhead==nil && ride.front != nil && Settings.on("force"){
            ride.load.sample(value,stage:stage)
        }
    }
    var feel=FeedbackEngine()
    let parkScene=ParkScene()
    var rails=[SCNNode]()
    var savedTricks=Set<String>()
    var savedDemo:(Ride,RideBridge)?
    var tape=PracticeTape(),practiceClock=0.0
    var total=UserDefaults.standard.integer(forKey:"career")
    var link:CADisplayLink?,autoQuality=1.0
    let prefs=UserDefaults.standard
    override init(){
        let r=NSRect(x:0,y:0,width:1440,height:880)
        scn=SCNView(frame:r);shell=Shell(frame:r)
        super.init()
        autoQuality=world.quality
        scn.scene=world.scene;scn.pointOfView=world.cam;scn.autoresizingMask=[.width,.height]
        scn.isPlaying=true;scn.rendersContinuously=true
        shell.game=self

        shell.view.layer?.addSublayer(performance.panel)
        shell.toggleStats={[weak self] in self?.performance.panel.isHidden.toggle()}
        shell.onScene={[unowned self] s in self.idle.show(s)}
        let old=UserDefaults(suiteName:"studio.jmv.Slip")
        ride.learned=Set(prefs.stringArray(forKey:"learned") ?? old?.stringArray(forKey:"landed5") ?? [])
        for k in ["pop","flick"] where prefs.object(forKey:"ui."+k)==nil {
            if let v=old?.object(forKey:k+"5") as? Int { Settings.set(k,Double(max(-4,min(4,v)))) }
        }
        bridge.best=prefs.integer(forKey:"record")
        for p in Settings.pages {for i in p.items {setting(i.key,Settings.value(i.key))}}
        idle.show("title")
    }
    // MARK: GameLink
    var resume:RunKind {RunKind(rawValue:prefs.string(forKey:"run") ?? "") ?? .school}
    var summary:String {
        let place=[RunKind.school:"Skate School",.free:"Street",.trial:"Time Trial",.park:"Skatepark",.attack:"Score Attack"][resume]!
        return "\(place), \(ride.learned.count) of \(Lesson.list.count) tricks landed"
    }
    private func fresh(_ r:RunKind){
        let old=ride
        ride=Ride(manual:Settings.on("expert"),race:r == .trial)
        ride.park=r == .park || r == .attack;ride.timed=r == .attack
        ride.school=r == .school;ride.slow=Settings.on("slow");ride.lesson=old.lesson;ride.learned=old.learned
        ride.reversed=Settings.on("swap")
        ride.tune(Int(Settings.value("pop")),pop:true);ride.tune(Int(Settings.value("flick")),pop:false)
        ride.steeringGain=Settings.value("steer")
        tape=PracticeTape();practiceClock=0;feel=FeedbackEngine()
        if r == .park || r == .free || r == .attack {
            ride.explore((ride.park ? world.parkVenue:world.streetVenue).rawValue)
            if !ride.timed {ride.found=Set((prefs.array(forKey:"wheels."+String(ride.arena!.id)) as? [Int]) ?? [])}
        }
        bridge.reset();raw=[:]
    }
    func start(_ r:RunKind){prefs.set(r.rawValue,forKey:"run");fresh(r);inRun=true;paused=false}
    func restart(){let drill=ride.railMode;fresh(resume);ride.railMode=drill;inRun=true}
    func setPaused(_ on:Bool){paused=on;feel=FeedbackEngine();if on {sounds.stop();ride.cancelContacts();raw=[:]}}
    func leave(){inRun=false;ride.cancelContacts();idle.ride.z=ride.z.truncatingRemainder(dividingBy:200);idle.ride.x=0}
    func demo(_ on:Bool){
        guard !inRun else {return}
        if on && !demoRun {savedDemo=(ride,bridge);let keep=ride.learned;fresh(.free);ride.arena=nil;ride.z=0;ride.school=true;ride.slow=false;ride.learned=keep;auto=FingerPilot()}
        if !on,let saved=savedDemo {ride=saved.0;bridge=saved.1;savedDemo=nil}
        demoRun=on
    }
    func touch(_ p:[AnyHashable:CGPoint],_ t:Double,_ aspect:Double){
        guard inRun,!paused,tape.playhead==nil else {return}
        raw=p;ride.aspect=aspect;ride.input(p,t)
    }
    func button(_ down:Bool){
        #if SLIP_ARCADE
        if inRun && !paused && tape.playhead==nil {ride.chargeButton(down)}
        #endif
    }
    func key(_ k:UInt16,_ down:Bool){
        if down && k==16 && ride.school {
            if tape.playhead==nil {tape.start()} else {tape.playhead=nil}
            ride.cancelContacts();raw=[:];bridge.reset();shell.hud.reset();return
        }
        guard tape.playhead==nil else{return}
        if k==28 {
            if Settings.on("force") {ride.load.sample(down ? 0.85:0,stage:down ? 1:0)}
            return
        }
        if k==0 {button(down);return}
        guard down else {return}
        switch k {
        case 25:Settings.set("force",Settings.on("force") ? 0:1)
        case 29:
            let v=Settings.value("sfx")
            if v>0 {previousVolume=v}
            Settings.set("sfx",v>0 ? 0:previousVolume)
        case 14:
            #if SLIP_ARCADE
            ride.focusButton()
            #endif
        case 15:restart();shell.hud.reset()
        case 3:if ride.air==0 {Settings.set("swap",ride.reversed ? 0:1)}
        case 27,24,33,30:
            let name=(k==27 || k==24) ? "pop":"flick"
            Settings.set(name,max(-4,min(4,Settings.value(name)+((k==27 || k==33) ? -1:1))))
        case 38,40:if ride.school && ride.air==0 {ride.lesson=(ride.lesson+(k==40 ? 1:17))%18;ride.tip=""}
        case 1:ride.slow.toggle();Settings.set("slow",ride.slow ? 1:0)
        case 18,19,20:Settings.set("hud",Double(k-18))
        #if SLIP_BALANCE
        case 13,31:ride.toggleManual(k==31)
        case 34 where ride.arena != nil && !ride.balance.locked:
            ride.slideArmed.toggle()
        case 34:if ride.school && ride.air==0 {restart();shell.hud.reset();ride.railMode=ride.railMode==nil ? .grind:ride.railMode == .grind ? .slide:nil}
        #endif
        case 37:shell.begin(ride.school ? .park:.school)
        case 32:shell.begin(ride.park ? .free:.park)
        case 35:break
        case 41:shell.begin(.attack)
        case 5:ride.push()
        case 17:shell.begin(ride.race ? .free:.trial)
        case 46:Settings.set("expert",ride.manual ? 0:1)
        case 4:Settings.set("haptics",Settings.on("haptics") ? 0:1)
        case 123,124,126,125:
            ride.started=true;ride.keyboard=k != 125;ride.keyLean=k==123 ? -1:k==124 ? 1:0
        case 49 where ride.air>=0.4 && ride.flight.turning:ride.flight.requested=true
        case 49,6,7,8,9,45:ride.build(k==6 ? 1:k==7 ? -1:0,k==8 ? 1:k==9 ? -1:0,k==45)
        default:break
        }
    }
    func setting(_ k:String,_ v:Double){
        switch k {
        case "quality":
            let q=Int(v);world.adaptive=q==0
            world.setQuality([autoQuality,0.55,0.7,0.85,1.0][min(4,q)])
        case "mood":
            if let m=Mood(rawValue:Int(v)),m != world.mood {world.setMood(m)}
        case "parkMap":world.parkVenue=[.slipway,.coldstore,.downtown][min(2,Int(v))]
        case "streetMap":world.streetVenue=v>0.5 ? .downtown:.quay
        case "window":
            if let w=shell.view.window,w.styleMask.contains(.fullScreen) != (v>0.5) {w.toggleFullScreen(nil)}
        case "fps":
            let f=[30,60,120][min(2,Int(v))]
            scn.preferredFramesPerSecond=f
            link?.preferredFrameRateRange=CAFrameRateRange(minimum:Float(min(30,f)),maximum:Float(f),preferred:Float(f))
        case "deck","wheels","trucks":world.board.customize(k,Int(v))
        case "force":ride.load=DeckLoad()
        case "steer":ride.steeringGain=v
        case "pop":ride.popAdjust=Int(v)
        case "flick":ride.flickAdjust=Int(v)
        case "slow":ride.slow=v>0.5
        case "expert":ride.manual=v>0.5
        case "swap":if ride.reversed != (v>0.5) {ride.swapEnds()}
        default:break
        }
    }
    // MARK: Frame
    @objc func tick(_ l:CADisplayLink){
        let now=CACurrentMediaTime(),wall=max(0,now-last),dt=min(0.05,wall);last=now
        if inRun && !paused && ride.timed && ride.started && wall>dt {
            ride.time=min(60,ride.time+wall-dt)
            if ride.time>=60 {ride.endScoreRun()}
        }
        advance(dt)
        performance.refresh(shell,CACurrentMediaTime()-now)
    }
    func advance(_ dt:Double){
        clock+=dt
        var events=[HUDEvent]()
        let live=(inRun && !paused) || demoRun
        var replay:Ride?
        if live && tape.playhead != nil,let snap=tape.advance(dt) {
            replay=snap.state
            var reader=RideBridge()
            frame=reader.read(snap.state,snap.touches).0
            frame.lesson?.drill="REPLAY   /   Y to exit"
            bridge.reset()
        } else if live {
            if demoRun {
                raw=auto.fingers(&ride,clock,dt);ride.input(raw,clock)
            }
            #if SLIP_ARCADE
            let count=ride.found.count
            ride.update(dt)
            if inRun && Settings.on("haptics"),let p=feel.sample(ride,dt) {
                switch p {case .tick:shell.tap(.alignment);case .knock:shell.tap(.generic);case .snap:shell.tap(.levelChange)}
            }
            #else
            let n=max(1,Int(ceil(dt*120)));for _ in 0..<n {ride.step(dt*ride.rate/Double(n))}
            #endif
            let learned=ride.learned
            (frame,events)=bridge.read(ride,raw)
            if demoRun {frame.lesson=nil}
            if inRun,let map=ride.arena,ride.found.count>count {
                if !ride.timed {prefs.set(ride.found.sorted(),forKey:"wheels."+String(map.id))}
                events.append(.bonus(ride.found.count==3 ? "ALL 3 HIDDEN WHEELS":"WHEEL  "+String(ride.found.count)+"/3",0))
            }
            if !demoRun && learned != savedTricks {savedTricks=learned;prefs.set(learned.sorted(),forKey:"learned")}
            if inRun {
                if ride.school {practiceClock+=dt;tape.record(ride,raw,practiceClock)}
                let prior=total
                for e in events {if case .banked(let points)=e {total+=points}}
                if prior != total {
                    prefs.set(total,forKey:"career");prefs.set(bridge.best,forKey:"record")
                    if prior/9000<total/9000 {events.append(.levelUp(1+total/9000))}
                }
                frame.level=HUDFrame.Level(number:1+total/9000,progress:Double(total%9000)/9000)
            }
        }
        let shown:Ride
        if inRun || demoRun {shown=replay ?? ride} else {idle.step(dt);shown=idle.ride}
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        var sceneRide=shown
        if shown.arena != nil {sceneRide.school=true}
        world.render(sceneRide);props(shown)
        practice.update(shown,world)
        shell.stage.frame(world.cam,boardX:shown.x,boardZ:-shown.z,dt)
        practice.follow(shown,world.cam)
        SCNTransaction.commit()
        if inRun && !paused && replay==nil && !demoRun {sounds.play(ride,Settings.value("sfx"))} else {sounds.stop()}
        shell.tick(dt,frame,events)
        if inRun && !paused {
            CATransaction.begin();CATransaction.setDisableActions(true)
            shell.hud.pad.pressure(shown)
            CATransaction.commit()
        }
        if inRun && !paused && ride.finished {
            if ride.timed {
                let high=max(ride.score,prefs.integer(forKey:"attackBest"))
                prefs.set(high,forKey:"attackBest");shell.finishScore(ride.score,high)
            } else {shell.finish(ride.result,gates:ride.gates,penalty:ride.penalty)}
            paused=true
        }
    }
    /// Stand-ins for the rail drill. The main app draws its own.
    private func props(_ a:Ride){
        #if SLIP_BALANCE
        parkScene.render(a,world.scene)
        if rails.isEmpty {
            func bar(_ p:SCNNode,_ c:NSColor,_ y:Double,_ z:Double,_ w:Double,_ h:Double,_ d:Double){
                let g=SCNBox(width:w,height:h,length:d,chamferRadius:0.006),m=SCNMaterial()
                m.diffuse.contents=c;g.materials=[m]
                let n=SCNNode(geometry:g);n.position=SCNVector3(0,y,z);n.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror;p.addChildNode(n)
            }
            let long=Balance.length,top=Balance.top
            for _ in 0..<3 {
                let n=SCNNode();world.scene.rootNode.addChildNode(n);rails.append(n)
                bar(n,.systemOrange,top-0.03,-long/2,0.12,0.06,long)
                for i in 0...4 {bar(n,.darkGray,(top-0.06)/2,-Double(i)*long/4,0.07,top-0.06,0.07)}
            }
        }
        for (i,n) in rails.enumerated() {
            n.isHidden = a.arena != nil || (!a.park && (!a.school || a.railMode==nil))
            n.position.z = -(a.railStart+Double(i-1)*a.railSpacing)
        }
        #endif
    }
    func smoke(){
        let previous=prefs.object(forKey:"run")
        defer {prefs.set(previous,forKey:"run")}
        shell.enter(.menu);shell.enter(.settings);shell.settings.go(6)
        advance(0.02);precondition(demoRun)
        shell.enter(.menu);precondition(!demoRun)

        shell.enter(.menu)
        shell.begin(.school)
        key(126,true)
        for _ in 0..<75 {advance(1.0/60)}
        precondition(ride.z>0 && tape.frames.count>1)
        key(16,true);advance(0.02);precondition(tape.playhead != nil);key(16,true)
        key(34,true);advance(0.02);precondition(ride.railMode == .grind)
        key(34,true);advance(0.02);precondition(ride.railMode == .slide)
        shell.focusLost();precondition(paused);shell.enter(.play)
        shell.begin(.free);key(126,true);advance(0.03);key(49,true);advance(0.03);precondition(ride.air>0)
        for i in [1,2,0] {setting("deck",Double(i));setting("mood",Double(i));advance(0.02)}
        shell.begin(.trial);ride.finished=true;advance(0.02);precondition(shell.mode == .results)
        print("PASS integrated School, replay, rails, focus loss, Free Skate, pop, decks, lighting and trial results")
    }
}

@main enum Main {
    static var game:SlipGame!
    static func main(){
        let app=NSApplication.shared,shots=CommandLine.arguments.contains("--smoke")
        app.setActivationPolicy(shots ? .accessory:.regular)
        let prefs=UserDefaults.standard
        if !prefs.bool(forKey:"imported9") {
            let old=prefs.persistentDomain(forName:"studio.jmv.Slip.session10test") ?? prefs.persistentDomain(forName:"studio.jmv.Slip.session9") ?? [:]
            for (k,v) in old where k.hasPrefix("ui.") || ["record","learned","career","run"].contains(k) {
                if prefs.object(forKey:k)==nil {prefs.set(v,forKey:k)}
            }
            prefs.set(true,forKey:"imported9")
        }
        game=SlipGame()
        let size=NSSize(width:min(1440,NSScreen.main?.visibleFrame.width ?? 1280),height:min(880,NSScreen.main?.visibleFrame.height ?? 760))
        let w=NSWindow(contentRect:NSRect(origin:.zero,size:size),styleMask:[.titled,.closable,.miniaturizable,.resizable,.fullSizeContentView],backing:.buffered,defer:false)
        w.title="V10.5 SLIP";w.titlebarAppearsTransparent=true;w.titleVisibility = .hidden
        w.appearance=NSAppearance(named:.darkAqua);w.contentMinSize=NSSize(width:900,height:560)
        w.collectionBehavior=[.fullScreenPrimary];w.isReleasedWhenClosed=false;w.backgroundColor = .black
        let box=NSView(frame:NSRect(origin:.zero,size:size));box.wantsLayer=true
        game.scn.frame=box.bounds;game.shell.view.frame=box.bounds
        box.addSubview(game.scn);box.addSubview(game.shell.view);w.contentView=box
        w.center()
        let nc=NotificationCenter.default
        nc.addObserver(forName:NSWindow.willCloseNotification,object:w,queue:.main){_ in game.shell.capture(false);NSApp.terminate(nil)}
        if shots {w.orderBack(nil);game.smoke();return}
        nc.addObserver(forName:NSWindow.didResignKeyNotification,object:w,queue:.main){_ in game.shell.focusLost()}
        w.makeKeyAndOrderFront(nil);w.makeFirstResponder(game.shell.view)
        game.scn.delegate=game.performance
        let l=game.shell.view.displayLink(target:game!,selector:#selector(SlipGame.tick(_:)))
        l.add(to:.main,forMode:.common);game.link=l
        game.setting("fps",Settings.value("fps"));game.setting("window",Settings.value("window"))
        app.activate(ignoringOtherApps:true)
        app.run()
    }
}
