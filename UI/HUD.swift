import Cocoa
import QuartzCore

/// The gameplay HUD. No panels: every element is die-cut paint that appears when its system matters.
final class HUD {
    let root=CALayer(),pad=PadLayer()
    private let verdict=VerdictCard(),lessonCard=LessonCard(),pushMark=PushMark(),clockTag=Loud()
    private var clockKick=Spring(1,hz:5,damp:0.45),lastSecond = -1
    var style=HUDStyle.arcade {didSet{relayout()}}
    var showPad=true
    /// Room for the window buttons. Zero in full screen.
    var inset=0.0
    var scale=1.0 {didSet{relayout()}}
    var showSpeed=true,focusBars=true
    var leftHanded=false {didSet{relayout()}}
    /// One plain instruction, shown low in the frame when the board cannot move yet.
    var prompt=""
    private let ask=Loud()
    private var askShow=Spring(0,hz:3,damp:0.8)
    var haptic:(NSHapticFeedbackManager.FeedbackPattern)->Void={_ in}
    let map=Minimap(),railMeter=RailMeter()
    /// Set while a rail lesson runs.
    weak var coach:RailCoach?
    /// Instruments leave while they can't help with what the board is doing.
    var adaptive=true
    var feelRail:()->Void={}
    private var calm=Spring(1,hz:3,damp:1),railBack=block(Ink.tar),railBar=block(Ink.chalk),popHint=Loud()
    private var W=1512.0,H=900.0,time=0.0
    private var f=HUDFrame()

    // Score
    private let scoreBox=CALayer(),score=Loud(),scoreTag=TextInk()
    private var shown=0.0,scoreKick=Spring(1,hz:4.5,damp:0.4)
    // The line: one stone for each trick in the combo
    private final class Stone {
        let layer=CALayer(),face=block(nil,Surface.concrete),paint=block(nil,Surface.paint),label=TextInk()
        var name="",w=0.0,x=Spring(0,hz:4,damp:0.7),y=Spring(-60,hz:4.2,damp:0.55)
        var vx=0.0,vy=0.0,spin=0.0,angle=0.0,life=1.0,exit=0      // 1 banked, 2 bailed
        init(_ s:String,_ seed:Int){
            name=s;label.fillColor=Ink.tar;label.set(s,.loud,29)
            w=label.width+32
            face.frame=CGRect(x:0,y:0,width:w-3,height:42);paint.frame=face.frame
            Surface.window(face,w,42,seed);Surface.window(paint,w,42,seed+3)
            face.borderColor=Ink.tar;face.borderWidth=0
            let edge=block(Ink.tar);edge.frame=CGRect(x:-3.5,y:-3.5,width:w+4,height:49)
            label.position=CGPoint(x:14.5,y:10.5)
            for l in [edge,face,paint,label] {layer.addSublayer(l)}
        }
    }
    private var stones=[Stone](),seed=0
    private let lineBox=CALayer(),timer=block(Ink.chalk),timerBack=block(Ink.tar),multi=Loud(),pending=Loud()
    private var multiKick=Spring(1,hz:5,damp:0.36),lastChain=0,lineLeft=0.0,lineShow=Spring(0,hz:3,damp:0.9)
    // Trick call
    private struct Letter {let layer:Loud;var x:Double;var s:Spring;var delay:Double}
    private let callBox=CALayer(),grade=Loud()
    private var letters=[Letter](),callAge=9.0,callName="",gradeAge=9.0,gradeKick=Spring(1,hz:5,damp:0.4)
    // Flight arc and charge
    private let arcBox=CALayer(),arcBack=shape(stroke:Ink.tar,11),arcFlick=shape(stroke:Ink.chalk,5),arcCatch=shape(stroke:Ink.yellow,5)
    private let marker=CALayer(),spinner=CALayer(),arcWord=Loud(),ghost=shape(stroke:Ink.chalk,3),zone=shape(stroke:Ink.yellow,7),zoneBack=shape(stroke:Ink.tar,13)
    private let turns=(0..<4).map{_ in shape(stroke:Ink.chalk,4.5)},turnsBack=(0..<4).map{_ in shape(stroke:Ink.tar,10)}
    private var arcShow=Spring(0,hz:5,damp:0.9),caughtKick=Spring(1,hz:6,damp:0.4),arcHeight=110.0
    // Speed, flow
    private let speed=Loud(),speedTag=TextInk(),flowBox=CALayer(),flowRing=shape(stroke:Ink.pink,8),flowBack=shape(stroke:Ink.tar,14),flowBase=shape(stroke:Ink.fade(Ink.chalk,0.42),3),flowKey=Loud(),flowTag=Loud()
    private var flowKick=Spring(1,hz:4,damp:0.35),flowX=Spring(0,hz:3,damp:0.9),wasReady=false
    private let barTop=block(Ink.tar),barBottom=block(Ink.tar)
    private var focus=Spring(0,hz:3.2,damp:0.85)
    // Balance
    private let beam=CALayer(),beamBack=shape(stroke:Ink.tar,14),beamSafe=shape(stroke:Ink.chalk,5),beamLeft=shape(stroke:Ink.orange,7),beamRight=shape(stroke:Ink.orange,7),beamTicks=shape(stroke:Ink.chalk,3),rider=SideBoard(),beamWord=Loud()
    private var beamShow=Spring(0,hz:4.5,damp:0.7)
    // Context: lesson, race, challenge, level
    private let info=CALayer(),infoSmall=Loud(),infoBig=Loud(),infoCue=Loud(),infoTip=Loud()
    private let raceBig=Loud(),raceTicks=shape(stroke:Ink.chalk,6),raceBack=shape(stroke:Ink.tar,12),raceDone=shape(stroke:Ink.orange,6)
    private let level=CALayer(),levelTag=Loud(),levelBase=block(Ink.tar),levelBar=block(Ink.orange)
    private var levelShow=Spring(0,hz:3,damp:0.8),levelHold=0.0,levelX=Spring(0,hz:2,damp:1)
    // Stickers
    private struct Slap {let layer:CALayer;var kick:Spring;var age=0.0;var fall=0.0}
    private var slaps=[Slap](),queue=[(String,String,CGColor)]()

