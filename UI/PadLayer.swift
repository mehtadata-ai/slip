import Cocoa
import QuartzCore

/// What the game sees on the trackpad. The outline is the real pad; the deck lies under the two fingers.
final class PadLayer {
    let meter=block(Ink.yellow),pressureLabel=Loud()
    func pressure(_ a:Ride){
        let p=a.load
        let name = !Settings.on("force") ? "PRESS OFF":p.sliding ? "SLIDE":p.cushioned && a.flash>0 ? "SOFT LAND":a.balance.locked ? (p.grip>0.6 ? "GRIP":"RAIL"):"PRESS"
        pressureLabel.set(name+"  "+String(Int(p.level*100))+"%",.text,13,align:.right,maxWidth:w)
        pressureLabel.position=CGPoint(x:w,y:-24)
        meter.frame=CGRect(x:0,y:-7,width:w*p.level,height:4)
    }
    let root=CALayer()
    let field=CALayer(),plate:CAShapeLayer,neutral=shape(stroke:Ink.fade(Ink.chalk,0.38),1.2)
    let lane=shape(stroke:Ink.yellow,2.4),deck=CALayer(),wood=shape(),bolts=shape(fill:Ink.fade(Ink.chalk,0.7))
    let front=CALayer(),rear=CALayer(),frontDot:CAShapeLayer,rearDot:CAShapeLayer
    let frontTrail:[CAShapeLayer],rearTrail:[CAShapeLayer],extra=shape(stroke:Ink.chalk,2),foot=CALayer(),footDot=shape(fill:Ink.chalk,stroke:Ink.tar,3),footRing=shape(stroke:Ink.yellow,4),burst=shape(stroke:Ink.chalk,4)
    let ghostF=shape(stroke:Ink.blue,2.5),ghostR=shape(stroke:Ink.orange,2.5),ghostPath=shape(stroke:Ink.chalk,3)
    let flickF=shape(stroke:Ink.blue,6),flickR=shape(stroke:Ink.orange,6)
    let rail=shape(stroke:Ink.chalk,2.5),bead=CALayer()
    let call=Loud(),note=Loud()
    private(set) var w=250.0,h=156.0
    private var historyF=[(Double,CGPoint)](),historyR=[(Double,CGPoint)](),clock=0.0
    private var flash=0.0,noteLife=0.0,callLife=0.0,lastFlip=0,lastScoop=0
    private var press=Spring(1,hz:6,damp:0.5),steer=Spring(0,hz:7,damp:0.8)
    private var lastFrame=PadFrame()
    var showLane=false,showLabels=true
    var demo:HUDFrame.Lesson?
    var compact=false

