import Cocoa
import QuartzCore

/// How a lesson is taught: its group, difficulty and steps, all derived from the game's own lesson list.
struct Teaching {
    let index:Int,lesson:Lesson
    /// The 18 School lessons, then the rail lessons this interface runs itself.
    static let all=(Lesson.list+[Lesson("50-50",""),Lesson("BOARDSLIDE",""),Lesson("POP OUT","")]).enumerated().map{Teaching(index:$0.offset,lesson:$0.element)}
    var rail:Int? {index>=Lesson.list.count ? index-Lesson.list.count:nil}
    var group:String {
        if rail != nil {return "Rails"}
        let l=lesson
        if l.flip==0 && l.scoop==0 {return "Pops"}
        if abs(l.flip)==2 || abs(l.scoop)==2 {return "Big spins"}
        return l.scoop==0 ? "Flips":l.flip==0 ? "Shove-its":"Combos"
    }
    static let groups=["Pops","Flips","Shove-its","Combos","Big spins","Rails"]
    /// 1 to 5. A pop is 1. Each flick, a second finger and a wide sweep add to it.
    var difficulty:Int {
        if let r=rail {return [2,4,3][r]}
        let l=lesson
        return 1+(l.flip != 0 ? 1:0)+(l.scoop != 0 ? 1:0)+(abs(l.flip)==2 || abs(l.scoop)==2 ? 1:0)+(l.flip*l.scoop<0 ? 1:0)
    }
    struct Step {let title:String,line:String}
    var steps:[Step] {
        switch rail {
        case 0?:return [Step(title:"Line up",line:"Steer until the deck sits inside the bracket."),
            Step(title:"Pop",line:"Pop when the bracket turns yellow. No sideways flick."),
            Step(title:"Lock on",line:"Keep both fingers down. The board drops onto the rail."),
            Step(title:"Hold 3 m",line:"Shift both fingers against the lean, in small moves.")]
        case 1?:return [Step(title:"Line up",line:"Steer until the deck sits inside the bracket."),
            Step(title:"Pop",line:"Pop when the bracket turns yellow. No sideways flick."),
            Step(title:"Turn",line:"At the top of the jump, turn both fingers about 45°."),
            Step(title:"Hold 3 m",line:"Shift both fingers against the lean, in small moves.")]
        case 2?:return [Step(title:"Lock on",line:"Get onto the rail the way you learned."),
            Step(title:"Wait",line:"Ride until the bar turns yellow, near the end of the rail."),
            Step(title:"Pop",line:"Flick the rear finger out, just like on the ground."),
            Step(title:"Land",line:"Keep both fingers down as the wheels touch.")]
        default:break
        }
        let l=lesson,mover=l.nose ? "front":"rear",end=l.nose ? "nose":"tail"
        var s=[Step(title:"Rest",line:"Two fingers down, the way you'd stand on a board."),
               Step(title:"Pop",line:"Flick the \(mover) finger out past the \(end). Hold the other still.")]
        func way(_ v:Int)->String {(abs(v)==2 ? "wide ":"")+(v>0 ? "right":"left")}
        if l.flip != 0 && l.scoop != 0 {
            s.append(Step(title:"Flick",line:"At once, sweep the rear finger \(way(l.scoop)) and the front finger \(way(l.flip))."))
        } else if l.flip != 0 {s.append(Step(title:"Flick",line:"At once, flick the front finger \(way(l.flip)) across the board."))}
        else if l.scoop != 0 {s.append(Step(title:"Flick",line:"At once, sweep the rear finger \(way(l.scoop)) across the board."))}
        s.append(Step(title:"Land",line:l.flip==0 && l.scoop==0 ? "Keep both fingers down as the wheels touch.":"Both fingers back on the pad before the wheels touch."))
        return s
    }
}