    init(){
        scoreTag.fillColor=Ink.chalk
        for l in [barTop,barBottom,arcBox,beam,scoreBox,info,lineBox,callBox,speed,flowBox,level,raceBack,raceTicks,raceDone,raceBig,clockTag,map.root,railMeter.root,verdict.root,lessonCard.root,pushMark.root,ask,pad.root] {root.addSublayer(l)}
        scoreBox.addSublayer(score)
        for l in [timerBack,timer,multi,pending] {lineBox.addSublayer(l)}
        callBox.addSublayer(grade)
        for l in [arcBack,arcFlick,arcCatch,ghost,zoneBack,zone,marker,arcWord] {arcBox.addSublayer(l)}
        for l in turnsBack+turns {arcBox.addSublayer(l)}
        ghost.lineDashPattern=[1,8]
        // End-on view of the deck, which rolls with the real board.
        let slab=CGMutablePath();slab.move(to:.init(x:-17,y:3));slab.addLine(to:.init(x:17,y:3))
        spinner.addSublayer(shape(slab,stroke:Ink.tar,13));spinner.addSublayer(shape(slab,stroke:Ink.chalk,6))
        let w=CGMutablePath();for x in [-12.0,12] {w.addEllipse(in:.init(x:x-4.5,y:-9,width:9,height:9))}
        spinner.addSublayer(shape(w,fill:Ink.orange,stroke:Ink.tar,2.5));marker.addSublayer(spinner)
        let ring=CGMutablePath();ring.addArc(center:.zero,radius:27,startAngle:.pi/2,endAngle:-.pi*1.5,clockwise:true)
        for l in [flowBack,flowBase,flowRing] {l.path=ring;flowBox.addSublayer(l)}
        flowRing.lineCap = .butt
        flowBox.addSublayer(flowKey);flowBox.addSublayer(flowTag)
        for l in [beamBack,beamSafe,beamLeft,beamRight,beamTicks,rider,beamWord,railBack,railBar,popHint] as [CALayer] {beam.addSublayer(l)}
        func arc(_ a:Double,_ b:Double)->CGPath {
            let p=CGMutablePath();p.addArc(center:.init(x:0,y:-330),radius:330,startAngle:Double.pi/2-a,endAngle:Double.pi/2-b,clockwise:true);return p
        }
        beamBack.path=arc(-0.5,0.5);beamSafe.path=arc(-0.33,0.33);beamLeft.path=arc(-0.5,-0.36);beamRight.path=arc(0.36,0.5)
        let ticks=CGMutablePath();ticks.move(to:.init(x:0,y:-14));ticks.addLine(to:.init(x:0,y:-4));beamTicks.path=ticks
        for l in [infoSmall,infoBig,infoCue,infoTip] {info.addSublayer(l)}
        for l in [levelBase,levelBar,levelTag] {level.addSublayer(l)}
        raceBack.lineCap = .butt;raceTicks.lineCap = .butt;raceDone.lineCap = .butt
        relayout()
    }
    func layout(_ s:CGSize){W=s.width;H=s.height;relayout()}
    private func relayout(){
        let arcade=style == .arcade
        root.frame=CGRect(x:0,y:0,width:W,height:H)
        scoreBox.position=CGPoint(x:44,y:H-88-inset);info.position=CGPoint(x:44,y:H-44-inset)
        speed.position=CGPoint(x:44,y:44);pushMark.root.position=CGPoint(x:44,y:98)
        verdict.root.position=CGPoint(x:44,y:H*0.52);lessonCard.root.position=CGPoint(x:44,y:H-44-inset)
        flowBox.position=CGPoint(x:76,y:arcade ? 152:128)
        arcBox.position=CGPoint(x:min(W/2+190,W-272),y:H*0.36)
        beam.position=CGPoint(x:W/2,y:H*0.60);railMeter.root.position=CGPoint(x:W/2,y:H*0.60)
        let mr=(arcade ? 92.0:78)*scale;map.layout(mr);map.root.position=CGPoint(x:W-44-mr,y:H-40-inset*0.6-mr)
        callBox.position=CGPoint(x:W/2,y:arcade ? H*0.755:H*0.80)
        raceBig.position=CGPoint(x:W/2,y:H-88)
        barTop.frame=CGRect(x:0,y:H,width:W,height:60);barBottom.frame=CGRect(x:0,y:-60,width:W,height:60)
        let pw=(arcade ? 262.0:220)*scale
        pad.compact = !arcade;pad.size(pw,aspect:pad.w/pad.h)
        // In a narrow frame the pad moves up so the combo line can pass beneath it.
        pad.root.position=CGPoint(x:leftHanded ? 300:W-44-pw,y:W<1100 ? 142:66)
    }
    /// Clears everything transient, for a new run or when leaving play.
    func reset(){
        for s in stones {s.layer.removeFromSuperlayer()};stones=[]
        for l in letters {l.layer.removeFromSuperlayer()};letters=[]
        for s in slaps {s.layer.removeFromSuperlayer()};slaps=[];queue=[]
        verdict.clear();pad.clear();lessonCard.reset();lastSecond = -1
        callAge=9;gradeAge=9;shown=0;lastChain=0;levelHold=0;lineShow.snap(0);callName=""
    }

