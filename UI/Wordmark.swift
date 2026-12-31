import Cocoa
import QuartzCore

/// SLIP. The foot of the L is a ledge and the I is a deck sliding on it.
/// Letters are 100 units tall. `width` includes the P.
final class Wordmark:CALayer {
    static let width=258.0
    let s=shape(stroke:Ink.orange,26),l=shape(stroke:Ink.orange,26),p=shape(stroke:Ink.orange,26)
    let deck=CALayer(),holder=CALayer()
    private let board=shape(CGPath(roundedRect:.init(x:-13,y:0,width:26,height:86),cornerWidth:13,cornerHeight:13,transform:nil),fill:Ink.tar)
    private let scrape=shape(stroke:Ink.tar,2.2)
    private var time = -1.0,landed=false
    var lean=Spring(-15,hz:1.9,damp:0.30),slide=Spring(0,hz:1.6,damp:0.75)
    var onLand:()->Void={}
    override init(){
        super.init()
        let a=CGMutablePath();a.move(to:.init(x:66,y:87));a.addLine(to:.init(x:31.5,y:87))
        a.addArc(center:.init(x:31.5,y:68.5),radius:18.5,startAngle:.pi/2,endAngle:.pi*1.5,clockwise:false)
        a.addLine(to:.init(x:47.5,y:50))
        a.addArc(center:.init(x:47.5,y:31.5),radius:18.5,startAngle:.pi/2,endAngle:-.pi/2,clockwise:true)
        a.addLine(to:.init(x:11,y:13));s.path=a
        let b=CGMutablePath();b.move(to:.init(x:102,y:100));b.addLine(to:.init(x:102,y:13));b.addLine(to:.init(x:186,y:13));l.path=b
        let c=CGMutablePath();c.move(to:.init(x:211,y:0));c.addLine(to:.init(x:211,y:87));c.addLine(to:.init(x:234,y:87))
        c.addArc(center:.init(x:234,y:68.5),radius:18.5,startAngle:.pi/2,endAngle:-.pi/2,clockwise:true)
        c.addLine(to:.init(x:211,y:50));p.path=c
        for x in [s,l,p] {x.lineCap = .butt;x.lineJoin = .miter;addSublayer(x)}
        // Scratches left in the ledge by the slide.
        let q=CGMutablePath()
        for (x0,x1,y) in [(118.0,150.0,24.2),(124,171,21.5),(133,160,18.4)] {q.move(to:.init(x:x0,y:y));q.addLine(to:.init(x:x1,y:y))}
        scrape.path=q;scrape.opacity=0.75;addSublayer(scrape)
        addSublayer(holder);holder.addSublayer(deck);deck.addSublayer(board)
        for y in [20.0,28,58,66] {for x in [-4.0,4] {
            deck.addSublayer(shape(CGPath(ellipseIn:.init(x:x-1.9,y:y-1.9,width:3.8,height:3.8),transform:nil),fill:Ink.concrete))
        }}
        holder.position=CGPoint(x:141,y:27)
        rest()
    }
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    /// A pale deck for use over dark ground.
    func deckColour(_ c:CGColor,_ bolts:CGColor){
        board.fillColor=c
        for b in deck.sublayers!.dropFirst() {(b as! CAShapeLayer).fillColor=bolts}
    }
    func rest(){
        time = -1;landed=true;deck.opacity=1
        for x in [s,l,p] {x.strokeEnd=1}
        lean.snap(-15);slide.snap(0);scrape.strokeEnd=1;pose(0,0)
    }
    func play(){
        time=0;landed=false
        for x in [s,l,p] {x.strokeEnd=0}
        scrape.strokeEnd=0;deck.opacity=0
    }
    private func pose(_ y:Double,_ roll:Double){
        var t=CATransform3DMakeTranslation(slide.x,y,0)
        t=CATransform3DRotate(t,lean.x*Double.pi/180,0,0,1)
        deck.transform=CATransform3DScale(t,cos(roll),1,1)
    }
    var finished:Bool {time<0 || time>2.5}
    /// Paint S, L and P, then drop the deck in with a flip and let it slide to its lean.
    func tick(_ dt:Double){
        lean.step(dt);slide.step(dt)
        guard time>=0 else {pose(0,0);return}
        time+=dt
        s.strokeEnd=CGFloat(smooth(time/0.42))
        l.strokeEnd=CGFloat(smooth((time-0.24)/0.46))
        p.strokeEnd=CGFloat(smooth((time-0.52)/0.44))
        let t0=0.98,fall=0.44
        if time<t0 {return}
        let q=min(1,(time-t0)/fall)
        deck.opacity=1
        if q<1 {
            lean.snap(24);slide.snap(-15)
            pose((1-q*q)*150,Motion.reduced ? 0:(1-q)*2*Double.pi)
        } else {
            if !landed {
                landed=true;lean.target = -15;lean.v = -90;slide.target=0;onLand()
            }
            scrape.strokeEnd=CGFloat(smooth((time-t0-fall)/0.5))
            pose(0,0)
        }
        if time>3 {time = -1}
    }
    func nudge(_ v:Double){lean.v+=v}
}