    init(){
        plate=shape(fill:Ink.fade(Ink.tar,0.66),stroke:Ink.chalk,2)
        let dot=CGPath(ellipseIn:.init(x:-13,y:-13,width:26,height:26),transform:nil)
        frontDot=shape(dot,fill:Ink.blue,stroke:Ink.tar,3);rearDot=shape(dot,fill:Ink.orange,stroke:Ink.tar,3)
        frontTrail=(0..<9).map{shape(stroke:Ink.blue,Double(3+$0)*0.95)}
        rearTrail=(0..<9).map{shape(stroke:Ink.orange,Double(3+$0)*0.95)}
        root.addSublayer(field);root.addSublayer(meter);root.addSublayer(pressureLabel)
        for l in [plate,neutral] {field.addSublayer(l)}
        neutral.lineDashPattern=[2,5]
        deck.addSublayer(wood);deck.addSublayer(bolts);field.addSublayer(deck)
        wood.fillColor=Ink.tar;wood.strokeColor=Ink.hex(0xE8C08C);wood.lineWidth=2.5
        field.addSublayer(lane)
        for l in frontTrail+rearTrail {field.addSublayer(l)}
        for l in [ghostPath,ghostF,ghostR] {l.opacity=0;field.addSublayer(l)}
        ghostF.path=dot;ghostR.path=dot
        for l in [flickF,flickR] {l.opacity=0;field.addSublayer(l)}
        field.addSublayer(extra)
        footDot.path=dot;footRing.path={let p=CGMutablePath();p.addArc(center:.zero,radius:19,startAngle:.pi/2,endAngle:-.pi*1.5,clockwise:true);return p}()
        burst.path=CGPath(ellipseIn:.init(x:-20,y:-20,width:40,height:40),transform:nil);burst.opacity=0
        let pt=TextInk("P",.wide,13,Ink.tar,align:.centre);pt.position=CGPoint(x:0,y:-4.7)
        for l in [burst,footDot,footRing,pt] as [CALayer] {foot.addSublayer(l)}
        foot.isHidden=true;field.addSublayer(foot)
        front.addSublayer(frontDot);rear.addSublayer(rearDot)
        let f=TextInk("F",.wide,13,Ink.tar,align:.centre),r=TextInk("R",.wide,13,Ink.tar,align:.centre)
        for (t,p) in [(f,front),(r,rear)] {t.position=CGPoint(x:0,y:-4.7);p.addSublayer(t);field.addSublayer(p)}
        field.addSublayer(rail)
        let b=shape(CGPath(roundedRect:.init(x:-13,y:-5,width:26,height:10),cornerWidth:5,cornerHeight:5,transform:nil),fill:Ink.chalk,stroke:Ink.tar,3)
        bead.addSublayer(b);field.addSublayer(bead)
        call.colour=Ink.chalk;root.addSublayer(call);root.addSublayer(note)
        size(250)
    }

    func size(_ width:Double,aspect:Double=1.6){
        w=width;h=width/max(1.2,min(2,aspect))
        plate.path=CGPath(roundedRect:.init(x:0,y:0,width:w,height:h),cornerWidth:9,cornerHeight:9,transform:nil)
        let r=CGMutablePath()
        r.move(to:.init(x:0,y:-17));r.addLine(to:.init(x:w,y:-17))
        for i in 0...4 {let x=w*Double(i)/4;r.move(to:.init(x:x,y:i==2 ? -24:-20));r.addLine(to:.init(x:x,y:i==2 ? -10:-14))}
        rail.path=r;rail.shadowOpacity=0
    }
    private func at(_ p:CGPoint)->CGPoint {CGPoint(x:p.x*w,y:p.y*h)}

    func say(_ s:String){call.set(s,.loud,compact ? 22:28,align:.right,maxWidth:w*1.2);callLife=1.5}
    func miss(_ s:String){note.colour=Ink.yellow;note.set(s,.text,16,align:.right,maxWidth:w*1.6);noteLife=2.6}
    func clear(){callLife=0;noteLife=0}
    func hit(){press.v -= 9}
    func pushed(){spread=0;press.v += 5}
    private var spread=9.0,footLife=0.0