    // MARK: Events
    func handle(_ events:[HUDEvent]){
        for e in events {
            if coach==nil {lessonCard.handle(e,f)}
            switch e {
            case .railOn(let move,_):
                verdict.clear();if Settings.on("fbCalls") {spell(move.rawValue)}
            case .railDone(let r):
                if r.metres<1 {grab("Stay on for 1 m to score",Ink.chalk)}
                else if Settings.on("fbGrades") {bang((r.out ? "POP OUT  ":"")+String(format:"%.1f m",r.metres)+(style == .arcade ? "  +"+number(r.points):""),Ink.chalk)}
            case .feature,.cleared:break
            case .wheel(_,let n,let kept):
                queue.append(kept ? (n==3 ? "Every wheel in this park":"Hidden wheel","\(n) OF 3",Ink.pink):("Wheels only count in Free Roam","HIDDEN WHEEL",Ink.pink))
                wheels=n
            case .push(let k):guard Settings.on("fbPush") else {continue};pushMark.push(k);pad.pushed();haptic(.generic)
            case .pushRefused(let s):if Settings.on("fbPush") {pushMark.refuse(s)}
            case .verdict(let a):judge(a)
            case .pop(let perfect):
                pad.hit();verdict.clear()
                if perfect && Settings.on("fbGrades") {bang("PERFECT POP",Ink.yellow)}
            case .trick(let name):
                // A plain pop is a means to an end. Name it once it lands, not across the middle of the view.
                let plain=name=="OLLIE" || name=="NOLLIE"
                if style == .arcade && Settings.on("fbCalls") && !(plain && adaptive) {spell(name)}
                if name != "OLLIE" && name != "NOLLIE" {pad.say(name)}
            case .caught:caughtKick.v=14
            case .landed(let name,let clean,let points,let extra):
                if style != .arcade && Settings.on("fbCalls") {spell(name)}
                guard Settings.on("fbGrades") else {continue}
                if style != .realistic || !clean {
                    var s=clean ? "CLEAN":"ROUGH"
                    if adaptive && (name=="OLLIE" || name=="NOLLIE") {s=name+"  "+s}
                    if style == .arcade {s+="  +"+number(points);if !extra.isEmpty {s+="   "+extra}}
                    bang(s,clean ? Ink.chalk:Ink.orange)
                }
            case .bail(let why):
                for s in stones where s.exit==0 {
                    s.exit=2;s.vx=Double.random(in:-150...150);s.vy=Double.random(in:140...380);s.spin=Double.random(in:-5...5)
                }
                spell("BAIL");gradeAge=9;_=why
            case .banked(let n):
                for s in stones where s.exit==0 {s.exit=1}
                scoreKick.v=7;levelHold=3
                if style == .arcade && Settings.on("fbGrades") {bang("BANKED  +"+number(n),Ink.chalk)}
            // The host also names wheels as a bonus. The sticker already covers it.
            case .bonus(let name,_) where name.hasPrefix("WHEEL  ") || name.hasPrefix("ALL 3 HIDDEN"):break
            case .bonus(let name,let n):bang(n>0 ? "\(name)  +"+number(n):name,Ink.chalk)
            case .missed(let why):pad.miss(why)
            case .discovered(let n,let i,let total):queue.append(("New trick, \(i) of \(total)",n,Ink.pink))
            case .best(let n):queue.append(("Your best line yet",number(n),Ink.yellow))
            case .levelUp(let n):queue.append(("Level up","LEVEL \(n)",Ink.orange))
            }
        }
    }
    private var wheels=0
    private func grab(_ s:String,_ c:CGColor){bang(s,c,.text)}
    /// Park challenges and completion.
    func announce(_ n:Logbook.News){queue.append((n.small,n.big,n.park ? Ink.yellow:Ink.orange))}
    private func number(_ n:Int)->String {
        let s=String(abs(n));var out=""
        for (i,c) in s.enumerated() {if i>0 && (s.count-i)%3==0 {out+=","};out.append(c)}
        return (n<0 ? "-":"")+out
    }
    private func bang(_ s:String,_ c:CGColor,_ face:Face = .wide){
        gradeAge=0;grade.colour=c;grade.set(s,face,style == .arcade ? 23:17,align:.centre,maxWidth:W*0.6);gradeKick.snap(1);gradeKick.v=6
    }
    private func spell(_ s:String){
        guard s != callName || callAge>0.25 else {return}
        for l in letters {l.layer.removeFromSuperlayer()}
        letters=[];callName=s;callAge=0
        let size=style == .arcade && f.lesson != nil ? 60:style == .arcade ? min(104,W*0.86/Double(max(5,s.count))*1.9):52.0
        var x=0.0
        for (i,c) in s.enumerated() {
            let w=Glyphs.line(String(c),.loud,size,0).width
            if c != " " {
                let l=Loud(.loud,size,s=="BAIL" ? Ink.orange:Ink.chalk,String(c),align:.centre)
                var spring=Spring(Motion.reduced ? 1:1.9,hz:4.8,damp:0.46);spring.target=1
                letters.append(Letter(layer:l,x:x+w/2,s:spring,delay:Motion.reduced ? 0:Double(i)*0.017))
                callBox.addSublayer(l)
            }
            x+=w+size*0.012
        }
        for i in letters.indices {letters[i].x-=x/2}
    }
    private func slap(_ small:String,_ big:String,_ c:CGColor){
        let l=CALayer(),t=TextInk(big,.loud,58,Ink.tar),s=TextInk(small,.text,17,Ink.tar)
        let w=max(t.width,s.width)+48
        let plate=CGPath(roundedRect:.init(x:-w,y:-52,width:w,height:104),cornerWidth:7,cornerHeight:7,transform:nil)
        l.addSublayer(shape(plate,fill:Ink.chalk,stroke:Ink.tar,3))
        let inner=block(c);inner.frame=CGRect(x:-w+8,y:-44,width:w-16,height:60);l.addSublayer(inner)
        t.position=CGPoint(x:-w+24,y:-35);s.position=CGPoint(x:-w+24,y:26);l.addSublayer(t);l.addSublayer(s)
        root.addSublayer(l);l.position=CGPoint(x:W-46,y:slapY)
        var k=Spring(1.7,hz:4.6,damp:0.5);k.target=1
        if small.contains("heel") && c==Ink.pink {
            // The wheel itself, rolled up against the sticker.
            let o=CALayer();o.position=CGPoint(x:-w-46,y:0)
            for (r,f) in [(39.0,Ink.tar),(35.0,Ink.pink),(15.0,Ink.chalk),(6.0,Ink.tar)] {o.addSublayer(shape(CGPath(ellipseIn:.init(x:-r,y:-r,width:2*r,height:2*r),transform:nil),fill:f))}
            l.addSublayer(o)
        }
        slaps.append(Slap(layer:l,kick:k));haptic(.levelChange)
    }

