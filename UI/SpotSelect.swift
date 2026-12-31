import Cocoa
import QuartzCore

/// A course drawn to scale from the same numbers the physics uses.
final class CoursePlan:CALayer {
    let slab=block(nil,Surface.asphalt),art=CALayer(),dot=SideBoard()
    private(set) var span=72.0
    override init(){super.init();addSublayer(slab);addSublayer(art);addSublayer(dot);masksToBounds=false}
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    private var w=0.0,h=0.0
    func draw(trial:Bool,_ w:Double,_ h:Double){
        self.w=w;self.h=h;slab.frame=CGRect(x:0,y:0,width:w,height:h);Surface.window(slab,w,h,9)
        art.sublayers=nil;span=200
        func x(_ z:Double)->Double {z/span*w}
        func y(_ v:Double)->Double {h/2-v/4.7*(h/2-12)}          // rider's left is up
        let edge=CGMutablePath();for v in [-4.4,4.4] {edge.move(to:.init(x:0,y:y(v)));edge.addLine(to:.init(x:w,y:y(v)))}
        art.addSublayer(shape(edge,stroke:Ink.fade(Ink.chalk,0.5),2))
        let yard=CGMutablePath(),step=20.0
        for i in 1..<Int(span/step) {let q=x(Double(i)*step);yard.move(to:.init(x:q,y:4));yard.addLine(to:.init(x:q,y:10))}
        art.addSublayer(shape(yard,stroke:Ink.fade(Ink.chalk,0.6),2))
        for (i,v) in Ride.lines.enumerated() {
            let z=15+Double(i)*20,half=trial ? 1.55:1.32,q=CGMutablePath()
            if trial {for s in [-half,half] {q.addEllipse(in:.init(x:x(z)-4,y:y(v+s)-4,width:8,height:8))};art.addSublayer(shape(q,fill:Ink.yellow))}
            else {q.move(to:.init(x:x(z),y:y(v-half)));q.addLine(to:.init(x:x(z),y:y(v+half)));art.addSublayer(shape(q,stroke:Ink.orange,6))}
        }
        if trial {
            let line=CGMutablePath();line.move(to:.init(x:0,y:y(0)))
            for (i,v) in Ride.lines.enumerated() {line.addLine(to:.init(x:x(15+Double(i)*20),y:y(v)))}
            let l=shape(line,stroke:Ink.fade(Ink.chalk,0.7),2);l.lineDashPattern=[4,7];art.insertSublayer(l,at:0)
        }
    }
    /// The small board tours the course at true relative speed.
    func ride(_ t:Double){
        let q=(t*0.055).truncatingRemainder(dividingBy:1)
        dot.position=CGPoint(x:q*w,y:h-2);dot.transform=CATransform3DMakeScale(0.62,0.62,1);dot.pose(tilt:0,roll:0)
    }
}