final class TrickBook:Sheet {
    var onPractice:(Int)->Void={_ in}
    private var pick=1,cells=[(Int,CGRect)](),button=CGRect.zero
    let pad=PadLayer()
    private var order=[[Int]]()
    init(){
        super.init("TRICKS","↑↓←→ choose    Return practise    Esc back")
        pad.plate.fillColor=Ink.fade(Ink.tar,0.92);pad.showLabels=false
        root.addSublayer(pad.root)
        // Two columns of nine, read down in group order.
        let list=Teaching.groups.flatMap{g in Teaching.all.filter{$0.group==g}.map{$0.index}}
        order=[Array(list.prefix(11)),Array(list.dropFirst(11))]
    }
    func focus(_ i:Int){pick=i;if open {flip()}}
    override func layout(_ s:CGSize){super.layout(s);pad.size(min(430,(W-slabW)*0.78))}
    override func rebuild(){
        super.rebuild();cells=[]
        let log=Logbook.shared,done=Teaching.all.filter{log.trick($0.lesson.title).landed>0}.count
        text("\(done) of \(Teaching.all.count) landed",330,H-118,.text,20,alpha:0.85)
        for (c,col) in order.enumerated() {
            var y=H-184.0,last=""
            let x=58.0+Double(c)*232
            for i in col {
                let t=Teaching.all[i]
                if t.group != last {y-=last.isEmpty ? 0:8;text(t.group,x,y,.text,15,alpha:0.72);y-=33;last=t.group}
                let r=CGRect(x:x-14,y:y-9,width:222,height:38)
                if i==pick {paint(CGRect(x:x-14,y:y-9,width:224,height:38))}
                text(t.lesson.title,x,y,.loud,27,alpha:1,maxWidth:158)
                marks(log.trick(t.lesson.title).mastery,x+166,y+3)
                cells.append((i,r));y-=38.5
            }
        }
        // Detail
        let t=Teaching.all[pick],q=log.trick(t.lesson.title),x=548.0,w=slabW-x-36
        var y=H-206.0
        text(t.lesson.title,x,y,.loud,58,maxWidth:w);y-=36
        text("Difficulty",x,y,.text,16,alpha:0.82)
        for k in 0..<5 {
            let c=CGRect(x:x+92+Double(k)*24,y:y-3,width:18,height:18)
            page.addSublayer(shape(CGPath(ellipseIn:c,transform:nil),fill:k<t.difficulty ? Ink.tar:nil,stroke:Ink.tar,2.5))
            if k<t.difficulty {page.addSublayer(shape(CGPath(ellipseIn:c.insetBy(dx:6.5,dy:6.5),transform:nil),fill:Ink.concrete))}
        }
        y-=46
        for (k,s) in t.steps.enumerated() {
            text("\(k+1)",x,y-1,.loud,30);text(s.title,x+26,y,.loud,26)
            y=para(s.line,x+26,y-23,w-26,16)-9
        }
        rule(x,y+14,w);y-=32
        if q.tries==0 {y=para("You haven't tried this one yet.",x,y+6,w,18)}
        else {
            number("\(q.landed)/\(q.tries)","landed",x,y,42);number("\(q.best)","best streak",x+w*0.40,y,42);number("\(q.clean)","clean",x+w*0.74,y,42)
            y-=50
        }
        let next=[("Land it once",Double(min(1,q.landed)),1.0),("Land three in a row",Double(min(3,q.best)),3),("Land ten clean",Double(min(10,q.clean)),10)]
        for n in next {
            text(n.0,x,y,.text,16);text("\(Int(n.1))/\(Int(n.2))",x+w,y,.text,16,align:.right);bar(x,y-12,w,n.1/n.2,6);y-=34
        }
        button=CGRect(x:x-14,y:54,width:w+14,height:54)
        paint(button);text("PRACTISE THIS",x+8,67,.loud,38)
        pad.demo=HUDFrame.Lesson(index:pick,title:t.lesson.title,cue:"",tip:"",flip:t.lesson.flip,scoop:t.lesson.scoop,nose:t.lesson.nose,twist:t.rail==1)
    }
    private func marks(_ n:Int,_ x:Double,_ y:Double){
        for k in 0..<3 {
            let r=CGRect(x:x+Double(k)*14,y:y,width:9,height:14)
            page.addSublayer(shape(CGPath(rect:r,transform:nil),fill:k<n ? Ink.tar:nil,stroke:Ink.tar,2))
        }
    }
    override func key(_ k:MenuKey){
        let c=order[0].contains(pick) ? 0:1,r=order[c].firstIndex(of:pick) ?? 0
        switch k {
        case .up:if r>0 {focus(order[c][r-1])} else if c==1 {focus(order[0].last!)}
        case .down:if r+1<order[c].count {focus(order[c][r+1])} else if c==0 {focus(order[1][0])}
        case .left:if c==1 {focus(order[0][min(r,order[0].count-1)])}
        case .right:if c==0 {focus(order[1][min(r,order[1].count-1)])}
        case .next:focus(order.flatMap{$0}[(c*11+r+1)%21])
        case .previous:focus(order.flatMap{$0}[(c*11+r+20)%21])
        case .enter:onPractice(pick)
        case .back:onClose()
        default:break
        }
    }
    override func press(_ p:CGPoint){
        if button.contains(p) {onPractice(pick);return}
        if let c=cells.first(where:{$0.1.contains(p)}),c.0 != pick {focus(c.0)}
    }
    override func tick(_ dt:Double){
        super.tick(dt)
        guard !root.isHidden else {return}
        let on=clamp(show.x)
        pad.root.opacity=Float(on);pad.root.position=CGPoint(x:slabW+(W-slabW-pad.w)/2+60*(1-on),y:H*0.42)
        pad.update(PadFrame(),dt)
    }
}

