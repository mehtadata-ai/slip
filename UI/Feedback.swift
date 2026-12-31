import Cocoa
import QuartzCore

/// Two stones answer two questions. READ: did the game understand the fingers? LANDED: did the board come down right?
/// An unread gesture never gets a painted stone, only a bare chalk outline, so the two failures can't be confused.
final class VerdictCard {
    let root=CALayer()
    private let read=CALayer(),land=CALayer(),title=Loud(),fix=Loud(),meter=CALayer()
    private var age=99.0,hold=0.0,a=CALayer(),slide=Spring(0,hz:3.6,damp:0.6),left=Spring(0,hz:4,damp:0.45),right=Spring(0,hz:4,damp:0.45)
    private var fall=0.0,bailed=false
    init(){for l in [read,land,title,fix,meter] as [CALayer] {root.addSublayer(l)}}
    private func tick(_ c:CGPoint,_ ok:Bool)->CGPath {
        let p=CGMutablePath()
        if ok {p.move(to:.init(x:c.x-8,y:c.y));p.addLine(to:.init(x:c.x-2,y:c.y-7));p.addLine(to:.init(x:c.x+10,y:c.y+9))}
        else {p.move(to:.init(x:c.x-8,y:c.y-8));p.addLine(to:.init(x:c.x+8,y:c.y+8));p.move(to:.init(x:c.x+8,y:c.y-8));p.addLine(to:.init(x:c.x-8,y:c.y+8))}
        return p
    }
    /// ok nil draws the bare outline of something that never happened.
    private func stone(_ l:CALayer,_ s:String,_ ok:Bool?,_ w:Double){
        l.sublayers=nil
        let box=CGPath(rect:.init(x:0,y:0,width:w,height:46),transform:nil)
        guard let good=ok else {
            l.addSublayer(shape(box,fill:Ink.fade(Ink.tar,0.55),stroke:Ink.tar,8))
            let o=shape(box,stroke:Ink.chalk,3);o.lineDashPattern=[7,8];l.addSublayer(o)
            let t=TextInk(s,.loud,30,Ink.chalk);t.position=CGPoint(x:44,y:12.5);l.addSublayer(t)
            l.addSublayer(shape(tick(.init(x:23,y:23),false),stroke:Ink.chalk,5));return
        }
        let e=shape(box,fill:Ink.tar,stroke:Ink.tar,7);l.addSublayer(e)
        let f=block(nil,good ? Surface.paint:Surface.concrete);f.frame=CGRect(x:0,y:0,width:w,height:46);f.contentsRect=CGRect(x:0.2,y:0.3,width:w/1024,height:0.18);l.addSublayer(f)
        if !good {
            // A crack through the stone.
            let c=CGMutablePath();c.move(to:.init(x:w*0.70,y:46));c.addLine(to:.init(x:w*0.74,y:31));c.addLine(to:.init(x:w*0.69,y:20));c.addLine(to:.init(x:w*0.76,y:0));l.addSublayer(shape(c,stroke:Ink.tar,3))
        }
        let t=TextInk(s,.loud,30,Ink.tar);t.position=CGPoint(x:44,y:12.5);l.addSublayer(t)
        l.addSublayer(shape(tick(.init(x:23,y:23),good),stroke:Ink.tar,5))
    }
    func show(_ v:Attempt,brief:Bool,maxWidth:Double){
        age=0;bailed=v.kind == .bailed;fall=0
        hold=v.kind == .clean ? 1.3:brief ? 2.4:3.8
        slide.snap(0);slide.target=1;left.snap(0.6);left.target=1;right.snap(0.3);right.target=1
        meter.sublayers=nil
        let deg={(r:Double)->Int in Int((abs(r)*180/Double.pi).rounded())}
        switch v.kind {
        case .unread:
            stone(read,"NOT READ",nil,166);land.isHidden=true
            title.colour=Ink.chalk;title.set(v.cause.title,.loud,34,maxWidth:maxWidth)
            if v.cause == .popShort {reach(v.reach)}
        case .partial:
            stone(read,"POP READ",true,160);stone(land,v.cause.rail ? "RAIL MISSED":"FLICK MISSED",nil,206);land.isHidden=false
            let how=v.cause == .railWide ? String(format:"%.1f m %@ of the rail",abs(v.offset),v.offset>0 ? "right":"left"):v.cause == .railShort || v.cause == .railLong ? String(format:"%.1f m %@ the rail",abs(v.over),v.over<0 ? "short of":"past"):v.cause.title
            title.colour=Ink.chalk;title.set(how,.loud,34,maxWidth:maxWidth)
        case .bailed:
            stone(read,"READ",true,118);stone(land,"NOT LANDED",false,190);land.isHidden=false
            title.colour=Ink.chalk
            let turn=(v.cause == .underTurn || v.cause == .overTurn) && v.needed>0 ? ", \(v.turned)° of \(v.needed)°":""
            title.set(v.cause.title+turn,.loud,34,maxWidth:maxWidth);if turn != "" {gauge(v)}
        case .rough,.clean:
            stone(read,"READ",true,118);stone(land,v.kind == .clean ? "CLEAN":"ROUGH",true,130);land.isHidden=false
            let off=max(deg(v.tilt),deg(v.twist))
            title.colour=Ink.chalk;title.set(v.needed==0 ? "Level":off<2 ? "Dead level":"\(off)° off",.loud,34,maxWidth:maxWidth)
            if v.needed>0 {gauge(v)}
        }
        let help=v.kind == .clean ? "":v.kind == .rough ? "Half points. "+v.cause.fix:v.cause.fix
        fix.colour=Ink.yellow;fix.set(help,.text,19,maxWidth:maxWidth);fix.isHidden=brief && v.kind != .unread && v.kind != .bailed
        let w=v.kind == .unread ? 166.0:v.kind == .partial ? 160:118
        land.position=CGPoint(x:w+9,y:0)
    }
    /// How far the pop flick went, against the line it had to cross.
    private func reach(_ r:Double){
        let w=240.0,need=w*0.8
        let back=CGMutablePath();back.move(to:.init(x:0,y:0));back.addLine(to:.init(x:w,y:0));meter.addSublayer(shape(back,stroke:Ink.tar,17))
        let go=CGMutablePath();go.move(to:.init(x:0,y:0));go.addLine(to:.init(x:max(2,need*r),y:0));meter.addSublayer(shape(go,stroke:Ink.chalk,9))
        let line=CGMutablePath();line.move(to:.init(x:need,y:-15));line.addLine(to:.init(x:need,y:15));meter.addSublayer(shape(line,stroke:Ink.tar,11));meter.addSublayer(shape(line,stroke:Ink.yellow,5))
        let t=Loud(.loud,26,Ink.chalk,"\(Int(r*100))%");t.position=CGPoint(x:w+18,y:-9);meter.addSublayer(t)
    }
    /// The deck end-on at touchdown, over the angles that count as clean and rough.
    private func gauge(_ v:Attempt){
        let c=CGPoint(x:62,y:0),err=abs(v.tilt)>=abs(v.twist) ? v.tilt:v.twist,a=max(-1.35,min(1.35,err))
        func wedge(_ lim:Double)->CGPath {
            let p=CGMutablePath()
            for s in [0.0,Double.pi] {p.move(to:c);p.addArc(center:c,radius:56,startAngle:s-lim,endAngle:s+lim,clockwise:false);p.closeSubpath()}
            return p
        }
        let disc=CGPath(ellipseIn:.init(x:c.x-60,y:-60,width:120,height:120),transform:nil)
        meter.addSublayer(shape(disc,fill:Ink.fade(Ink.tar,0.86)))
        meter.addSublayer(shape(wedge(0.61),fill:Ink.fade(Ink.chalk,0.22)));meter.addSublayer(shape(wedge(0.24),fill:Ink.fade(Ink.chalk,0.62)))
        let d=CGMutablePath();d.move(to:.init(x:c.x-cos(a)*50,y:-sin(a)*50));d.addLine(to:.init(x:c.x+cos(a)*50,y:sin(a)*50))
        meter.addSublayer(shape(d,stroke:Ink.tar,13));meter.addSublayer(shape(d,stroke:Ink.orange,7))
        for (i,s) in ["Clean","Rough"].enumerated() {
            let k=block(Ink.fade(Ink.chalk,i==0 ? 0.62:0.22));k.frame=CGRect(x:138,y:12-Double(i)*26,width:14,height:14);k.borderColor=Ink.chalk;k.borderWidth=1.5
            let t=Loud(.text,15,Ink.chalk,s);t.position=CGPoint(x:160,y:14-Double(i)*26);meter.addSublayer(k);meter.addSublayer(t)
        }
    }
    func clear(){age=99}
    func tick(_ dt:Double){
        age+=dt;slide.step(dt);left.step(dt);right.step(dt)
        let on=clamp((hold-age)*4);root.isHidden=on<=0;guard on>0 else {return}
        root.opacity=Float(on)
        read.transform=CATransform3DMakeScale(left.x,left.x,1)
        // A failed landing tips its stone over the kerb.
        if bailed {fall+=dt}
        let tip=bailed ? -0.10*smooth((fall-0.18)/0.16):0
        land.transform=CATransform3DRotate(CATransform3DMakeScale(right.x,right.x,1),tip,0,0,1)
        title.position=CGPoint(x:-14*(1-slide.x),y:-39);fix.position=CGPoint(x:-14*(1-slide.x),y:-68);meter.position=CGPoint(x:0,y:-142)
    }
}