/// Choose where, then how. Up changes the place, left and right the mode.
/// Behind it the board rides a real line through the chosen park.
final class SpotSelect:Screen {
    let root=CALayer()
    var onClose:()->Void={},onBegin:(RunKind,Int?)->Void={_,_ in},onScene:(String)->Void={_ in},onTap:()->Void={}
    /// Which modes the game can start in which park.
    var offers:(RunKind,Int)->Bool={_,_ in true}
    private let roam:KerbMenu,closed:KerbMenu,street:KerbMenu
    private let name=Loud(),line=Loud(),arrow=Loud(),plan=ArenaPlan(),course=CoursePlan(),card=ParkCard(),row=CALayer(),legend=Loud()
    private var tabs=[(CGRect,Int)](),spot=0,W=1440.0,H=880.0,show=Spring(0,hz:2.2,damp:0.82),swap=Spring(1,hz:3.4,damp:0.7),time=0.0
    private static let light=["Golden hour","Last light","Night"],count=5
    var lastPark:Int {min(3,max(0,Int(Settings.value("lastpark"))))}
    init(){
        let light=KerbItem(id:"light",title:"Light: Golden hour",line:"Change the time of day",detail:"Night is the hardest to read"),back=KerbItem(id:"back",title:"Back",line:"Return to the main menu")
        let free=KerbItem(id:"park",title:"FREE ROAM",line:"Ride anywhere, no clock"),hint="← → mode    ↑ next park    ↓ light    Return ride"
        roam=KerbMenu([free,KerbItem(id:"attack",title:"SCORE ATTACK",line:"One minute. Bank as much as you can.")],gutter:[light,back],hint:hint)
        closed=KerbMenu([free,KerbItem(id:"attack",title:"SCORE ATTACK",line:"Not open at this park yet. Try the other three.",wet:true)],gutter:[light,back],hint:hint)
        street=KerbMenu([KerbItem(id:"trial",title:"TIME TRIAL",line:"Ten gates. A miss adds 3 seconds."),
                         KerbItem(id:"school",title:"SKATE SCHOOL",line:"Clear ground for learning tricks")],
                        gutter:[light,KerbItem(id:"map",title:"Street",line:"Change the street",detail:"The course stays the same"),back],hint:hint)
        for l in [plan.root,course,name,line,arrow,card.root,row,legend] as [CALayer] {root.addSublayer(l)}
        for m in [roam,closed,street] {
            root.addSublayer(m.root)
            m.onMove={[unowned self] id in self.moved(id)}
            m.onLand={[unowned self] in self.onTap()}
            m.onUp={[unowned self] in self.go(self.spot+1)}
            m.onChoose={[unowned self] id in
                switch id {
                case "light":Settings.set("mood",Double((Int(Settings.value("mood"))+1)%3));self.relight();self.onTap()
                case "map":Settings.set("streetMap",Settings.value("streetMap")>0.5 ? 0:1);self.draw();self.onTap()
                case "back":self.onClose()
                default:
                    guard let k=RunKind(rawValue:id) else {return}
                    if self.spot<4 {Settings.set("lastpark",Double(self.spot))}
                    self.onBegin(k,self.spot<4 ? self.spot:nil)
                }
            }
        }
        root.isHidden=true
    }
    private var menu:KerbMenu {spot==4 ? street:offers(.attack,spot) ? roam:closed}
    private func relight(){
        let s="Light: "+SpotSelect.light[min(2,Int(Settings.value("mood")))]
        for m in [roam,closed,street] {m.retitle("light",s)}
    }
    private func present(){for m in [roam,closed,street] {m.enter(show.target>0 && m===menu)}}
    func enter(_ on:Bool){
        if on && show.target==0 {spot=lastPark}
        show.target=on ? 1:0
        if on {
            root.isHidden=false;relight()
            let l=Logbook.shared,r=l.records
            street.detail("trial",r.trial>0 ? String(format:"Your best is %.2f s",r.trial):"No record yet")
            street.detail("school","\(Lesson.list.filter{l.trick($0.title).landed>0}.count) of 18 tricks landed")
        }
        present();if on {draw();scene()}
    }
    private func scene(){onScene(spot<4 ? "arena\(spot)":menu.current.id=="school" ? "school":"trial")}
    private func moved(_ id:String){if spot==4,RunKind(rawValue:id) != nil {scene();course.draw(trial:id=="trial",W-120,132)}}
    /// Step or jump to a place.
    func go(_ n:Int){
        let n=(n+SpotSelect.count)%SpotSelect.count
        guard n != spot else {return}
        spot=n;present();swap.snap(0);swap.target=1;draw();scene();onTap()
    }
    private func draw(){
        let l=Logbook.shared
        row.sublayers=nil;tabs=[]
        // Every place by name, so nothing is hidden behind the arrow key.
        var x=W-56.0
        for i in (0..<SpotSelect.count).reversed() {
            let t=TextInk(i==4 ? "The Street":Parks.names[i],.loud,25,i==spot ? Ink.tar:Ink.chalk),w=t.width+30;x-=w
            let r=CGRect(x:x,y:H-58,width:w-5,height:35),p=CGPath(rect:r,transform:nil)
            row.addSublayer(shape(p,fill:Ink.fade(Ink.tar,i==spot ? 1:0.72),stroke:Ink.tar,6))
            if i==spot {let b=block(nil,Surface.paint);b.frame=r;b.contentsRect=CGRect(x:0.1,y:0.3,width:w/1024,height:0.14);row.addSublayer(b)}
            t.position=CGPoint(x:x+12.5,y:H-49);row.addSublayer(t);tabs.append((r.insetBy(dx:-2,dy:-8),i))
        }
        arrow.set("↑ Next park",.text,17,align:.right);arrow.position=CGPoint(x:x-16,y:H-47)
        let R=min(188,H*0.215),roaming=spot<4
        plan.root.isHidden = !roaming;card.root.isHidden = !roaming;course.isHidden=roaming;legend.isHidden = !roaming
        if roaming {
            let p=l.park(spot),t=Parks.tally(spot)
            name.set(Parks.names[spot].uppercased(),.loud,96,maxWidth:W-2*R-170);line.set(Parks.lines[spot],.text,20)
            plan.draw(Parks.all[spot],scale:R/Arena.radius,ridden:p.hits,wheels:Parks.wheels(spot))
            let me=deckMark(0.85);me.position=plan.rider(0,-22);plan.root.addSublayer(me)
            plan.root.position=CGPoint(x:W-60-R,y:H-86-R)
            legend.set(t.ridden>0 ? "Painted: ridden. The deck marks where you start.":"The deck marks where you start.",.text,15,align:.right);legend.position=CGPoint(x:W-60,y:H-86-2*R-26)
            card.draw(spot,width:W-2*R-190)
            roam.detail("park",t.wheels<3 ? "\(3-t.wheels) hidden \(3-t.wheels==1 ? "wheel":"wheels") left to find":"All three wheels found")
            closed.detail("park",t.wheels<3 ? "\(3-t.wheels) hidden \(3-t.wheels==1 ? "wheel":"wheels") left to find":"All three wheels found")
            roam.detail("attack",p.attack>0 ? "Your best here is \(grouped(p.attack))":"No record here yet")
        } else {
            name.set("THE STREET",.loud,96);line.set("A straight 200 metre loop. Time Trial and Skate School run here.",.text,20)
            street.retitle("map","Street: "+["Tideworks Quay","Ninth & Canal"][Settings.value("streetMap")>0.5 ? 1:0])
            course.draw(trial:menu.current.id=="trial",W-120,132)
        }
    }
    func layout(_ s:CGSize){W=s.width;H=s.height;root.frame=CGRect(origin:.zero,size:s);for m in [roam,closed,street] {m.layout(s)};if show.target>0 {draw()}}
    func key(_ k:MenuKey){if case .back=k {onClose()} else {menu.key(k)}}
    func hover(_ p:CGPoint){menu.hover(p)}
    func press(_ p:CGPoint){if let t=tabs.first(where:{$0.0.contains(p)}) {go(t.1)} else {menu.press(p)}}
    func tick(_ dt:Double){
        time+=dt;show.step(dt);swap.step(dt);for m in [roam,closed,street] {m.tick(dt)}
        if show.target==0 && show.x<0.004 {root.isHidden=true;return}
        let k=clamp(show.x),o=Float(k),d=40*(1-show.x)-50*(1-swap.x)
        for l in [name,line,arrow,plan.root,course,card.root,row,legend] as [CALayer] {l.opacity=o}
        name.position=CGPoint(x:60+d,y:H-156);line.position=CGPoint(x:62+d,y:H-190);card.root.position=CGPoint(x:62+d*1.4,y:H-208)
        plan.root.transform=CATransform3DMakeScale(0.94+0.06*swap.x,0.94+0.06*swap.x,1)
        course.position=CGPoint(x:60,y:H-352+30*(1-show.x));course.ride(time)
    }
}

