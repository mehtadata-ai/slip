import Cocoa
import SceneKit

/// Kinds of trackpad tap, each with its own switch in Settings. `find` follows the master switch only.
enum Feel:String {case pop="hapPop",catching="hapCatch",land="hapLand",rail="hapRail",bail="hapBail",ground="hapGround",menu="hapMenu",find="haptics"}

enum RunKind:String {case school,free,trial,park,attack}

/// What the interface asks of the game. Implement this once in the main app.
protocol GameLink:AnyObject {
    func start(_ run:RunKind)
    /// Start in a chosen park, by Arena id. Optional: see the extension below.
    func start(_ run:RunKind,arena:Int)
    /// Whether that mode can run in that park.
    func offers(_ run:RunKind,arena:Int)->Bool
    func restart()
    func setPaused(_ on:Bool)
    func leave()                                                     // back to the menu
    func touch(_ points:[AnyHashable:CGPoint],_ time:Double,_ aspect:Double)
    func pressure(_ value:Double,_ stage:Int)
    func button(_ down:Bool)                                         // click: pop charge
    func key(_ code:UInt16,_ down:Bool)                              // play keys the shell does not own
    func setting(_ key:String,_ value:Double)
    func demo(_ on:Bool)                                             // settings wants a live run behind it
    var summary:String {get}                                         // one line for Continue
    var resume:RunKind {get}
}

extension GameLink {
    /// Without host support the park is chosen through the two map settings the host already reads.
    /// Those reach all four parks in Free Roam and three in Score Attack.
    func start(_ run:RunKind,arena:Int){
        if arena==0 {Settings.set("streetMap",0);start(.free)}
        else {Settings.set("parkMap",Double(arena-1));start(run == .attack ? .attack:.park)}
    }
    func offers(_ run:RunKind,arena:Int)->Bool {!(run == .attack && arena==0)}
}

/// Transparent view above the SCNView. It owns every input event and decides who receives it.
final class OverlayView:NSView {
    weak var shell:Shell?
    private(set) var points=[AnyHashable:CGPoint](),aspect=1.6
    override init(frame:NSRect){
        super.init(frame:frame)
        wantsLayer=true;layer?.masksToBounds=true
        allowedTouchTypes=[.indirect];wantsRestingTouches=true;autoresizingMask=[.width,.height]
        pressureConfiguration=NSPressureConfiguration(pressureBehavior:.primaryAccelerator)
    }
    required init?(coder:NSCoder){fatalError()}
    override var acceptsFirstResponder:Bool {true}
    var takesTouches:Bool {!allowedTouchTypes.isEmpty}
    override func hitTest(_ p:NSPoint)->NSView? {self}
    override func acceptsFirstMouse(for e:NSEvent?)->Bool {true}
    override func updateTrackingAreas(){
        for t in trackingAreas {removeTrackingArea(t)}
        addTrackingArea(NSTrackingArea(rect:bounds,options:[.mouseMoved,.activeInKeyWindow,.inVisibleRect],owner:self))
    }
    private func at(_ e:NSEvent)->CGPoint {convert(e.locationInWindow,from:nil)}
    override func mouseMoved(with e:NSEvent){shell?.mouse(.moved,at(e))}
    override func mouseDown(with e:NSEvent){window?.makeFirstResponder(self);shell?.mouse(.down,at(e))}
    override func mouseDragged(with e:NSEvent){shell?.mouse(.dragged,at(e))}
    override func pressureChange(with event:NSEvent){
        shell?.readLoad(Double(event.pressure),event.stage)
    }
    override func mouseUp(with e:NSEvent){shell?.readLoad(0,0);shell?.mouse(.up,at(e))}
    override func rightMouseDown(with e:NSEvent){shell?.charge(true)}
    override func rightMouseUp(with e:NSEvent){shell?.readLoad(0,0);shell?.charge(false)}
    override func scrollWheel(with e:NSEvent){shell?.scroll(e)}
    override func keyDown(with e:NSEvent){shell?.key(e,true)}
    override func keyUp(with e:NSEvent){shell?.key(e,false)}
    private func read(_ e:NSEvent,_ clear:Bool=false){
        points.removeAll()
        if !clear {
            for t in e.touches(matching:.touching,in:self) {
                if t.deviceSize.height>0 {aspect=t.deviceSize.width/t.deviceSize.height}
                points[AnyHashable(t.identity as! NSObject)]=t.normalizedPosition
            }
        }
        shell?.touch(points,e.timestamp)
    }
    override func touchesBegan(with e:NSEvent){read(e)}
    override func touchesMoved(with e:NSEvent){read(e)}
    override func touchesEnded(with e:NSEvent){read(e)}
    override func touchesCancelled(with e:NSEvent){read(e,true)}
    func drop(){points.removeAll()}
    override func setFrameSize(_ s:NSSize){super.setFrameSize(s);shell?.layout()}
    override func viewDidChangeBackingProperties(){super.viewDidChangeBackingProperties();shell?.layout()}
}