    // MARK: Frame
    func update(_ frame:HUDFrame,_ dt:Double){
        f=frame;time+=dt
        let arcade=style == .arcade,minimal=style == .minimal
        let guide=Settings.on("fbRail") ? f.rail:nil
        if railMeter.update(f.phase == .bail ? nil:guide,dt) && dt>0 {feelRail()}
        let busy=f.phase == .air || f.phase == .grind || f.phase == .manual || (guide?.close ?? false)
        calm.target=adaptive && busy ? 0:1;calm.step(dt)
        map.update(minimal || f.lesson != nil ? nil:f.map,target:guide != nil && guide!.close ? guide!.index:nil,dt)
        map.root.opacity=Float(mix(0.38,1,clamp(calm.x)))
        // Score and lesson share the top-left corner. A lesson outranks a score.
        let lesson=f.lesson
        scoreBox.isHidden = f.race?.total == 0 ? false:(!arcade || lesson != nil || f.race != nil)
        if f.score<Int(shown) {shown=Double(f.score)}
        shown=abs(Double(f.score)-shown)<1 ? Double(f.score):mix(shown,Double(f.score),1-exp(-dt*9))
        score.set(number(Int(shown)),.digits,76)
        scoreKick.step(dt);scoreKick.target=1
        score.transform=CATransform3DMakeScale(scoreKick.x,scoreKick.x,1)
        info.isHidden=true;lessonCard.root.isHidden=lesson==nil
        if let l=lesson {lessonCard.update(l,f,dt,W,small:minimal,coach:coach)}
        verdict.tick(dt);pushMark.tick(dt)
        pushMark.root.position=CGPoint(x:speed.isHidden ? 44:44+speed.width+14,y:46)
        // Leave the running clock its own space at the top.
        callBox.position=CGPoint(x:W/2,y:H*(style == .arcade ? (lesson != nil ? 0.70:f.race==nil ? 0.755:0.70):0.80))
        pad.demo=lesson
        // Race
        for l in [raceBack,raceTicks,raceDone] {l.isHidden=f.race==nil}
        clockKick.target=1;clockKick.step(dt);clockTag.isHidden=f.timeLeft==nil
        raceBig.isHidden=f.race==nil
        if let r=f.race {
            if let left=f.timeLeft {
                // Ten seconds out the clock turns yellow and beats once a second.
                let s=Int(left.rounded(.up))
                if s != lastSecond {if s<=10 && lastSecond>=0 {clockKick.snap(1.35);haptic(.alignment)};lastSecond=s}
                raceBig.colour=left<=10 ? Ink.yellow:Ink.chalk
                raceBig.set(left<10 ? String(format:"%.1f",left):"\(s)",.digits,left<=10 ? 104:84,align:.centre)
                clockTag.set(left<=5 && f.pending>0 ? "Points in your line will count":"",.text,18,align:.centre);clockTag.position=CGPoint(x:W/2,y:H-128)
            } else {
                raceBig.colour=Ink.chalk
                raceBig.set(String(format:"%d:%05.2f",Int(r.time)/60,r.time.truncatingRemainder(dividingBy:60)),.digits,72,align:.centre)
            }
            raceBig.transform=CATransform3DMakeScale(clockKick.x,clockKick.x,1)
            let base=CGMutablePath(),done=CGMutablePath()
            for i in 0..<r.total {
                let x=W/2+(Double(i)-Double(r.total-1)/2)*22,p=i<r.gate ? done:base
                p.move(to:.init(x:x-3,y:H-122));p.addLine(to:.init(x:x+3,y:H-106))
            }
            let all=CGMutablePath();all.addPath(base);all.addPath(done)
            raceBack.path=all;raceTicks.path=base;raceDone.path=done
        }
        askShow.target=prompt.isEmpty ? 0:1;askShow.step(dt)
        if !prompt.isEmpty {ask.set(prompt,.loud,46,align:.centre)}
        ask.opacity=Float(clamp(askShow.x));ask.isHidden=askShow.x<0.01
        ask.position=CGPoint(x:W/2,y:H*0.60-14*(1-askShow.x))
        line(dt,arcade);call(dt);flight(dt);meters(dt,arcade,minimal);stickers(dt)
        pad.root.isHidden = !showPad
        pad.update(f.pad,dt)
    }
    /// Gameplay copy uses F and R. Say which finger that is.
    private func judge(_ a:Attempt){
        let level=Int(Settings.value("coach")),school=f.lesson != nil
        guard level==0 || level==1 && school else {return}
        // Clean landings speak for themselves outside school.
        if a.kind == .clean && (!school || a.needed==0) {verdict.clear();return}
        verdict.show(a,brief:style == .minimal,maxWidth:W*0.32)
    }
    static func plain(_ s:String)->String {
        var t=s.replacingOccurrences(of:"  ",with:" ")
        t=t.replacingOccurrences(of:"\\bF\\b",with:"front finger",options:.regularExpression)
        t=t.replacingOccurrences(of:"\\bR\\b",with:"rear finger",options:.regularExpression)
        return t.prefix(1).uppercased()+t.dropFirst()
    }