/// A lesson as steps that light while you do them.
final class LessonCard {
    let root=CALayer()
    typealias State=RailCoach.State
    private let small=Loud(),big=Loud(),line=Loud(),row=CALayer(),foot=Loud()
    private var state=[State](),index = -1,streak=0,message="",messageLife=0.0,warn=false,resting=false,drawn="",kick=Spring(1,hz:4.5,damp:0.4)
    private(set) var streakText=""
    init(){for l in [small,big,line,row,foot] as [CALayer] {root.addSublayer(l)}}
    private func say(_ s:String,_ w:Bool,_ t:Double=4.5){message=s;warn=w;messageLife=t}
    func handle(_ e:HUDEvent,_ f:HUDFrame){
        guard let l=f.lesson,l.drill.isEmpty,l.index<Lesson.list.count else {return}
        let flicks=l.flip != 0 || l.scoop != 0,last=state.count-1
        guard last>=2 else {return}
        switch e {
        case .pop:
            state=Array(repeating:.waiting,count:state.count);state[0] = .done
            state[1]=f.nose==l.nose ? .done:.failed;messageLife=0
            if f.nose != l.nose {say("That was a \(f.nose ? "nollie":"tail pop"). Start with the \(l.nose ? "front":"rear") finger.",true)}
        case .trick:
            if flicks && f.flip==l.flip && f.scoop==l.scoop {state[2] = .done}
        case .verdict(let a):
            if a.kind == .unread {state[1] = .failed;streak=0;say(lesson(l,1),true);return}
            let right=a.name.replacingOccurrences(of:"LATE ",with:"")==l.title
            if a.landed && right && a.kind != .partial {
                state=Array(repeating:.done,count:state.count);streak+=1;kick.v=6
                say(streak>=3 ? "Learned. Press K for the next trick.":streak==1 ? "Landed. Now do it again.":"Two in a row. One more.",false,6)
            } else {
                streak=0
                if flicks && !(f.flip==l.flip && f.scoop==l.scoop) {
                    state[2] = .failed
                    say(a.kind == .partial ? lesson(l,2):"Read as \(a.name). "+plain(l.tip),true,6)
                } else if !flicks && !right {say("Read as \(a.name). Leave out the sideways flick.",true,6)}
                if !a.landed {state[last] = .failed;say(lesson(l,last),true,6)}
            }
        default:break
        }
    }
    /// The verdict card already gives the correction, so the lesson repeats how the step goes.
    private func lesson(_ l:HUDFrame.Lesson,_ i:Int)->String {Teaching.all[l.index].steps[i].line}
    private func plain(_ s:String)->String {s.hasPrefix("Landed") ? "":HUD.plain(s)}
    func reset(){index = -1;streak=0;messageLife=0}
    func update(_ l:HUDFrame.Lesson,_ f:HUDFrame,_ dt:Double,_ W:Double,small min:Bool,coach:RailCoach?=nil){
        let steps=Teaching.all[l.index].steps
        if index != l.index {index=l.index;streak=0;state=Array(repeating:.waiting,count:steps.count);messageLife=0}
        messageLife-=dt;kick.target=1;kick.step(dt)
        let rail=l.index>=Lesson.list.count ? coach:nil
        if let c=rail {state=c.state;streak=c.streak;message=c.message;warn=c.warn;messageLife=c.life;if c.kick {kick.v=6}}
        resting=f.pad.front != nil && f.pad.rear != nil
        if rail==nil && f.phase != .air && messageLife<=0 {
            // A settled board clears the last attempt.
            for i in state.indices {state[i]=i==0 && resting ? .done:.waiting}
        }
        small.set(l.drill.isEmpty ? "\(rail==nil ? "Lesson \(l.index+1)":"Rail lesson \(l.index-Lesson.list.count+1)") of \(l.count)    J  K to change":l.drill,.text,16);small.position = .zero
        big.set(l.title,.loud,min ? 44:58,maxWidth:W*0.34);big.position=CGPoint(x:0,y:min ? -44:-56)
        big.transform=CATransform3DMakeScale(kick.x,kick.x,1)
        let y=min ? -92.0:-108.0
        row.isHidden = !l.drill.isEmpty;foot.isHidden = !l.drill.isEmpty
        if l.drill.isEmpty {
            let now=state.firstIndex(of:.waiting) ?? state.count
            let id="\(l.index)|\(state.map{"\($0)"}.joined())|\(streak)"
            if id != drawn {drawn=id;draw(steps,now)}
            row.position=CGPoint(x:0,y:y)
            let text=messageLife>0 ? message:now<steps.count ? steps[now].line:""
            line.colour=messageLife>0 && warn ? Ink.yellow:Ink.chalk
            line.set(text,.text,19,maxWidth:W*0.42);line.position=CGPoint(x:0,y:y-30)
            foot.set("In a row  \(Swift.min(3,streak))/3",.text,16);foot.position=CGPoint(x:0,y:y-57)
        } else {
            line.colour=l.tip.hasPrefix("Pop now") ? Ink.yellow:Ink.chalk
            line.set(l.tip.isEmpty ? l.cue:l.tip,.text,19,maxWidth:W*0.42);line.position=CGPoint(x:0,y:y+20)
        }
    }
    private func draw(_ steps:[Teaching.Step],_ now:Int){
        row.sublayers=nil;var x=0.0
        for (i,s) in steps.enumerated() {
            let t=TextInk(s.title,.loud,25,Ink.tar),w=t.width+30,r=CGRect(x:x,y:0,width:w,height:36),p=CGPath(rect:r,transform:nil)
            let st=state[i]
            row.addSublayer(shape(p,fill:Ink.tar,stroke:Ink.tar,7))
            if st == .done {let b=block(nil,Surface.paint);b.frame=r;b.contentsRect=CGRect(x:0.1,y:0.3,width:w/1024,height:0.14);row.addSublayer(b)}
            else if st == .failed {
                let b=block(nil,Surface.concrete);b.frame=r;b.contentsRect=CGRect(x:0.1,y:0.3,width:w/1024,height:0.14);row.addSublayer(b)
            } else {
                t.fillColor=i==now ? Ink.chalk:Ink.fade(Ink.chalk,0.6)
                if i==now {row.addSublayer(shape(p,stroke:Ink.chalk,2.5))}
            }
            t.position=CGPoint(x:x+15,y:9);row.addSublayer(t)
            if st == .failed {
                let c=CGMutablePath();c.move(to:.init(x:x+7,y:7));c.addLine(to:.init(x:x+w-7,y:29));row.addSublayer(shape(c,stroke:Ink.orange,5))
            }
            x+=w+8
        }
    }
}