/// Owns the screens, the flow between them, and the split between menu and gameplay input.
final class Shell {
    enum Mode:Equatable {case intro,menu,play,paused,results,settings,spots,tricks,progress,board}
    enum Mouse {case moved,down,dragged,up}
    let view:OverlayView,stage=Stage(),hud=HUD(),intro=Intro(),settings=SettingsScreen()
    let menu:KerbMenu,pause:KerbMenu
    let spots=SpotSelect(),tricks=TrickBook(),progress=ProgressScreen(),board=Workshop(),report=RunReport(),countdown=Countdown(),coach=RailCoach()
    private let parkCard=ParkCard(),parkPlan=ArenaPlan(),parkMe=deckMark(1.1),parkName=Loud(),pauseBox=CALayer()
    private var pending:NSHapticFeedbackManager.FeedbackPattern?,sinceLand=9.0,sinceFind=9.0,lastMap:HUDFrame.Map?,keyed=false,demoClock=0.0
    private(set) var kind=RunKind.school
    private var wanted:Int?,heldKey:UInt16?
    weak var game:GameLink?
    private(set) var mode=Mode.intro
    /// Which menu scene the background should play.
    var onScene:(String)->Void={_ in}
    private let canvas=CALayer(),headline=Loud(),sub=Loud()
    private var u=1.0,W=1512.0,H=900.0,behind=Mode.menu,demoing=false,awaitLift=false,locked=false
    private var scrollX=0.0,scrollY=0.0,scrollCool=0.0,hudShow=Spring(0,hz:2.6,damp:0.9),headShow=Spring(0,hz:2.8,damp:0.62),seams=0.0
    private var scene="title"