    private func line(_ dt:Double,_ arcade:Bool){
        if f.chain>lastChain,let name=f.line.last {
            seed+=1;let s=Stone(name,seed);stones.append(s);lineBox.addSublayer(s.layer);multiKick.v=9
            s.x.snap(0)
            let live=stones.filter{$0.exit==0}
            if live.count>4 {live[0].exit=1}
        }
        lastChain=f.chain
        if f.chain==0 {for s in stones where s.exit==0 {s.exit=1}}
        let live=stones.filter{$0.exit==0},total=live.reduce(0){$0+$1.w}
        let left=(W-total)/2,y=62.0
        var x=left
        for s in live {
            if s.x.target==0 {s.x.snap(x)}
            s.x.target=x;s.y.target=y;x+=s.w
            s.paint.opacity=s===live.last ? 1:0
            s.x.step(dt);s.y.step(dt)
            s.layer.position=CGPoint(x:s.x.x,y:s.y.x)
        }
        for s in stones where s.exit != 0 {
            s.life-=dt*(s.exit==1 ? 3.2:0.9)
            if s.exit==1 {
                s.y.target=y+70;s.y.step(dt);s.layer.opacity=Float(max(0,s.life))
            } else {
                s.vy-=1500*dt;s.x.x+=s.vx*dt;s.y.x+=s.vy*dt;s.angle+=s.spin*dt
                s.layer.transform=CATransform3DMakeRotation(s.angle,0,0,1)
            }
            s.layer.position=CGPoint(x:s.x.x,y:s.y.x)
            if s.life<=0 || s.y.x < -80 {s.layer.removeFromSuperlayer()}
        }
        stones.removeAll{$0.exit != 0 && ($0.life<=0 || $0.y.x < -80)}
        lineBox.isHidden = !arcade
        lineShow.target=live.isEmpty ? 0:1;lineShow.step(dt)
        if !live.isEmpty {lineLeft=left}
        let on=Float(clamp(lineShow.x))
        for l in [multi,pending,timer,timerBack] as [CALayer] {l.opacity=on}
        guard !live.isEmpty else {return}
        multiKick.target=1;multiKick.step(dt)
        multi.set("×\(f.chain)",.loud,64,align:.right);multi.position=CGPoint(x:left-18,y:y-3)
        multi.transform=CATransform3DMakeScale(multiKick.x,multiKick.x,1)
        pending.set(number(f.pending),.digits,46);pending.position=CGPoint(x:left+total+16,y:y+4)
        // The paint under the line is the time left. It holds while the board is in the air.
        timerBack.frame=CGRect(x:left-3.5,y:y-21,width:total+4,height:13)
        timer.frame=CGRect(x:left,y:y-17.5,width:max(0,(total-3)*f.comboLeft),height:6)
        timer.backgroundColor=f.comboHeld ? Ink.fade(Ink.chalk,0.5):f.comboLeft<0.3 ? Ink.orange:Ink.chalk
    }
    private func call(_ dt:Double){
        callAge+=dt;gradeAge+=dt
        let hold=f.phase == .air ? 9.0:style == .arcade ? 1.0:1.5
        if f.phase == .air && callAge>0.6 {callAge=0.6}
        let out=clamp((callAge-hold)*5)
        for i in letters.indices {
            letters[i].delay-=dt
            if letters[i].delay<=0 {letters[i].s.step(dt)}
            let k=letters[i].s.x
            letters[i].layer.opacity=letters[i].delay>0 ? 0:Float(1-out)
            letters[i].layer.position=CGPoint(x:letters[i].x,y:0)
            letters[i].layer.transform=CATransform3DMakeScale(k,k,1)
        }
        gradeKick.target=1;gradeKick.step(dt)
        grade.opacity=Float(1-clamp((gradeAge-1.25)*5))
        grade.position=CGPoint(x:0,y:style == .arcade ? -42:-32)
        grade.transform=CATransform3DMakeScale(gradeKick.x,gradeKick.x,1)
    }
    private func parabola(_ a:Double,_ b:Double,_ w:Double,_ h:Double)->CGPath {
        let p=CGMutablePath(),n=24
        for i in 0...n {
            let t=mix(a,b,Double(i)/Double(n)),q=CGPoint(x:t*w,y:4*h*t*(1-t))
            if i==0 {p.move(to:q)} else {p.addLine(to:q)}
        }
        return p
    }
    /// One instrument for a jump. Charging raises the arc; flying rides along it.
    private func flight(_ dt:Double){
        let air=f.phase == .air,charging=f.charge != nil && !air
        // Going for a rail, the bracket answers every question the arc would.
        let railing=f.rail?.airborne==true && f.rail!.close && f.catching == .none && Settings.on("fbRail")
        arcShow.target=railing || !Settings.on("fbArc") ? 0:air || charging ? (style == .minimal && f.catching == .none && !charging ? 0:1):0
        arcShow.step(dt)
        let on=clamp(arcShow.x);arcBox.opacity=Float(on);arcBox.isHidden=on<0.01
        guard on>=0.01 else {return}
        let w=238.0
        for l in [arcBack,arcFlick,arcCatch,marker] as [CALayer] {l.isHidden = !air}
        for l in [ghost,zone,zoneBack] {l.isHidden = !charging}
        caughtKick.target=1;caughtKick.step(dt)
        if charging,let c=f.charge {
            let tall=175.0,h=26+tall*c
            let all=CGMutablePath();all.addPath(parabola(0,1,w,h));ghost.path=all
            ghost.strokeColor=f.inZone ? Ink.yellow:Ink.chalk;ghost.lineWidth=f.inZone ? 6:4
            let z=CGMutablePath();z.move(to:.init(x:w/2,y:26+tall*f.sweet.lowerBound));z.addLine(to:.init(x:w/2,y:26+tall*f.sweet.upperBound))
            zone.path=z;zoneBack.path=z
            arcWord.colour=f.inZone ? Ink.yellow:Ink.chalk
            arcWord.set(f.inZone ? "POP NOW":c>f.sweet.upperBound ? "Overcharged":"Hold",f.inZone ? .wide:.text,20,align:.centre)
            arcWord.position=CGPoint(x:w/2,y:-30)
            for l in turns+turnsBack {l.path=nil}
            return
        }
        guard air else {return}
        arcHeight=mix(58,150,clamp((f.peak-0.4)/0.6))
        let turning=f.catching != .none
        arcBack.path=parabola(0,1,w,arcHeight)
        arcFlick.path=parabola(0,turning ? f.flickEnds:1,w,arcHeight)
        arcCatch.path=turning ? parabola(f.flickEnds,f.catchEnds,w,arcHeight):nil
        let t=clamp(f.air)
        marker.position=CGPoint(x:t*w,y:4*arcHeight*t*(1-t))
        var m=CATransform3DMakeScale(caughtKick.x,caughtKick.x,1)
        m=CATransform3DRotate(m,-f.bank*2*Double.pi,0,0,1)
        spinner.transform=CATransform3DScale(m,1,1,1)
        let word:String,c:CGColor
        switch f.catching {
        case .now:word="CATCH";c=Ink.yellow
        case .armed:word="Hold";c=Ink.yellow
        case .caught:word="CAUGHT";c=Ink.chalk
        case .wait:word=t<f.flickEnds ? "Flick":"Turning";c=Ink.chalk
        case .none:word=t<f.flickEnds ? "Flick":"Land";c=Ink.chalk
        }
        arcWord.colour=c;arcWord.set(word,f.catching == .now || f.catching == .caught ? .wide:.text,20,align:.centre)
        arcWord.position=CGPoint(x:w/2,y:-34)
        // One ring for each full turn required. Flips first, then spin.
        let need=min(4,f.bankGoal+Int(f.spinGoal.rounded(.up)))
        for i in 0..<4 {
            guard i<need else {turns[i].path=nil;turnsBack[i].path=nil;continue}
            let flip=i<f.bankGoal,k=flip ? f.bank-Double(i):(f.spin-Double(i-f.bankGoal))/min(1,f.spinGoal)
            let c=CGPoint(x:w/2+(Double(i)-Double(need-1)/2)*34,y:-62),base=CGMutablePath(),arc=CGMutablePath()
            base.addEllipse(in:.init(x:c.x-10,y:c.y-10,width:20,height:20))
            arc.addArc(center:c,radius:10,startAngle:.pi/2,endAngle:.pi/2-2*Double.pi*max(0.02,clamp(k)),clockwise:true)
            turnsBack[i].path=base;turns[i].path=arc
        }
    }
    private func meters(_ dt:Double,_ arcade:Bool,_ minimal:Bool){
        speed.isHidden=minimal || !showSpeed
        speed.set("\(Int(f.kmh.rounded())) km/h",.loud,arcade ? 46:36)
        // Flow is a wheel. It appears once there is something in it.
        let flow=f.flow ?? 0
        speed.opacity=Float(clamp(calm.x));flowBox.opacity=f.focusActive || f.focusReady ? 1:Float(clamp(calm.x));pushMark.root.opacity=Float(clamp(calm.x))
        flowBox.isHidden=minimal ? !f.focusActive:(f.flow==nil || (flow<0.01 && !f.focusActive))
        flowX.target=flow;flowX.step(dt);flowRing.strokeEnd=CGFloat(clamp(flowX.x))
        if f.focusReady && !wasReady {flowKick.v=8;haptic(.alignment)}
        wasReady=f.focusReady
        flowKick.target=1;flowKick.step(dt)
        flowBox.transform=CATransform3DMakeScale(flowKick.x,flowKick.x,1)
        flowKey.isHidden = !(f.focusReady || f.focusActive)
        flowKey.set("E",.wide,20,align:.centre);flowKey.position=CGPoint(x:0,y:-7)
        flowTag.set(f.focusActive ? String(format:"FOCUS %.2f×",f.timeScale):f.focusReady ? "Focus ready":"Flow",f.focusActive ? .wide:.text,18)
        flowTag.colour=f.focusActive ? Ink.pink:Ink.chalk;flowTag.position=CGPoint(x:44,y:-6)
        focus.target=f.focusActive && focusBars ? 1:0;focus.step(dt)
        let bar=max(0,focus.x)*38
        barTop.position=CGPoint(x:0,y:H-bar);barBottom.position=CGPoint(x:0,y:-60+bar)
        // Balance only exists while balancing.
        let balancing=f.balance != nil
        beamShow.target=balancing ? 1:0;beamShow.step(dt)
        let k=clamp(beamShow.x);beam.isHidden=k<0.01;beam.opacity=Float(k)
        beam.transform=CATransform3DMakeScale(0.8+0.2*beamShow.x,0.8+0.2*beamShow.x,1)
        if let b=f.balance {
            let a=b*0.5
            rider.transform=CATransform3DRotate(CATransform3DMakeTranslation(sin(a)*334,cos(a)*334-330,0),-a,0,0,1)
            rider.pose(tilt:-b*0.42,roll:0)
            let hot=abs(b)>0.7
            beamLeft.lineWidth=hot && b<0 ? 12:7;beamRight.lineWidth=hot && b>0 ? 12:7
            beamWord.set(hot ? (b<0 ? "LEAN RIGHT":"LEAN LEFT"):String(format:"%.1f m",f.balanceMetres),hot ? .wide:.loud,hot ? 19:30,align:.centre)
            beamWord.colour=hot ? Ink.yellow:Ink.chalk;beamWord.position=CGPoint(x:0,y:-52)
        }
        // The rail running out, and when to leave it.
        let left=f.railLeft
        for l in [railBack,railBar,popHint] as [CALayer] {l.isHidden=left==nil}
        if let r=left {
            let w=200.0,q=clamp(r/max(0.1,f.railLength)),end=r<3 && f.balanceMetres>=1
            railBack.frame=CGRect(x:-w/2-3.5,y:-79,width:w+7,height:14)
            railBar.frame=CGRect(x:-w/2+w*(1-q),y:-75.5,width:w*q,height:7);railBar.backgroundColor=end ? Ink.yellow:Ink.chalk
            popHint.colour=end ? Ink.yellow:Ink.chalk
            popHint.set(f.balanceMetres<1 ? "Hold for 1 m":end ? "POP OUT":String(format:"%.0f m of rail left",r),end ? .wide:.text,end ? 20:16,align:.centre);popHint.position=CGPoint(x:0,y:-105)
        }
        // Level appears after points are banked, then leaves.
        levelHold-=dt
        level.isHidden=f.level==nil || !arcade
        levelShow.target=levelHold>0 && f.level != nil ? 1:0;levelShow.step(dt)
        level.opacity=Float(clamp(levelShow.x))
        if let l=f.level {
            let w=210.0;level.position=CGPoint(x:44,y:H-126-inset-10*(1-levelShow.x))
            levelX.target=l.progress;levelX.step(dt)
            levelTag.set("Level \(l.number)",.text,17);levelTag.position=CGPoint(x:0,y:-22)
            levelBase.frame=CGRect(x:-3,y:-3,width:w+6,height:14);levelBar.frame=CGRect(x:0,y:0,width:w*clamp(levelX.x),height:8)
        }
        if let c=f.challenge,f.lesson==nil {
            info.isHidden=false;info.position=CGPoint(x:44,y:(arcade ? H-164:H-44)-inset)
            infoSmall.set("Challenge",.text,17);infoTip.isHidden=true
            infoBig.set(c.title,.text,21,maxWidth:W*0.3);infoBig.position=CGPoint(x:0,y:-28)
            infoCue.set("\(c.done) of \(c.total)",.loud,34);infoCue.position=CGPoint(x:0,y:-64)
        } else {info.position=CGPoint(x:44,y:H-44-inset)}
    }
    /// Below the map when there is one.
    private var slapY:Double {map.root.isHidden ? H-104:H-40-inset*0.6-map.size-74}
    private func stickers(_ dt:Double){
        if !Settings.on("fbStickers") {queue=[]}
        if slaps.isEmpty,let n=queue.first {queue.removeFirst();if style != .minimal || n.2==Ink.pink {slap(n.0,n.1,n.2)}}
        for i in slaps.indices {
            slaps[i].age+=dt;slaps[i].kick.step(dt)
            let k=slaps[i].kick.x
            if slaps[i].age>2.7 {slaps[i].fall+=dt}
            // The top corner lets go first, then the whole sticker drops.
            let q=slaps[i].fall,turn = -0.07+min(1.0,q*q*9),drop=q>0.22 ? (q-0.22)*(q-0.22)*2600:0
            slaps[i].layer.position=CGPoint(x:W-46,y:slapY-drop)
            slaps[i].layer.transform=CATransform3DRotate(CATransform3DMakeScale(k,k,1),turn,0,0,1)
            if q>0.95 {slaps[i].layer.removeFromSuperlayer()}
        }
        slaps.removeAll{$0.fall>0.95}
    }
}
