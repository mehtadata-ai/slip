import Cocoa
import QuartzCore

/// Settings are stencilled on a slab beside the running game, so every change shows its effect.
final class SettingsScreen:Screen {
    private final class Row {
        let item:Setting,layer=CALayer(),label=TextInk(),value=TextInk(),left=shape(stroke:Ink.tar,4),right=shape(stroke:Ink.tar,4)
        let track=shape(stroke:Ink.tar,5),done=shape(stroke:Ink.tar,13),wheel=CALayer(),toggle=CALayer(),knob=block(Ink.tar),rule=block(Ink.fade(Ink.tar,0.22))
        var pos=Spring(0,hz:5,damp:0.7),kick=Spring(0,hz:7,damp:0.3),nudge=0.0
        init(_ s:Setting){
            item=s
            for l in [rule,label,value,left,right,track,done,wheel,toggle] as [CALayer] {layer.addSublayer(l)}
            label.fillColor=Ink.tar;value.fillColor=Ink.tar;label.set(s.label,.text,22)
            let ring=CGPath(ellipseIn:.init(x:-13,y:-13,width:26,height:26),transform:nil)
            wheel.addSublayer(shape(ring,fill:Ink.chalk,stroke:Ink.tar,5))
            let spokes=CGMutablePath();spokes.move(to:.init(x:-6,y:0));spokes.addLine(to:.init(x:6,y:0));spokes.move(to:.init(x:0,y:-6));spokes.addLine(to:.init(x:0,y:6))
            wheel.addSublayer(shape(spokes,stroke:Ink.tar,3))
            toggle.addSublayer(shape(CGPath(roundedRect:.init(x:0,y:-15,width:72,height:30),cornerWidth:15,cornerHeight:15,transform:nil),stroke:Ink.tar,4))
            knob.cornerRadius=10;knob.bounds=CGRect(x:0,y:0,width:32,height:20);knob.anchorPoint=CGPoint(x:0.5,y:0.5);toggle.addSublayer(knob)
        }
    }
    let root=CALayer()
    var onClose:()->Void={},onDemo:(Settings.Demo)->Void={_ in},onTap:()->Void={},onSet:(String)->Void={_ in},touches:()->[CGPoint]={[]},padAspect:()->Double={1.6}
    let bigPad=PadLayer()
    var padFeed=PadFrame()
    /// Region of the screen left clear for the live view.
    private(set) var stage=CGRect.zero
    private let slab=CALayer(),face=block(nil,Surface.concrete),face2=block(nil,Surface.concrete),face3=block(nil,Surface.concrete),face4=block(nil,Surface.concrete),lip=block(Ink.fade(Ink.tar,0.55))
    private let title=TextInk("SETTINGS",.loud,96,Ink.tar),help=TextInk(),help2=TextInk(),status=TextInk(),keys=TextInk()
    private let brush=CALayer(),brushPaint=block(nil,Surface.paint),tab=CALayer(),tabPaint=block(nil,Surface.paint),tabMask=shape(fill:Ink.tar)
    private var names=[TextInk](),rows=[Row](),page=0,pick=0,W=1512.0,H=900.0,slabW=900.0
    private var show=Spring(0,hz:2.2,damp:0.82),by=Spring(0,hz:4.6,damp:0.66),ty=Spring(0,hz:4.2,damp:0.68),swap=Spring(1,hz:3.4,damp:0.8)
    private var dragging=false
    private var calibrating=0.0,isCalibrating=false,saved="",padShow=Spring(0,hz:2.6,damp:0.8)
    private var lastTouches=[CGPoint]()
    private let ring=shape(stroke:Ink.yellow,9),ringWord=Loud()