/// Third-finger pushes: what the push added, or why it didn't count.
final class PushMark {
    let root=CALayer()
    private let gain=Loud(),why=Loud(),lines=shape(stroke:Ink.chalk,5),back=shape(stroke:Ink.tar,11)
    private var age=9.0,bad=9.0,kick=Spring(1,hz:5,damp:0.4)
    init(){
        let p=CGMutablePath();for (i,w) in [34.0,52,26].enumerated() {let y=Double(i)*12;p.move(to:.init(x:-w,y:y));p.addLine(to:.init(x:0,y:y))}
        back.path=p;lines.path=p
        for l in [back,lines,gain,why] as [CALayer] {root.addSublayer(l)}
    }
    func push(_ kmh:Double){age=0;bad=9;kick.snap(1);kick.v=9;gain.set("+\(max(1,Int(kmh.rounded()))) km/h",.loud,40);gain.colour=Ink.chalk}
    func refuse(_ s:String){bad=0;age=9;why.colour=Ink.yellow;why.set(s,.text,18)}
    func tick(_ dt:Double){
        age+=dt;bad+=dt;kick.target=1;kick.step(dt)
        let a=clamp((0.95-age)*4),b=clamp((1.6-bad)*4)
        root.isHidden=a<=0 && b<=0
        gain.opacity=Float(a);why.opacity=Float(b);lines.opacity=Float(a);back.opacity=Float(a)
        // Speed lines streak back as the push lands.
        let q=smooth(age/0.35);lines.strokeStart=CGFloat(0);lines.position=CGPoint(x:52+26*q,y:4);back.position=lines.position
        gain.position=CGPoint(x:94+26*q,y:0);gain.transform=CATransform3DMakeScale(kick.x,kick.x,1);why.position=CGPoint(x:0,y:6)
    }
}