/// Score Attack and Time Trial results: the number, the record, and the run laid out along its own clock.
final class RunReport:Screen {
    let root=CALayer(),menu:KerbMenu
    var onChoose:(String)->Void={_ in},onLand:()->Void={}
    private let big=Loud(),line=Loud(),stamp=CALayer(),stampText=TextInk(),tape=CALayer(),slab=block(nil,Surface.asphalt),advice=Loud(),fix=Loud(),stats=CALayer()
    private var W=1440.0,H=880.0,show=Spring(0,hz:2.2,damp:0.82),hit=Spring(1.8,hz:4.4,damp:0.45),time=0.0,score=0,shown = -1,record=false,isScore=true,text=""
    private var marks=[(CALayer,Double)](),length=60.0
    init(){
        menu=KerbMenu([KerbItem(id:"restart",title:"RUN IT BACK",line:"Same place, one more try"),
                       KerbItem(id:"spots",title:"CHANGE MODE",line:"Pick another park or mode"),
                       KerbItem(id:"menu",title:"MAIN MENU",line:"Finish for now")],hint:"← → choose    Return select")
        for l in [slab,tape,stats,big,line,stamp,advice,fix] as [CALayer] {root.addSublayer(l)}
        root.addSublayer(menu.root);root.isHidden=true
        menu.onChoose={[unowned self] id in self.onChoose(id)}
    }
    func enter(_ on:Bool){show.target=on ? 1:0;if on {root.isHidden=false;time=0;hit.snap(1.8);hit.target=1};menu.enter(on)}
    func layout(_ s:CGSize){W=s.width;H=s.height;root.frame=CGRect(origin:.zero,size:s);menu.layout(s);if show.target>0 {draw()}}
    func score(_ n:Int,old:Int,record r:Bool,place:String?=nil,overall:Bool=false){
        isScore=true;score=n;shown = -1;record=r;length=60
        text=r ? (old>0 ? "Up \(grouped(n-old)) on your best":"Your first score on the board"):old==0 ? "Bank a line before time runs out":n==old ? "Level with your best":"\(grouped(old-n)) short of your best, \(grouped(old))"
        if let p=place {text=p+". "+text+(overall && old>0 ? ". Your highest anywhere":"")}
        draw()
    }
    func trial(_ t:Double,gates:Int,penalty:Double,old:Double,record r:Bool){
        isScore=false;record=r;length=max(5,Logbook.shared.run.seen)
        big.set(String(format:"%.2f s",t),.loud,150)
        text="\(gates) of 10 gates"+(penalty>0 ? ", \(Int(penalty)) seconds added":"")+(old>0 ? (r ? String(format:". %.2f s faster than before",old-t):String(format:". Your best is %.2f s",old)):"")
        draw()
    }
    private func draw(){
        let run=Logbook.shared.run,t=run.totals,w=W-120
        line.set(text,.text,22,maxWidth:w)
        // The run's timeline.
        tape.sublayers=nil;marks=[]
        slab.frame=CGRect(x:60,y:H-392,width:w,height:104);Surface.window(slab,w,104,4)
        for i in 0...6 {
            let x=60+w*Double(i)/6,k=shape(stroke:Ink.fade(Ink.chalk,0.5),2),p=CGMutablePath();p.move(to:.init(x:x,y:H-392));p.addLine(to:.init(x:x,y:H-384));k.path=p;tape.addSublayer(k)
            let l=TextInk("\(Int((length*Double(i)/6).rounded())) s",.text,13,Ink.chalk,align:i==0 ? .left:i==6 ? .right:.centre);l.position=CGPoint(x:x+(i==0 ? 6:i==6 ? -6:0),y:H-381);tape.addSublayer(l)
        }
        let top=Double(max(1,run.marks.map{$0.points}.max() ?? 1))
        var lastLabel = -100.0
        for m in run.marks {
            let x=64+(w-14)*clamp(m.time/length),q=CALayer()
            q.position=CGPoint(x:x,y:H-364)
            if m.landed {
                let h=8+58*Double(m.points)/top,b=block(m.cause == .none ? Ink.chalk:Ink.fade(Ink.chalk,0.6));b.frame=CGRect(x:0,y:0,width:8,height:h);q.addSublayer(b)
                let crowded=run.marks.contains{let n=64+(w-14)*clamp($0.time/length);return n>x+1 && n<x+96}
                if Double(m.points)>top*0.55 && !crowded && x-lastLabel>110 && x<W-150 {let l=TextInk(m.name,.loud,17,Ink.chalk);l.position=CGPoint(x:13,y:h-14);q.addSublayer(l);lastLabel=x}
            } else {
                let p=CGMutablePath();p.move(to:.init(x:-4,y:2));p.addLine(to:.init(x:10,y:18));p.move(to:.init(x:10,y:2));p.addLine(to:.init(x:-4,y:18));q.addSublayer(shape(p,stroke:Ink.orange,5))
            }
            q.opacity=0;tape.addSublayer(q);marks.append((q,0.5+1.1*clamp(m.time/length)))
        }
        if run.marks.isEmpty {let l=TextInk("No tricks this run",.text,18,Ink.chalk,align:.centre);l.position=CGPoint(x:W/2,y:H-346);tape.addSublayer(l)}
        // Three facts, then one thing to work on.
        stats.sublayers=nil
        let facts=[("\(t.landed)/\(t.tries)","landed"),("×\(t.longestLine)","longest line"),(t.lost>0 ? grouped(t.lost):"0","points lost to bails"),("\(t.unread)","flicks not read")]
        for (i,f) in facts.enumerated() {
            let x=W-60-Double(facts.count-1-i)*148,a=Loud(.loud,46,Ink.chalk,f.0,align:.right),b=Loud(.text,15,Ink.chalk,f.1,align:.right)
            a.position=CGPoint(x:x,y:H-106);b.position=CGPoint(x:x,y:H-132);stats.addSublayer(a);stats.addSublayer(b)
        }
        if let c=t.topCause {
            advice.set("Next run: \(c.0.title.lowercased()), \(c.1) \(c.1==1 ? "time":"times")",.loud,32);fix.set(c.0.fix,.text,20)
        } else {advice.set(t.landed>0 ? "Nothing wasted. Link more tricks in one line.":"Pop, then flick sideways to score",.loud,32);fix.set("Each trick in a line raises the multiplier.",.text,20)}
        stamp.sublayers=nil;stamp.isHidden = !record
        if record {
            stampText.set("NEW RECORD",.loud,46);stampText.fillColor=Ink.tar;let sw=stampText.width+40
            stamp.addSublayer(shape(CGPath(roundedRect:.init(x:0,y:-14,width:sw,height:66),cornerWidth:6,cornerHeight:6,transform:nil),fill:Ink.yellow,stroke:Ink.tar,4))
            stampText.position=CGPoint(x:20,y:3);stamp.addSublayer(stampText)
        }
    }
    func key(_ k:MenuKey){if case .back=k {return};menu.key(k)}
    func hover(_ p:CGPoint){menu.hover(p)}
    func press(_ p:CGPoint){menu.press(p)}
    func tick(_ dt:Double){
        show.step(dt);menu.tick(dt)
        if show.target==0 && show.x<0.004 {root.isHidden=true;return}
        time+=dt
        let k=clamp(show.x),d=60*(1-show.x)
        for l in [slab,tape,stats,big,line,advice,fix] as [CALayer] {l.opacity=Float(k)}
        if isScore {
            let q=time<0.25 ? 0:min(1,(time-0.25)/1.0),n=Int(Double(score)*(1-pow(1-q,3)))
            if n != shown {shown=n;big.set(grouped(n),.digits,150)}
        }
        for m in marks {m.0.opacity=Float(clamp((time-m.1)*8))}
        big.position=CGPoint(x:56-d,y:H-178);line.position=CGPoint(x:62-d,y:H-220);tape.position=CGPoint(x:0,y:0)
        advice.position=CGPoint(x:62-d,y:H-444);fix.position=CGPoint(x:62-d,y:H-474)
        if record && time>1.3 {
            if hit.x>1.79 {onLand()}
            hit.step(dt);stamp.opacity=Float(k)
            stamp.position=CGPoint(x:56+big.width+44,y:H-150);stamp.transform=CATransform3DRotate(CATransform3DMakeScale(hit.x,hit.x,1),-0.06,0,0,1)
        } else {stamp.opacity=0}
    }
}