    init(frame:NSRect){
        view=OverlayView(frame:frame)
        Canvas.scale=max(2,NSScreen.main?.backingScaleFactor ?? 2)
        menu=KerbMenu([
            KerbItem(id:"continue",title:"CONTINUE",line:"Pick up where you left off"),
            KerbItem(id:"skate",title:"SKATE",line:"Choose a park and a mode",detail:"Four parks to roam, Score Attack and Time Trial"),
            KerbItem(id:"school",title:"SKATE SCHOOL",line:"Learn 18 tricks, one step at a time",detail:"Clear ground at your own speed"),
            KerbItem(id:"board",title:"BOARD",line:"Deck, wheels, trucks and saved setups"),
            KerbItem(id:"progress",title:"PROGRESS",line:"Session, career, records and goals")
        ],gutter:[
            KerbItem(id:"tricks",title:"Trick book",line:"Every trick, how to do it and how you're doing"),
            KerbItem(id:"settings",title:"Settings",line:"Tune the feel, the view and the HUD"),
            KerbItem(id:"quit",title:"Quit",line:"Close SLIP")
        ],hint:"← → choose    ↓ more    Return select")
        pause=KerbMenu([
            KerbItem(id:"resume",title:"RESUME",line:"Lift your fingers, then rest them again"),
            KerbItem(id:"restart",title:"RESTART",line:"Start this run again",detail:"Tricks you have learned are kept"),
            KerbItem(id:"tricks",title:"TRICK BOOK",line:"Look up a trick. Your run waits here"),
            KerbItem(id:"settings",title:"SETTINGS",line:"Your run waits here"),
            KerbItem(id:"menu",title:"MAIN MENU",line:"End this run")
        ],hint:"← → choose    Return select    Esc resume")
        view.shell=self
        canvas.anchorPoint = .zero;view.layer!.addSublayer(canvas)
        for l in [hud.root,countdown.root,settings.root,pauseBox,tricks.root,progress.root,board.root,spots.root,menu.root,pause.root,report.root,headline,sub,intro.root] {canvas.addSublayer(l)}
        for l in [parkPlan.root,parkMe,parkName,parkCard.root] as [CALayer] {pauseBox.addSublayer(l)}
        pauseBox.isHidden=true
        intro.onLand={[unowned self] in self.feel(.menu,.levelChange);self.stage.thud(5)}
        intro.onStart={[unowned self] in self.feel(.menu,.generic);self.enter(.menu)}
        for m in [menu,pause,report.menu] {m.onLand={[unowned self] in self.feel(.menu,.alignment)}}
        menu.onMove={[unowned self] id in self.look(id)}
        menu.onChoose={[unowned self] id in self.choose(id)}
        pause.onChoose={[unowned self] id in self.choose(id)}
        report.onChoose={[unowned self] id in self.choose(id)}
        report.onLand={[unowned self] in self.feel(.menu,.levelChange)}
        spots.onBegin={[unowned self] k,a in self.feel(.menu,.levelChange);self.begin(k,arena:a)}
        spots.offers={[unowned self] k,a in self.game?.offers(k,arena:a) ?? true}
        spots.onClose={[unowned self] in self.enter(.menu)}
        spots.onScene={[unowned self] id in guard self.mode == .spots else {return};self.stage.go(id.hasPrefix("arena") ? "arena":id);self.onScene(id)}
        spots.onTap={[unowned self] in self.feel(.menu,.alignment)}
        for x in [tricks,progress,board] as [Sheet] {
            x.onClose={[unowned self] in self.enter(self.behind)};x.onTap={[unowned self] in self.feel(.menu,.alignment)}
        }
        tricks.onPractice={[unowned self] i in self.feel(.menu,.levelChange);if i>=Lesson.list.count {self.beginRail(i-Lesson.list.count)} else {self.wanted=i;self.begin(.school)}}
        coach.onAgain={[unowned self] in self.again()}
        countdown.onTick={[unowned self] in self.feel(.menu,.alignment)}
        countdown.onGo={[unowned self] in
            // The game first hears about the fingers now, so its clock starts exactly here.
            self.feel(.menu,.levelChange)
            if self.view.points.count==2 {self.game?.touch(self.view.points,ProcessInfo.processInfo.systemUptime,self.view.aspect)}
            else if let k=self.heldKey {self.game?.key(k==125 ? 126:k,true)}
            self.heldKey=nil
        }
        settings.onClose={[unowned self] in self.enter(self.behind)}
        settings.onTap={[unowned self] in self.feel(.menu,.alignment)}
        settings.onDemo={[unowned self] d in
            guard self.behind == .menu else {return}
            let run=d == .hud || d == .world
            self.demoing=d == .hud;self.game?.demo(run);self.hud.reset()
            self.stage.menu(!run);self.stage.aside(run);self.layoutHUD()
        }
        settings.onSet={[unowned self] k in
            // Switching a tap on plays it, so you know what you've chosen.
            let sample:[String:(Feel,NSHapticFeedbackManager.FeedbackPattern)]=["haptics":(.find,.levelChange),"hapPop":(.pop,.levelChange),"hapCatch":(.catching,.alignment),"hapLand":(.land,.generic),"hapRail":(.rail,.alignment),"hapBail":(.bail,.generic),"hapGround":(.ground,.alignment)]
            if let s=sample[k] {if Settings.on(k) {self.feel(s.0,s.1)}} else {self.feel(.menu,.alignment)}
        }
        settings.touches={[unowned self] in self.view.points.values.map{$0}}
        settings.padAspect={[unowned self] in self.view.aspect}
        hud.haptic={[unowned self] p in self.feel(p == .generic ? .ground:.find,p)}
        hud.feelRail={[unowned self] in self.feel(.rail,.alignment)}
        Settings.onChange={[unowned self] k,v in self.apply(k,v)}
        for p in Settings.pages {for i in p.items {apply(i.key,Settings.value(i.key))}}
        hud.root.isHidden=true
        layout()
    }
    /// For the game's own patterns. They arrive without a reason, so the reason is read from the frame that follows.
    func tap(_ p:NSHapticFeedbackManager.FeedbackPattern){pending=p}
    private func settle(_ f:HUDFrame,_ events:[HUDEvent],_ dt:Double){
        sinceLand+=dt;sinceFind+=dt
        for e in events {if case .landed=e {sinceLand=0};if case .wheel=e {sinceFind=0}}
        guard let p=pending else {return}
        pending=nil
        let why:Feel
        if sinceFind<0.45 {why = .find} else {
            switch f.phase {
            case .bail:why = .bail
            case .grind,.manual:why = .rail
            case .air:why = .pop
            default:why=sinceLand<0.4 ? .land:.ground
            }
        }
        feel(why,p)
    }
    func feel(_ k:Feel,_ p:NSHapticFeedbackManager.FeedbackPattern){
        guard Settings.on("haptics"),Settings.on(k.rawValue),view.window?.isKeyWindow==true else {return}
        NSHapticFeedbackManager.defaultPerformer.perform(p,performanceTime:.now)
    }
    private func apply(_ k:String,_ v:Double){
        switch k {
        case "calm":Motion.reduced=v>0.5
        case "hud":hud.style=HUDStyle(rawValue:Int(v)) ?? .arcade
        case "hudscale":layout()
        case "padscale":hud.scale=v
        case "padview":hud.showPad=v>0.5
        case "outline","bold":Canvas.outline=Settings.value("outline")*(Settings.on("bold") ? 2:1)
        case "hand":hud.leftHanded=v>0.5
        case "units":hud.showSpeed=v>0.5
        case "adapt":hud.adaptive=v>0.5
        case "minimap":hud.map.turn=Minimap.Turn(rawValue:Int(v)) ?? .rotating
        case "mapwhole":hud.map.whole=v>0.5
        case "wheelhint":hud.map.hints=v>0.5
        case "focusbars":hud.focusBars=v>0.5
        default:break
        }
        game?.setting(k,v)
    }
    func layout(){
        let b=view.bounds
        guard b.width>10,b.height>10 else {return}
        CATransaction.begin();CATransaction.setDisableActions(true)
        // One design unit is one point on a 14-inch MacBook Pro.
        u=min(1.7,max(0.62,min(b.width/1440,b.height/880)))
        W=b.width/u;H=b.height/u
        canvas.bounds=CGRect(x:0,y:0,width:W,height:H);canvas.position = .zero
        canvas.transform=CATransform3DMakeScale(u,u,1)
        let s=CGSize(width:W,height:H)
        for m in [menu,pause] {m.layout(s)}
        for x in [spots,tricks,progress,board,report] as [Screen] {x.layout(s)}
        settings.layout(s);intro.layout(s);layoutHUD()
        CATransaction.commit()
    }
    private func layoutHUD(){
        var k=Settings.value("hudscale"),room=CGRect(x:0,y:0,width:W,height:H)
        if mode == .settings && demoing {room=settings.stage;k*=0.60}
        hud.root.anchorPoint = .zero
        hud.root.transform=CATransform3DIdentity
        let full=view.window?.styleMask.contains(.fullScreen) ?? false
        hud.inset=full || (mode == .settings && demoing) ? 0:24/(u*k)
        hud.layout(CGSize(width:room.width/k,height:room.height/k))
        hud.root.position=room.origin;hud.root.transform=CATransform3DMakeScale(k,k,1)
    }