/// Session, career, records and goals.
final class ProgressScreen:Sheet {
    private let tabs=["Session","Career","Parks","Records","Goals"]
    private var tab=0,tabAt=[CGRect]()
    private let level=Loud(),levelLine=Loud(),levelBack=block(Ink.tar),levelBar=block(Ink.orange),nextUp=Loud()
    private var fill=Spring(0,hz:1.6,damp:0.9)
    init(){
        super.init("PROGRESS","↑↓ page    Esc back")
        for l in [level,levelBack,levelBar,levelLine,nextUp] as [CALayer] {root.addSublayer(l)}
    }
    func go(_ i:Int){let n=(i+tabs.count)%tabs.count;if n != tab {tab=n;flip()}}
    override func enter(_ on:Bool){if on {fill.snap(0)};super.enter(on)}
    override func rebuild(){
        super.rebuild();tabAt=[]
        for (i,t) in tabs.enumerated() {
            let y=H-222-Double(i)*58
            if i==tab {paint(CGRect(x:-10,y:y-13,width:252,height:52))}
            text(t,58,y,.loud,42);tabAt.append(CGRect(x:0,y:y-15,width:250,height:56))
        }
        let l=Logbook.shared
        switch tab {
        case 0:totals(l.session,true)
        case 1:totals(l.life,false)
        case 2:parks(l)
        case 3:records(l)
        default:goals(l)
        }
        let v=l.level;fill.target=v.progress
        level.set("LEVEL \(v.number)",.loud,92,maxWidth:(W-slabW)*0.8)
        levelLine.set("\(grouped(max(0,v.gained))) points to level \(v.number+1)",.text,18)
        let n=Workshop.locked.min{$0.left<$1.left}
        nextUp.set(n.map{"Next board part: \($0.name) \($0.slot). \($0.rule)."} ?? "Every board part is unlocked.",.text,16,maxWidth:(W-slabW)*0.84)
    }
    private var x:Double {292}
    private var w:Double {slabW-x-44}
    private func totals(_ t:Logbook.Totals,_ session:Bool){
        var y=H-250.0
        if t.tries+t.unread==0 && t.seconds<1 {
            text(session ? "Nothing yet this session":"Nothing here yet",x,y+20,.loud,44,maxWidth:w)
            _=para("Ride for a minute and this page fills in: what you landed, what the game couldn't read, and what to work on.",x,y-20,w);return
        }
        let c=w/3
        number("\(t.landed)","tricks landed",x,y);number("\(Int((t.rate*100).rounded()))%","of \(t.tries) tries",x+c,y);number(grouped(t.points),"points banked",x+2*c,y)
        y-=104
        number(clockText(t.seconds),"rolling",x,y,46);number(String(format:"%.1f km",t.metres/1000),"covered",x+c,y,46);number("\(Int(t.topSpeed)) km/h","top speed",x+2*c,y,46)
        y-=90
        number("\(t.perfect)","perfect pops",x,y,46);number(grouped(t.bestLine),"best line banked",x+c,y,46);number("\(t.pushes)","pushes",x+2*c,y,46)
        y-=62;rule(x,y,w);y-=34
        // The three outcomes side by side, because they need different fixes.
        text("Where attempts went",x,y,.loud,28);y-=34
        let all=max(1,t.landed+t.bails+t.unread),parts=[("landed",t.landed,Ink.tar),("read, not landed",t.bails,Ink.orange),("not read",t.unread,Ink.chalk)]
        var bx=x
        for p in parts where p.1>0 {
            let pw=w*Double(p.1)/Double(all),b=block(p.2);b.frame=CGRect(x:bx,y:y-14,width:max(2,pw-3),height:26);b.borderColor=Ink.tar;b.borderWidth=2
            page.addSublayer(b);bx+=pw
        }
        y-=40;var lx=x
        for p in parts {
            let k=block(p.2);k.frame=CGRect(x:lx,y:y,width:13,height:13);k.borderColor=Ink.tar;k.borderWidth=2;page.addSublayer(k)
            let s=text("\(p.1) \(p.0)",lx+20,y+1,.text,16);lx+=s.width+48
        }
        y-=46
        if let q=t.topCause {
            text("Work on: \(q.0.title.lowercased())",x,y,.loud,28,maxWidth:w)
            _=para("It cost you \(q.1) \(q.1==1 ? "attempt":"attempts"). \(q.0.fix)",x,y-27,w,18)
        }
    }
    private func parks(_ l:Logbook){
        let h=min(152,(H-230)/4)
        for i in 0..<4 {
            let top=H-168-Double(i)*h,t=Parks.tally(i),p=l.park(i),R=h*0.40,px=x+R+4,tx=x+2*R+30,tw=w-2*R-30
            let plan=ArenaPlan();plan.draw(Parks.all[i],scale:R/Arena.radius,ridden:p.hits,wheels:Parks.wheels(i));plan.root.position=CGPoint(x:px,y:top-h/2);page.addSublayer(plan.root)
            text(Parks.names[i],tx,top-h/2+22,.loud,36);text("\(Int((t.share*100).rounded()))%",x+w,top-h/2+22,.loud,36,align:.right)
            bar(tx,top-h/2+6,tw,t.share,8)
            text("\(t.wheels)/3 wheels   \(t.ridden)/\(t.features) obstacles   \(t.jobs)/\(Parks.jobs(i).count) challenges",tx,top-h/2-19,.text,16,maxWidth:tw)
            text(p.attack>0 ? "Score Attack \(grouped(p.attack)).  Best line \(grouped(p.bestLine))":p.bestLine>0 ? "Best line \(grouped(p.bestLine)).  No Score Attack yet":"No runs here yet",tx,top-h/2-42,.text,16,alpha:0.82,maxWidth:tw)
            if i<3 {rule(x,top-h+4,w)}
        }
    }
    private func records(_ l:Logbook){
        let t=l.life,r=l.records
        let rows:[(String,String,Bool)]=[
            ("Score Attack",r.attack>0 ? grouped(r.attack):"No run yet",r.attack>0),
            ("Time Trial",r.trial>0 ? String(format:"%.2f s",r.trial):"No run yet",r.trial>0),
            ("Best line banked",t.bestLine>0 ? grouped(t.bestLine):"None yet",t.bestLine>0),
            ("Most tricks in a line",t.longestLine>0 ? "\(t.longestLine)":"None yet",t.longestLine>0),
            ("Longest grind",t.grind>0.05 ? String(format:"%.1f m",t.grind):"None yet",t.grind>0.05),
            ("Longest manual",t.manual>0.05 ? String(format:"%.1f m",t.manual):"None yet",t.manual>0.05),
            ("Top speed",t.topSpeed>0 ? "\(Int(t.topSpeed)) km/h":"None yet",t.topSpeed>0)
        ]
        for (i,q) in rows.enumerated() {
            let y=H-226-Double(i)*66
            text(q.0,x,y,.text,22);text(q.1,x+w,y-4,.loud,q.2 ? 44:26,align:.right,alpha:q.2 ? 1:0.6);rule(x,y-24,w)
        }
    }
    private func goals(_ l:Logbook){
        let g=l.goals,c=w/2,rows=(g.count+1)/2,rowH=min(96,(H-270)/Double(rows))
        for (i,q) in g.enumerated() {
            let gx=x+Double(i/rows)*(c+10),y=H-214-Double(i%rows)*rowH
            if q.done {paint(CGRect(x:gx-12,y:y-9,width:c-6,height:38))}
            text(q.title,gx,y,.loud,28,maxWidth:c-40)
            text(q.line,gx,y-29,.text,15,maxWidth:c-30)
            if !q.done {
                bar(gx,y-46,c-128,q.have/q.want,7)
                text("\(grouped(Int(q.have)))/\(grouped(Int(q.want)))",gx+c-24,y-48,.text,13,align:.right)
            }
        }
    }
    override func key(_ k:MenuKey){
        switch k {
        case .up,.previous,.left:go(tab-1)
        case .down,.next,.right:go(tab+1)
        case .back:onClose()
        default:break
        }
    }
    override func press(_ p:CGPoint){if let i=tabAt.firstIndex(where:{$0.contains(p)}) {go(i)}}
    override func tick(_ dt:Double){
        super.tick(dt)
        guard !root.isHidden else {return}
        fill.step(dt)
        let on=clamp(show.x),px=slabW+44+50*(1-on),bw=W-slabW-88
        for l in [level,levelBack,levelBar,levelLine,nextUp] as [CALayer] {l.opacity=Float(on)}
        level.position=CGPoint(x:px,y:178);levelBack.frame=CGRect(x:px-3,y:141,width:bw+6,height:18);levelBar.frame=CGRect(x:px,y:144,width:bw*clamp(fill.x),height:12)
        levelLine.position=CGPoint(x:px,y:108);nextUp.position=CGPoint(x:px,y:78)
    }
}