    init(){
        root.addSublayer(slab)
        for l in [face,face2,face3,face4,lip] {slab.addSublayer(l)}
        slab.addSublayer(tab);tab.addSublayer(tabPaint);tab.mask=tabMask
        slab.addSublayer(brush);brush.addSublayer(brushPaint)
        for t in [title,help,help2,status,keys] {t.fillColor=Ink.tar;slab.addSublayer(t)}
        for p in Settings.shown {let t=TextInk(p.name,.loud,42,Ink.tar);names.append(t);slab.addSublayer(t)}
        root.addSublayer(bigPad.root);bigPad.root.addSublayer(ring);bigPad.root.addSublayer(ringWord)
        bigPad.showLane=true;bigPad.plate.fillColor=Ink.fade(Ink.tar,0.92)
        root.isHidden=true
        build()
    }
    func enter(_ on:Bool){
        show.target=on ? 1:0
        if on {root.isHidden=false;for r in rows {sync(r,true)};onDemo(Settings.shown[page].demo)} else {isCalibrating=false;padShow.target=0}
    }
    private func build(){
        for r in rows {r.layer.removeFromSuperlayer()}
        rows=Settings.shown[page].items.map{Row($0)}
        for r in rows {slab.addSublayer(r.layer);sync(r,true)}
        pick=0;swap.snap(0);swap.target=1;by.snap(rowY(0));isCalibrating=false
        padShow.target=Settings.shown[page].demo == .pad ? 1:0
        describe()
    }
    private var rowX:Double {290}
    private var ctrlX:Double {slabW-352}
    private func rowY(_ i:Int)->Double {H-222-Double(i)*66}
    func layout(_ s:CGSize){
        W=s.width;H=s.height;slabW=min(960,W*0.64);root.frame=CGRect(origin:.zero,size:s)
        stage=CGRect(x:slabW,y:0,width:W-slabW,height:H)
        for (i,l) in [face,face2,face3,face4].enumerated() {
            let y=Double(i)*256;l.frame=CGRect(x:-60,y:y,width:slabW+60,height:256);Surface.window(l,slabW+60,256,[2,5,0,3][i])
        }
        lip.frame=CGRect(x:slabW,y:0,width:7,height:H)
        title.position=CGPoint(x:48,y:H-122)
        for (i,n) in names.enumerated() {n.position=CGPoint(x:58,y:H-222-Double(i)*58)}
        keys.position=CGPoint(x:58,y:36)
        keys.set("↑↓ choose    ←→ change    Tab next page    Esc back",.text,15);keys.opacity=0.72
        bigPad.size(min(430,(W-slabW)*0.78))
        by.snap(rowY(pick));ty.snap(H-222-Double(page)*58);describe()
        for r in rows {sync(r,true)}
    }
    private func describe(){
        guard pick<rows.count else {return}
        let i=rows[pick].item
        // Two short lines beat one shrunken line.
        let room=slabW-rowX-44
        var a=i.help,b=""
        if Glyphs.line(a,.text,19).width>room {
            var words=a.split(separator:" ").map(String.init),line=[String]()
            while !words.isEmpty,Glyphs.line((line+[words[0]]).joined(separator:" "),.text,19).width<room {line.append(words.removeFirst())}
            a=line.joined(separator:" ");b=words.joined(separator:" ")
        }
        help.set(a,.text,19);help2.set(b,.text,19)
        let y=rowY(rows.count)+4
        help.position=CGPoint(x:rowX,y:y);help2.position=CGPoint(x:rowX,y:y-26);status.position=CGPoint(x:rowX,y:y-(b.isEmpty ? 30:56))
        status.set(i.key=="calibrate" && !saved.isEmpty ? saved:i.live ? "":"Saved now. Takes effect when the game supports it.",.text,15)
    }
    private func sync(_ r:Row,_ snap:Bool=false){
        let v=Settings.value(r.item.key),w=316.0
        for l in [r.left,r.right,r.track,r.done,r.wheel,r.toggle] as [CALayer] {l.isHidden=true}
        switch r.item.control {
        case .choice(let c):
            r.left.isHidden=false;r.right.isHidden=false
            r.value.set(c[min(c.count-1,max(0,Int(v)))],.loud,32,align:.centre);r.value.position=CGPoint(x:ctrlX+w/2,y:-11)
            let a=CGMutablePath();a.move(to:.init(x:16,y:9));a.addLine(to:.init(x:6,y:0));a.addLine(to:.init(x:16,y:-9));r.left.path=a
            let b=CGMutablePath();b.move(to:.init(x:0,y:9));b.addLine(to:.init(x:10,y:0));b.addLine(to:.init(x:0,y:-9));r.right.path=b
            r.left.position=CGPoint(x:ctrlX,y:0);r.right.position=CGPoint(x:ctrlX+w-16,y:0)
            r.left.opacity=v>0 ? 1:0.25;r.right.opacity=Int(v)<c.count-1 ? 1:0.25
        case .slider(let lo,let hi,_,let f):
            for l in [r.track,r.done,r.wheel] as [CALayer] {l.isHidden=false}
            r.value.set(f(v),.loud,30,align:.right);r.value.position=CGPoint(x:ctrlX+w,y:-10)
            let q=CGMutablePath();q.move(to:.init(x:ctrlX,y:0));q.addLine(to:.init(x:ctrlX+226,y:0));r.track.path=q
            r.pos.target=(v-lo)/(hi-lo);if snap {r.pos.snap(r.pos.target)}
        case .toggle:
            r.toggle.isHidden=false;r.toggle.position=CGPoint(x:ctrlX+w-74,y:0)
            r.value.set(v>0.5 ? "On":"Off",.loud,32,align:.right);r.value.position=CGPoint(x:ctrlX+w-92,y:-11)
            r.pos.target=v>0.5 ? 1:0;if snap {r.pos.snap(r.pos.target)}
        case .action(let s):
            r.value.set(s,.loud,32,align:.right);r.value.position=CGPoint(x:ctrlX+w,y:-11)
        }
    }
    private func change(_ dir:Double){
        guard pick<rows.count else {return}
        let r=rows[pick],v=Settings.value(r.item.key)
        var n=v
        switch r.item.control {
        case .choice(let c):n=clamp(v+dir,0,Double(c.count-1))
        case .slider(let lo,let hi,let s,_):n=clamp(((v+dir*s)/s).rounded()*s,lo,hi)
        case .toggle:n=v>0.5 ? 0:1
        case .action:if r.item.key=="calibrate" {isCalibrating=true;calibrating=0};return
        }
        if n==v {r.kick.v=dir*160;return}
        r.kick.v=dir*90;Settings.set(r.item.key,n);sync(r);onSet(r.item.key)
    }
    func go(_ p:Int){
        guard p != page else {return}
        page=(p+Settings.shown.count)%Settings.shown.count
        ty.target=H-222-Double(page)*58;build();onDemo(Settings.shown[page].demo);onTap()
    }
    private func move(_ n:Int){
        guard n != pick,n>=0,n<rows.count else {return}
        pick=n;by.target=rowY(n);describe()
        if isCalibrating {isCalibrating=false}
    }
    func key(_ k:MenuKey){
        switch k {
        case .up:move(pick-1)
        case .down:move(pick+1)
        case .left:change(-1)
        case .right:change(1)
        case .enter:
            if pick<rows.count,case .slider=rows[pick].item.control {return}
            if pick<rows.count,case .choice(let c)=rows[pick].item.control,Int(Settings.value(rows[pick].item.key))==c.count-1 {
                Settings.set(rows[pick].item.key,0);sync(rows[pick]);onTap();return
            }
            change(1)
        case .next:go(page+1)
        case .previous:go(page-1)
        case .back:if isCalibrating {isCalibrating=false} else {onClose()}
        case .save:break
        }
    }
    private func rowAt(_ p:CGPoint)->Int? {
        guard p.x>rowX-24 && p.x<slabW else {return nil}
        return rows.indices.first{abs(p.y-rowY($0))<33}
    }
    func hover(_ p:CGPoint){if !dragging,let r=rowAt(p) {move(r)}}
    func press(_ p:CGPoint){
        guard show.target>0 else {return}
        if p.x<rowX-24 {if let i=names.indices.first(where:{abs(p.y-(H-208-Double($0)*58))<29}) {go(i)};return}
        guard let i=rowAt(p) else {return}
        move(i)
        switch rows[i].item.control {
        case .slider:if p.x>ctrlX-24 {dragging=true;drag(p)}
        case .choice:if p.x>ctrlX-20 {change(p.x<ctrlX+158 ? -1:1)}
        default:change(1)
        }
    }
    func drag(_ p:CGPoint){
        guard dragging,case .slider(let lo,let hi,let s,_)=rows[pick].item.control else {return}
        let v=clamp(((lo+clamp((p.x-ctrlX)/226)*(hi-lo))/s).rounded()*s,lo,hi)
        if abs(v-Settings.value(rows[pick].item.key))>1e-9 {Settings.set(rows[pick].item.key,v);sync(rows[pick]);onTap()}
    }
    func release(){dragging=false}