    func update(_ f:PadFrame,_ dt:Double){
        if abs(f.aspect-w/h)>0.02 {size(w,aspect:f.aspect)}
        clock+=dt;lastFrame=f
        let has=f.front != nil && f.rear != nil
        front.isHidden=f.front==nil;rear.isHidden=f.rear==nil
        let restF=CGPoint(x:0.42,y:0.72),restR=CGPoint(x:0.58,y:0.28)
        let F=at(f.front ?? restF),R=at(f.rear ?? restR)
        front.position=F;rear.position=R
        // Deck: fitted to the contact span, nose toward F.
        let a=atan2(F.y-R.y,F.x-R.x),span=hypot(F.x-R.x,F.y-R.y)
        let len=max(60,span+38),wide=min(38,max(25,len*0.27))
        wood.path=CGPath(roundedRect:.init(x:-len/2,y:-wide/2,width:len,height:wide),cornerWidth:wide/2,cornerHeight:wide/2,transform:nil)
        let bp=CGMutablePath()
        for s in [-1.0,1.0] {for i in [-3.0,3.0] {for j in [-4.0,4.0] {
            bp.addEllipse(in:.init(x:s*(Double(len)/2-29)+i-1.1,y:j-1.1,width:2.2,height:2.2))
        }}}
        bolts.path=bp
        deck.position=CGPoint(x:(F.x+R.x)/2,y:(F.y+R.y)/2)
        deck.transform=CATransform3DMakeRotation(a,0,0,1)
        deck.opacity=has ? 1:0.34
        // Trails taper and fade over 0.4 seconds.
        func trail(_ store:inout [(Double,CGPoint)],_ p:CGPoint?,_ layers:[CAShapeLayer]){
            store.removeAll{clock-$0.0>0.4}
            if let p=p {store.append((clock,at(p)))} else {store=[]}
            for (i,l) in layers.enumerated() {
                let lo=0.4*(1-Double(i)/9),hi=0.4*(1-Double(i+1)/9)
                let seg=store.filter{clock-$0.0<=lo+0.02 && clock-$0.0>=hi-0.02}
                guard seg.count>1,hypot(seg.first!.1.x-seg.last!.1.x,seg.first!.1.y-seg.last!.1.y)>0.8 else {l.path=nil;continue}
                let q=CGMutablePath();q.addLines(between:seg.map{$0.1});l.path=q
                l.opacity=Float(0.15+Double(i)*0.09)
            }
        }
        trail(&historyF,f.front,frontTrail);trail(&historyR,f.rear,rearTrail)
        let ex=CGMutablePath()
        for p in f.extra {let q=at(p);ex.addEllipse(in:.init(x:q.x-11,y:q.y-11,width:22,height:22))}
        extra.path=ex
        // The pushing finger stays visible for a moment, because a good push is a quick tap.
        spread+=dt;footLife-=dt
        if let q=f.push {foot.position=at(q);footLife=0.4}
        foot.isHidden=footLife<=0;foot.opacity=Float(clamp(footLife*5))
        footRing.strokeEnd=CGFloat(1-f.pushWait);burst.opacity=Float(clamp(1-spread*2.6)*0.9)
        burst.transform=CATransform3DMakeScale(1+spread*3.4,1+spread*3.4,1)
        // Neutral line and steering bead.
        let n=CGMutablePath();n.move(to:.init(x:f.centre*w,y:8));n.addLine(to:.init(x:f.centre*w,y:h-8))
        neutral.path=has && !f.airborne ? n:nil
        steer.target=f.steer;steer.step(dt)
        bead.position=CGPoint(x:w/2+steer.x*(w/2-13),y:-17)
        bead.transform=CATransform3DMakeRotation(-steer.x*0.32,0,0,1)
        // Pop travel: how far the tail finger must flick, and how far it has gone.
        if (showLane || f.travel>0.12) && has && !f.airborne {
            let d=f.popDistance*h,u=CGPoint(x:cos(a+Double.pi),y:sin(a+Double.pi))
            let s=CGPoint(x:R.x+u.x*16,y:R.y+u.y*16),e=CGPoint(x:s.x+u.x*max(9,d),y:s.y+u.y*max(9,d))
            let q=CGMutablePath();q.move(to:.init(x:e.x-u.y*13,y:e.y+u.x*13));q.addLine(to:.init(x:e.x+u.y*13,y:e.y-u.x*13))
            q.move(to:s);q.addLine(to:.init(x:s.x+(e.x-s.x)*f.travel,y:s.y+(e.y-s.y)*f.travel))
            lane.path=q
        } else {lane.path=nil}
        // Recognised flicks are painted once, relative to the nose.
        if f.flip != lastFlip || f.scoop != lastScoop {
            func paint(_ l:CAShapeLayer,_ p:CGPoint,_ v:Int){
                guard v != 0 else {return}
                let reach=Double(abs(v)==2 ? 74:48)*(w/250),dir=a-Double.pi/2,s=v>0 ? 1.0:-1.0
                let e=CGPoint(x:p.x+cos(dir)*reach*s,y:p.y+sin(dir)*reach*s)
                let end=CGPoint(x:min(w-7,max(7,e.x)),y:min(h-7,max(7,e.y)))
                l.path=Mark.arrow(CGPoint(x:p.x-cos(dir)*8*s,y:p.y-sin(dir)*8*s),end,head:15);flash=1
            }
            if f.flip != lastFlip {paint(flickF,F,f.flip)}
            if f.scoop != lastScoop {paint(flickR,R,f.scoop)}
            lastFlip=f.flip;lastScoop=f.scoop
        }
        flash=max(0,flash-dt*1.1)
        flickF.opacity=f.flip != 0 ? Float(min(1,flash*2)):0
        flickR.opacity=f.scoop != 0 ? Float(min(1,flash*2)):0
        press.step(dt);press.target=1
        field.transform=CATransform3DMakeScale(press.x,press.x,1)
        lesson(has && f.airborne)
        callLife-=dt;noteLife-=dt
        call.isHidden = !showLabels || callLife<=0;note.isHidden = !showLabels || noteLife<=0
        call.opacity=Float(clamp(callLife*4));note.opacity=Float(clamp(noteLife*4))
        call.position=CGPoint(x:w,y:h+(note.isHidden ? 12:36));note.position=CGPoint(x:w,y:h+13)
    }
    /// Ghost fingers perform the current lesson on a loop while the player is not in the air.
    private func lesson(_ busy:Bool){
        guard let d=demo,!busy else {for l in [ghostF,ghostR,ghostPath] {l.opacity=0};return}
        let t=clock.truncatingRemainder(dividingBy:2.4)
        var F=CGPoint(x:0.44,y:0.72),R=CGPoint(x:0.56,y:0.28)
        let pop=smooth((t-0.55)/0.16),flick=smooth((t-0.95)/0.17),back=smooth((t-1.55)/0.4)
        let q=CGMutablePath()
        let F0=at(F),R0=at(R)
        let ax=Double(F0.x-R0.x),ay=Double(F0.y-R0.y),k=hypot(ax,ay),u=CGPoint(x:ax/k,y:ay/k),v=CGPoint(x:u.y,y:-u.x)
        func shift(_ p:CGPoint,_ a:Double,_ c:Double)->CGPoint {CGPoint(x:p.x+u.x*a+v.x*c,y:p.y+u.y*a+v.y*c)}
        let reach=h*0.17,wide={(n:Int)->Double in Double(n.signum())*self.w*(abs(n)==2 ? 0.27:0.16)}
        F=shift(F0,d.nose ? reach*pop*(1-back):0,wide(d.flip)*flick*(1-back))
        R=shift(R0,d.nose ? 0:-reach*pop*(1-back),wide(d.scoop)*flick*(1-back))
        for (from,to) in [(F0,F),(R0,R)] where back<0.05 && hypot(from.x-to.x,from.y-to.y)>14 {q.move(to:from);q.addLine(to:to)}
        ghostPath.path=q
        // Boardslide: both fingers turn together at the top of the jump.
        if d.twist {
            let a = -flick*(1-back)*0.95,m=CGPoint(x:(F.x+R.x)/2,y:(F.y+R.y)/2)
            func turn(_ p:CGPoint)->CGPoint {CGPoint(x:m.x+(p.x-m.x)*cos(a)-(p.y-m.y)*sin(a),y:m.y+(p.x-m.x)*sin(a)+(p.y-m.y)*cos(a))}
            F=turn(F);R=turn(R)
        }
        let fade=Float(min(clamp(t*5),clamp((2.35-t)*5)))*(lastFrame.front==nil ? 1:0.45)
        ghostF.position=F;ghostR.position=R
        ghostF.opacity=fade;ghostR.opacity=fade;ghostPath.opacity=fade*0.6
    }
}
