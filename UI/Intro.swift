import Cocoa
import QuartzCore

/// Startup: paint the name, drop the deck, cut to the plaza, then wait for two resting fingers.
final class Intro {
    let root=CALayer(),mark=Wordmark()
    private let dark=block(Ink.tar),prompt=CALayer(),plate=shape(fill:Ink.fade(Ink.tar,0.72),stroke:Ink.chalk,2.5)
    private let slotF=shape(stroke:Ink.chalk,2.5),slotR=shape(stroke:Ink.chalk,2.5),fillF=shape(fill:Ink.blue,stroke:Ink.tar,3),fillR=shape(fill:Ink.orange,stroke:Ink.tar,3)
    private let line=Loud(),sub=Loud()
    private var W=1512.0,H=900.0,time=0.0,held=0.0,going=false
    private var x=Spring(0,hz:1.7,damp:0.82),y=Spring(0,hz:1.7,damp:0.82),k=Spring(3.3,hz:1.7,damp:0.82)
    private var reveal=Spring(1,hz:2.4,damp:1),ask=Spring(0,hz:2.4,damp:0.7),pf=Spring(0,hz:5,damp:0.5),pr=Spring(0,hz:5,damp:0.5)
    var onStart:()->Void={},onLand:()->Void={}
    var running:Bool {!going}
    init(){
        root.addSublayer(dark);root.addSublayer(prompt);root.addSublayer(mark)
        prompt.addSublayer(plate)
        for l in [slotF,slotR,fillF,fillR] {prompt.addSublayer(l)}
        prompt.addSublayer(line);prompt.addSublayer(sub)
        let dot=CGPath(ellipseIn:.init(x:-15,y:-15,width:30,height:30),transform:nil)
        for l in [slotF,slotR,fillF,fillR] {l.path=dot}
        for l in [slotF,slotR] {l.lineDashPattern=[3,6]}
        plate.path=CGPath(roundedRect:.init(x:-88,y:-55,width:176,height:110),cornerWidth:8,cornerHeight:8,transform:nil)
        for (a,b) in [(slotF,fillF),(slotR,fillR)] {let p=a===slotF ? CGPoint(x:-18,y:22):CGPoint(x:18,y:-22);a.position=p;b.position=p}
        line.set("Rest two fingers to start",.loud,50,align:.centre);line.position=CGPoint(x:0,y:-116)
        sub.set("or press any key",.text,17,align:.centre);sub.position=CGPoint(x:0,y:-146)
        mark.deckColour(Ink.chalk,Ink.tar)
        mark.onLand={[unowned self] in
            self.reveal.target=0;self.mark.deckColour(Ink.tar,Ink.chalk);self.onLand()
        }
        mark.play()
    }
    func layout(_ s:CGSize){
        W=s.width;H=s.height;dark.frame=CGRect(x:0,y:0,width:W,height:H)
        prompt.position=CGPoint(x:W/2,y:H*0.315)
        place();x.snap(x.target);y.snap(y.target);k.snap(k.target)
    }
    private func place(){
        if going {k.target=0.56;x.target=48;y.target=H-48-100*0.56}
        else {k.target=min(3.3,W*0.60/Wordmark.width);x.target=W/2-Wordmark.width*k.target/2;y.target=H*0.50}
    }
    func skip(){if mark.finished || time>1.6 {go()} else {mark.rest();mark.onLand()}}
    func go(){
        guard !going else {return}
        going=true;ask.target=0;place();mark.nudge(-240);mark.deckColour(Ink.chalk,Ink.tar);onStart()
    }
    /// Hides the corner wordmark during play.
    func present(_ on:Bool){mark.opacity=on ? 1:0}
    func tick(_ dt:Double,_ touches:[CGPoint]){
        time+=dt
        mark.tick(dt)
        for q in [\Intro.x,\Intro.y,\Intro.k,\Intro.reveal,\Intro.ask,\Intro.pf,\Intro.pr] as [ReferenceWritableKeyPath<Intro,Spring>] {self[keyPath:q].step(dt)}
        mark.position=CGPoint(x:x.x,y:y.x);mark.transform=CATransform3DMakeScale(k.x,k.x,1)
        dark.opacity=Float(clamp(reveal.x));dark.isHidden=reveal.x<0.005
        if !going && time>2.0 {ask.target=1}
        prompt.isHidden=ask.x<0.01;prompt.opacity=Float(clamp(ask.x))
        prompt.transform=CATransform3DMakeTranslation(0,-26*(1-ask.x),0)
        guard !going else {return}
        pf.target=touches.count>0 ? 1:0;pr.target=touches.count>1 ? 1:0
        let idle=1+0.07*sin(time*3.4)
        fillF.transform=CATransform3DMakeScale(max(0.001,pf.x),max(0.001,pf.x),1);fillR.transform=CATransform3DMakeScale(max(0.001,pr.x),max(0.001,pr.x),1)
        for s in [slotF,slotR] {s.transform=CATransform3DMakeScale(idle,idle,1)}
        held=touches.count==2 && time>1.6 ? held+dt:0
        if held>0.42 {go()}
    }
}