/// 3, 2, 1. The run's own clock only starts when GO appears, because touches are held back until then.
final class Countdown {
    let root=CALayer()
    private let digit=Loud(),note=Loud()
    private(set) var left = -1.0
    private var pop=Spring(1,hz:4.5,damp:0.45),last = -1,go=0.0,armed=false
    var onTick:()->Void={},onGo:()->Void={}
    var active:Bool {armed}
    init(){root.addSublayer(digit);root.addSublayer(note)}
    func arm(){armed=true;left = -1;last = -1;go=0}
    func cancel(){armed=false;left = -1;go=0}
    func tick(_ dt:Double,ready:Bool,_ W:Double,_ H:Double){
        pop.target=1;pop.step(dt);go=max(0,go-dt)
        digit.position=CGPoint(x:W/2,y:H*0.52);note.position=CGPoint(x:W/2,y:H*0.52-52)
        digit.transform=CATransform3DMakeScale(pop.x,pop.x,1)
        if armed {
            if !ready {left = -1;last = -1}
            else if left<0 {left=2.1}
            else {left-=dt}
            if ready && left<=0 {armed=false;go=0.7;digit.colour=Ink.orange;digit.set("GO",.loud,230,align:.centre);pop.snap(1.5);onGo()}
            else {
                let n=Int((left/0.7).rounded(.up))
                if ready && n != last {last=n;digit.colour=Ink.chalk;digit.set("\(n)",.loud,230,align:.centre);pop.snap(1.5);onTick()}
                note.set(ready ? "Keep both fingers down":"Rest two fingers to start the countdown",.loud,ready ? 30:46,align:.centre)
            }
        }
        digit.isHidden = !(armed && left>0) && go<=0;digit.opacity=Float(armed ? 1:clamp(go*3))
        note.isHidden = !armed
    }
}
