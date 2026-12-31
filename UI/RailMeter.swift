import Cocoa
import QuartzCore

/// The run-up to a rail. It sits exactly where the balance beam appears, so your eyes never move.
/// Bracket: how far off centre still locks on. Deck: where you'll meet the rail, turned to your real approach angle.
final class RailMeter {
    let root=CALayer()
    private let baseBack=shape(stroke:Ink.tar,12),base=shape(stroke:Ink.fade(Ink.chalk,0.5),3)
    private let gateBack=shape(stroke:Ink.tar,14),gate=shape(stroke:Ink.chalk,6),closeBack=shape(stroke:Ink.tar,12),close=shape(stroke:Ink.chalk,5)
    private let deck=deckMark(1.25),kind=Loud(),word=Loud()
    private var show=Spring(0,hz:4.5,damp:0.75),x=Spring(0,hz:6,damp:0.85),kick=Spring(1,hz:6,damp:0.4)
    private var shown:RailGuide?,said="",hold=0.0,slide=false
    private static let metre=104.0
    init(){
        for l in [baseBack,base,gateBack,gate,closeBack,close,deck,kind,word] as [CALayer] {root.addSublayer(l)}
        let p=CGMutablePath();p.move(to:.init(x:-150,y:0));p.addLine(to:.init(x:150,y:0));baseBack.path=p;base.path=p
        root.isHidden=true
    }
    /// True on the frame the window to pop opens.
    @discardableResult func update(_ g:RailGuide?,_ dt:Double)->Bool {
        var opened=false
        let live=g != nil && g!.close
        show.target=live ? 1:0;show.step(dt)
        let k=clamp(show.x);root.isHidden=k<0.01;root.opacity=Float(k)
        kick.target=1;kick.step(dt)
        if let g=g,live {
            if shown==nil {x.snap(g.offset);hold=0}
            opened=g.call == .now && shown?.call != .now
            if opened {kick.v=7}
            hold-=dt
            // Steering words settle for a moment. Pop and contact words never wait.
            if shown==nil || hold<=0 || [.now,.on,.off,.flip,.late].contains(g.call) || shown?.airborne != g.airborne {
                if g.call != shown?.call {hold=0.18}
                shown=g
            } else {let c=shown!.call;shown=g;shown!.call=c}
        } else if k<0.01 {shown=nil}
        guard let s=shown else {return opened}
        let M=RailMeter.metre,now=s.call == .now,half=s.half*M
        x.target=clamp(s.offset,-1.4,1.4);x.step(dt)
        deck.position=CGPoint(x:x.x*M,y:-3);deck.transform=CATransform3DMakeRotation(-s.angle,0,0,1)
        let p=CGMutablePath()
        for d in [-1.0,1.0] {p.move(to:.init(x:d*(half+18-9),y:25));p.addLine(to:.init(x:d*(half+18),y:25));p.addLine(to:.init(x:d*(half+18),y:-25));p.addLine(to:.init(x:d*(half+18-9),y:-25))}
        gateBack.path=p;gate.path=p
        let good=[.wait,.now,.on].contains(s.call)
        gate.strokeColor=now || s.call == .on ? Ink.yellow:good ? Ink.chalk:Ink.fade(Ink.chalk,0.55)
        gate.lineWidth=now ? 9:6
        // Two arrowheads close on the bracket as the moment to pop arrives.
        let q=CGMutablePath(),wait=s.call == .wait || now
        if wait {
            let d=half+38+min(100,s.popIn*20)
            for z in [-1.0,1.0] {q.move(to:.init(x:z*(d+11),y:11));q.addLine(to:.init(x:z*d,y:0));q.addLine(to:.init(x:z*(d+11),y:-11))}
        }
        closeBack.path=wait ? q:nil;close.path=wait ? q:nil;close.strokeColor=now ? Ink.yellow:Ink.chalk
        slide=s.slide
        kind.set(slide ? "BOARDSLIDE":"50-50",.loud,30,align:.centre);kind.position=CGPoint(x:0,y:44)
        kind.opacity=s.call == .late || s.call == .flip ? 0.45:1
        let text:String,hot:Bool
        switch s.call {
        case .now:text="POP";hot=true
        case .wait:text=String(format:"Pop in %.0f m",max(1,s.popIn));hot=false
        case .left:text="Steer left";hot=false
        case .right:text="Steer right";hot=false
        case .late:text="Too close to pop";hot=false
        case .on:text="ON LINE";hot=true
        case .flip:text="No flips onto rails";hot=false
        case .off:text=abs(s.offset)>s.half ? (s.offset>0 ? "Wide right":"Wide left"):s.over<0 ? "Short of the rail":s.over>0 ? "Past the rail":s.offset>0 ? "Wide right":"Wide left";hot=false
        case .far:text="";hot=false
        }
        word.colour=hot ? Ink.yellow:Ink.chalk
        word.set(text,hot ? .wide:.loud,hot ? 24:28,align:.centre);word.position=CGPoint(x:0,y:-62)
        root.transform=CATransform3DMakeScale((0.85+0.15*show.x)*(now ? kick.x:1),(0.85+0.15*show.x)*(now ? kick.x:1),1)
        return opened
    }
}