    // MARK: Flow
    private func look(_ id:String){
        guard mode == .menu else {return}
        scene=id
        let shot=["skate":"arena\(spots.lastPark)","board":"deck","progress":"continue"][id] ?? id
        stage.go(shot.hasPrefix("arena") ? "arena":shot);onScene(shot)
    }
    func enter(_ m:Mode){
        let old=mode;mode=m
        menu.enter(m == .menu);pause.enter(m == .paused);report.enter(m == .results);settings.enter(m == .settings)
        spots.enter(m == .spots);tricks.enter(m == .tricks);progress.enter(m == .progress);board.enter(m == .board)
        if m != .play && m != .paused && m != .settings && m != .tricks {countdown.cancel()}
        if old == .play {Logbook.shared.save()}
        if old == .settings && m != .settings {
            if demoing || behind == .menu {game?.demo(false);hud.reset()}
            demoing=false;stage.aside(false)
        }
        switch m {
        case .menu:
            capture(false);stage.menu(true);intro.present(true)
            menu.detail("continue",game?.summary ?? "")
            look(menu.current.id)
        case .play:
            stage.menu(false);intro.present(false);awaitLift = !view.points.isEmpty
            game?.setPaused(false)
        case .paused:
            capture(false);game?.setPaused(true);awaitLift=true
            headline.set("PAUSED",.loud,150);sub.set("",.text,24);drawPause()
        case .results:capture(false);awaitLift=true
        case .settings:
            if behind == .menu {stage.go("settings")} else {stage.aside(true)}
            intro.present(false)
        case .spots:intro.present(false);stage.menu(true)
        case .tricks,.progress,.board:
            intro.present(false)
            if behind == .menu {
                stage.menu(true);stage.go(m == .board ? "workshop":"settings");onScene(m == .board ? "workshop":m == .tricks ? "tricks":"continue")
            } else {stage.aside(true)}
        case .intro:break
        }
        if [.tricks,.progress,.board].contains(old) {stage.aside(false)}
        headShow.target=m == .paused ? 1:0
        layoutHUD()
    }
    /// Opens a sheet over the main menu.
    func behindMenu(_ m:Mode){behind = .menu;enter(m)}
    private func choose(_ id:String){
        feel(.menu,.levelChange)
        switch id {
        case "continue":begin(game?.resume ?? .school)
        case "school":begin(.school)
        case "skate","spots":game?.leave();enter(.spots)
        case "board","deck":behind=mode;enter(.board)
        case "tricks":behind=mode;enter(.tricks)
        case "progress":behind=mode;enter(.progress)
        case "settings":behind=mode;enter(.settings)
        case "quit":capture(false);NSApp.terminate(nil)
        case "resume":enter(.play)
        case "restart":restart()
        case "menu":hud.reset();game?.leave();enter(.menu)
        case "back":if mode == .paused {enter(.play)}
        default:break
        }
    }
    func begin(_ r:RunKind,arena:Int?=nil){
        if r != .school {wanted=nil}
        endRail()
        kind=r;Logbook.shared.begin(r);hud.reset()
        if let a=arena {game?.start(r,arena:a)} else {game?.start(r)}
        arm();enter(.play)
    }
    // MARK: Rail lessons
    func beginRail(_ i:Int){
        let n=(i+RailCoach.count)%RailCoach.count
        if n==1 {begin(.park,arena:2)} else {begin(.school);game?.key(34,true)}
        coach.start(n);hud.coach=coach
    }
    private func endRail(){coach.stop();hud.coach=nil}
    /// Back to the start of the run-up, with whatever is steering still in charge.
    private func again(){
        guard mode == .play else {return}
        Logbook.shared.begin(kind);game?.restart()
        if view.points.count==2 {game?.touch(view.points,ProcessInfo.processInfo.systemUptime,view.aspect)}
        else if keyed {game?.key(126,true)}
    }
    private func drawPause(){
        guard let m=lastMap else {pauseBox.isHidden=true;return}
        pauseBox.isHidden=false
        let p=Logbook.shared.park(m.arena.id),R=min(196,H*0.225),c=CGPoint(x:W-60-R,y:H-54-R)
        parkPlan.draw(m.arena,scale:R/Arena.radius,ridden:p.hits,wheels:m.found.union(Parks.wheels(m.arena.id)))
        parkPlan.root.position=c
        let q=parkPlan.rider(m.x,m.z);parkMe.position=CGPoint(x:c.x+q.x,y:c.y+q.y);parkMe.transform=CATransform3DMakeRotation(-m.bearing,0,0,1)
        parkName.set(Parks.names[m.arena.id],.loud,38);parkName.position=CGPoint(x:62,y:H-222)
        parkCard.draw(m.arena.id,width:W-2*R-190);parkCard.root.position=CGPoint(x:62,y:H-238)
    }
    private func restart(){Logbook.shared.begin(kind);hud.reset();game?.restart();arm();enter(.play)}
    private func arm(){
        heldKey=nil
        if (kind == .attack || kind == .trial) && Settings.on("countdown") {countdown.arm()} else {countdown.cancel()}
    }
    /// Call when a race ends.
    func finishScore(_ points:Int,_ best:Int){
        guard mode == .play else{return}
        var r=Logbook.shared.attack(points,known:best)
        let all=r.record
        if let m=lastMap {r=Logbook.shared.attack(points,park:m.arena.id)}
        report.score(points,old:r.old,record:r.record,place:lastMap.map{Parks.names[$0.arena.id]},overall:all)
        enter(.results)
    }
    func finish(_ time:Double,gates:Int,penalty:Double){
        guard mode == .play else {return}
        let r=Logbook.shared.trial(time);report.trial(time,gates:gates,penalty:penalty,old:r.old,record:r.record)
        enter(.results)
    }
    func focusLost(){view.drop();game?.touch([:],0,1.6);if mode == .play {enter(.paused)};capture(false)}