    private func calibrate(_ dt:Double,_ t:[CGPoint]){
        ring.isHidden = !isCalibrating;ringWord.isHidden = !isCalibrating
        guard isCalibrating else {return}
        let still=t.count==2 && lastTouches.count==2 && zip(t,lastTouches).allSatisfy{hypot($0.x-$1.x,$0.y-$1.y)<0.006}
        calibrating=still ? calibrating+dt/1.1:max(0,calibrating-dt*3)
        let q=CGMutablePath();q.addArc(center:.init(x:bigPad.w/2,y:-78),radius:22,startAngle:.pi/2,endAngle:.pi/2-2*Double.pi*max(0.01,clamp(calibrating)),clockwise:true)
        ring.path=q
        ringWord.set(t.count<2 ? "Rest two fingers":still ? "Hold still":"Settle",.text,20);ringWord.position=CGPoint(x:bigPad.w/2+38,y:-85)
        guard calibrating>=1,t.count==2 else {return}
        let a=padAspect(),up=t.sorted{$0.y>$1.y},dx=(up[0].x-up[1].x)*a,dy=up[0].y-up[1].y
        let angle=atan2(dy,dx)*180/Double.pi,span=hypot(dx,dy)
        Settings.set("cal.angle",angle);Settings.set("cal.span",span)
        saved="Set. Your fingers rest at \(Int(angle))°, \(Int(span*100))% of the pad height apart."
        isCalibrating=false;describe();onTap();bigPad.hit()
    }
    func tick(_ dt:Double){
        show.step(dt)
        if show.target==0 && show.x<0.004 {root.isHidden=true;return}
        slab.position=CGPoint(x:-(slabW+40)*(1-show.x),y:0)
        by.step(dt);ty.step(dt);swap.step(dt)
        brush.position=CGPoint(x:rowX-22,y:by.x-29)
        let bw=slabW-rowX-8;brushPaint.frame=CGRect(x:0,y:0,width:bw,height:58);brushPaint.contentsRect=CGRect(x:0.08,y:0.1,width:bw/1024,height:0.3)
        tab.position=CGPoint(x:-10,y:ty.x-13);tabPaint.frame=CGRect(x:0,y:0,width:252,height:52);tabPaint.contentsRect=CGRect(x:0.5,y:0.1,width:0.24,height:0.28)
        tabMask.path=Mark.roller(252,52)
        for (i,r) in rows.enumerated() {
            let late=clamp(swap.x*1.5-Double(i)*0.10)
            r.layer.position=CGPoint(x:-26*(1-late),y:rowY(i));r.layer.opacity=Float(late)
            r.label.position=CGPoint(x:rowX,y:-8);r.rule.frame=CGRect(x:rowX-22,y:-33.5,width:slabW-rowX-8,height:1.5)
            r.kick.step(dt);r.pos.step(dt)
            r.value.transform=CATransform3DMakeTranslation(r.kick.x,0,0)
            switch r.item.control {
            case .slider:
                let x=ctrlX+226*clamp(r.pos.x)
                let q=CGMutablePath();q.move(to:.init(x:ctrlX,y:0));q.addLine(to:.init(x:max(ctrlX,x-2),y:0));r.done.path=q
                r.wheel.position=CGPoint(x:x,y:0);r.wheel.transform=CATransform3DMakeRotation(-r.pos.x*9,0,0,1)
            case .toggle:r.knob.position=CGPoint(x:22+28*r.pos.x,y:0);r.knob.opacity=Float(0.35+0.65*clamp(r.pos.x))
            default:break
            }
        }
        // Large live pad
        padShow.step(dt)
        let on=clamp(padShow.x*show.x)
        bigPad.root.isHidden=on<0.01;bigPad.root.opacity=Float(on)
        bigPad.root.position=CGPoint(x:slabW+(W-slabW-bigPad.w)/2+60*(1-on),y:H*0.42)
        let t=touches();calibrate(dt,t);lastTouches=t
        bigPad.update(padFeed,dt)
    }
}