    // MARK: Input. Menus never see play gestures, and play never sees the gesture that opened it.
    private func screen()->Screen? {
        switch mode {
        case .menu:return menu
        case .paused:return pause
        case .results:return report
        case .spots:return spots
        case .tricks:return tricks
        case .progress:return progress
        case .board:return board
        case .settings:return settings
        default:return nil
        }
    }
    private func local(_ p:CGPoint)->CGPoint {CGPoint(x:p.x/u,y:p.y/u)}
    func mouse(_ e:Mouse,_ p:CGPoint){
        if mode == .play {if e == .down {charge(true)};if e == .up {charge(false)};return}
        if mode == .intro {if e == .down {intro.skip()};return}
        let s=screen(),q=local(p)
        switch e {
        case .moved:s?.hover(q)
        case .down:s?.press(q)
        case .dragged:s?.drag(q)
        case .up:s?.release()
        }
    }
    func readLoad(_ value:Double,_ stage:Int){
        if mode == .play && !countdown.active && !awaitLift {game?.pressure(value,stage)}
    }
    func charge(_ down:Bool){if mode == .play && !countdown.active {game?.button(down)}}
    func scroll(_ e:NSEvent){
        guard mode != .play,mode != .intro,let s=screen(),e.momentumPhase==[] else {return}
        if e.phase == .began {scrollX=0;scrollY=0}
        scrollX+=e.scrollingDeltaX;scrollY+=e.scrollingDeltaY
        guard scrollCool<=0 else {return}
        if abs(scrollX)>38 && abs(scrollX)>abs(scrollY) && mode != .settings && mode != .progress {
            s.key(scrollX<0 ? .right:.left);scrollX=0;scrollY=0;scrollCool=0.11
        } else if abs(scrollY)>38 && abs(scrollY)>abs(scrollX) {
            s.key(scrollY<0 ? .down:.up);scrollX=0;scrollY=0;scrollCool=0.11
        }
    }
    func key(_ e:NSEvent,_ down:Bool){
        if e.modifierFlags.contains(.command) {if down && e.keyCode==12 {NSApp.terminate(nil)};return}
        press(e.keyCode,down,repeated:down && e.isARepeat,shift:e.modifierFlags.contains(.shift))
    }
    var toggleStats:()->Void={}
    func press(_ code:UInt16,_ down:Bool,repeated:Bool=false,shift:Bool=false){
        if code==50 {if down && !repeated {toggleStats()};return}
        if mode == .intro {if down && !repeated {intro.skip()};return}
        if mode == .play {
            if down && repeated {return}
            if down && (code==53 || code==35) {enter(.paused);return}
            if down && code==2 {Settings.set("padview",Settings.on("padview") ? 0:1);return}
            if down && code==11 {enter(.paused);behind = .paused;enter(.tricks);return}
            if down && code==15 {restart();return}
            if down && coach.active != nil && (code==38 || code==40) {beginRail(coach.active!+(code==40 ? 1:-1));return}
            if down && [123,124,126].contains(code) {keyed=true}
            if countdown.active {
                // Arrow keys start the count too, for playing without a trackpad.
                if down && [123,124,125,126].contains(code) {heldKey=code}
                return
            }
            game?.key(code,down);return
        }
        guard down,let s=screen() else {return}
        switch code {
        case 123:s.key(.left)
        case 124:s.key(.right)
        case 125:s.key(.down)
        case 126:s.key(.up)
        case 36,49,76:if !repeated {s.key(.enter)}
        case 53:if !repeated {s.key(.back)}
        case 35 where mode == .paused:s.key(.back)
        case 1:if !repeated {s.key(.save)}
        case 48:s.key(shift ? .previous:.next)
        default:break
        }
    }
    func touch(_ p:[AnyHashable:CGPoint],_ time:Double){
        guard mode == .play else {return}
        if awaitLift {if p.isEmpty {awaitLift=false};return}
        if p.count==2 {capture(true);keyed=false}
        if countdown.active {return}
        game?.touch(p,time,view.aspect)
    }
    func capture(_ on:Bool){
        guard locked != on else {return}
        if on {
            guard let w=view.window,w.isKeyWindow,NSApp.isActive else {return}
            CGAssociateMouseAndMouseCursorPosition(0);NSCursor.hide();locked=true
        } else {CGAssociateMouseAndMouseCursorPosition(1);NSCursor.unhide();locked=false}
    }

    // MARK: Frame
    /// Feeds the logbook, and steps the game to the lesson chosen in the trick book.
    private func track(_ f:HUDFrame,_ events:[HUDEvent],_ dt:Double){
        guard mode == .play else {return}
        if let want=wanted,let l=f.lesson,l.drill.isEmpty {
            if l.index==want {wanted=nil} else {
                let n=l.count,ahead=(want-l.index+n)%n
                game?.key(ahead<=n/2 ? 40:38,true)
            }
        }
        if f.lesson?.drill.hasPrefix("REPLAY")==true {return}
        // The game restarted by itself, for example when switching rail drills.
        if f.time+0.25<Logbook.shared.run.seen {Logbook.shared.begin(kind)}
        Logbook.shared.read(f,events,dt)
    }
    func tick(_ dt:Double,_ frame:HUDFrame,_ events:[HUDEvent]){
        CATransaction.begin();CATransaction.setDisableActions(true)
        scrollCool-=dt
        intro.tick(dt,mode == .intro ? view.points.values.map{$0}:[])
        menu.tick(dt);pause.tick(dt)
        for x in [spots,tricks,progress,board,report] as [Screen] {x.tick(dt)}
        if mode == .play {countdown.tick(dt,ready:!awaitLift && (view.points.count==2 || heldKey != nil),W,H)} else {countdown.root.isHidden=true}
        countdown.root.isHidden=mode != .play
        var frame=frame
        if mode == .play {
            settle(frame,events,dt);lastMap=frame.map
            if coach.active != nil && frame.lesson?.drill.hasPrefix("REPLAY") != true {
                // Leaving the drill by hand ends the lesson.
                if coach.roams ? frame.map==nil:frame.lesson?.drill.hasPrefix("Rail")==false && frame.time>0.5 {endRail()}
                else {coach.read(frame,events,dt);frame.lesson=coach.lesson}
            }
        } else {pending=nil}
        track(frame,events,dt)
        for n in Logbook.shared.takeNews() {hud.announce(n)}
        if mode == .settings && demoing {
            // Settings has no park behind it, so the map tours a real one. This is the only invented pose.
            demoClock+=dt;let t=demoClock*0.28
            frame.map=HUDFrame.Map(arena:Parks.all[1],x:13*sin(t),z:13*cos(t),bearing:t+Double.pi/2,found:[0])
        }
        if mode == .settings {
            var live=PadFrame();live.aspect=view.aspect
            let p=view.points.values.sorted{$0.y>$1.y}
            if p.count>0 {live.front=p[0]};if p.count>1 {live.rear=p[1]}
            live.popDistance=(Settings.on("expert") ? 0.077:0.054)*(1-Settings.value("pop")*0.08)
            settings.padFeed=live
        }
        settings.tick(dt)
        let playing=mode == .play || (mode == .settings && demoing)
        hudShow.target=playing ? 1:0;hudShow.step(dt)
        hud.root.isHidden=hudShow.x<0.01;hud.root.opacity=Float(clamp(hudShow.x))
        if !hud.root.isHidden {
            if playing {
                hud.handle(events)
                for e in events {
                    if case .railDone(let r)=e,!r.out {feel(.rail,.generic);stage.thud(4)}
                    if case .landed(_,let clean,_,_)=e {feel(.land,.generic);stage.thud(clean ? 5:9)}
                    if case .pop=e {feel(.pop,.levelChange)}
                    if case .caught=e {feel(.catching,.alignment)}
                    if case .bail=e {feel(.bail,.generic);stage.thud(14)}
                }
            }
            hud.prompt=mode != .play || !view.takesTouches ? "":awaitLift ? "Lift your fingers first":countdown.active ? "":frame.phase == .idle && frame.pad.front==nil ? "Rest two fingers to roll":""
            var shown=frame
            if countdown.active {
                // The game hasn't been told about these fingers yet, but the player should see them land.
                let p=view.points.values.sorted{$0.y>$1.y}
                shown.pad.aspect=view.aspect
                if p.count>0 {shown.pad.front=p[0]};if p.count>1 {shown.pad.rear=p[1]}
            }
            hud.update(shown,mode == .paused ? 0:dt)
        }
        headShow.step(dt)
        let h=clamp(headShow.x)
        pauseBox.isHidden=h<0.01 || lastMap==nil;pauseBox.opacity=Float(h)
        headline.isHidden=h<0.01;sub.isHidden=h<0.01;headline.opacity=Float(h);sub.opacity=Float(h)
        headline.position=CGPoint(x:56-60*(1-headShow.x),y:H-178);sub.position=CGPoint(x:62-60*(1-headShow.x),y:H-222)
        CATransaction.commit()
    }
}
