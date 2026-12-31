import Cocoa
import QuartzCore

/// The concrete slab shared by the trick book, progress and board screens.
/// Content is rebuilt into `page` when it changes, so idle screens cost almost nothing.
class Sheet:Screen {
    let root=CALayer(),slab=CALayer(),page=CALayer()
    var onClose:()->Void={},onTap:()->Void={}
    private let faces=(0..<4).map{_ in block(nil,Surface.concrete)},lip=block(Ink.fade(Ink.tar,0.55))
    private let head=TextInk(),keys=TextInk()
    private(set) var W=1440.0,H=880.0,slabW=920.0
    var show=Spring(0,hz:2.2,damp:0.82),turn=Spring(1,hz:3.4,damp:0.85)
    init(_ title:String,_ hint:String){
        root.addSublayer(slab);for f in faces {slab.addSublayer(f)}
        slab.addSublayer(lip);slab.addSublayer(page)
        for t in [head,keys] {t.fillColor=Ink.tar;slab.addSublayer(t)}
        head.set(title,.loud,96);keys.set(hint,.text,15);keys.opacity=0.72
        root.isHidden=true
    }
    var open:Bool {show.target>0}
    func enter(_ on:Bool){
        guard on != open else {return}
        show.target=on ? 1:0
        if on {root.isHidden=false;rebuild()}
    }
    func layout(_ s:CGSize){
        W=s.width;H=s.height;slabW=min(960,W*0.64);root.frame=CGRect(origin:.zero,size:s)
        for (i,l) in faces.enumerated() {
            l.frame=CGRect(x:-60,y:Double(i)*256,width:slabW+60,height:256);Surface.window(l,slabW+60,256,[3,1,4,2][i])
        }
        lip.frame=CGRect(x:slabW,y:0,width:7,height:H)
        head.position=CGPoint(x:48,y:H-122);keys.position=CGPoint(x:58,y:36)
        if open {rebuild()}
    }
    /// Override. Clear and refill `page`.
    func rebuild(){page.sublayers=nil}
    func flip(){turn.snap(0);turn.target=1;rebuild();onTap()}
    func tick(_ dt:Double){
        show.step(dt);turn.step(dt)
        if !open && show.x<0.004 {root.isHidden=true;return}
        slab.position=CGPoint(x:-(slabW+40)*(1-show.x),y:0)
        page.position=CGPoint(x:-18*(1-turn.x),y:0);page.opacity=Float(clamp(turn.x*1.4))
    }
    func key(_ k:MenuKey){if case .back=k {onClose()}}
    func hover(_ p:CGPoint){}
    func press(_ p:CGPoint){}
    func drag(_ p:CGPoint){}
    func release(){}

    // MARK: Drawing helpers
    @discardableResult func text(_ s:String,_ x:Double,_ y:Double,_ face:Face,_ size:Double,align:Align = .left,alpha:Double=1,maxWidth:Double=0,into:CALayer?=nil)->TextInk {
        let t=TextInk();t.fillColor=Ink.fade(Ink.tar,alpha);t.set(s,face,size,align:align,maxWidth:maxWidth)
        t.position=CGPoint(x:x,y:y);(into ?? page).addSublayer(t);return t
    }
    /// Text over as many lines as it needs. Returns the y below the last line.
    @discardableResult func para(_ s:String,_ x:Double,_ y:Double,_ width:Double,_ size:Double=19)->Double {
        var words=s.split(separator:" ").map(String.init),y=y
        while !words.isEmpty {
            var line=[words.removeFirst()]
            while let w=words.first,Glyphs.line((line+[w]).joined(separator:" "),.text,size).width<width {line.append(w);words.removeFirst()}
            text(line.joined(separator:" "),x,y,.text,size);y-=size*1.36
        }
        return y
    }
    /// The painted strip behind a chosen item.
    @discardableResult func paint(_ r:CGRect,ragged:Bool=true)->CALayer {
        let l=block(nil,Surface.paint);l.frame=r
        l.contentsRect=CGRect(x:0.08,y:0.1,width:min(0.9,r.width/1024),height:0.3)
        if ragged {l.mask=shape(Mark.roller(r.width,r.height),fill:Ink.tar)}
        page.addSublayer(l);return l
    }
    /// A progress strip: tar groove, filled with paint.
    func bar(_ x:Double,_ y:Double,_ w:Double,_ v:Double,_ h:Double=10,fill:CGColor=Ink.orange){
        let a=block(Ink.fade(Ink.tar,0.22));a.frame=CGRect(x:x,y:y,width:w,height:h);page.addSublayer(a)
        if v>0.004 {let b=block(fill);b.frame=CGRect(x:x,y:y,width:w*clamp(v),height:h);page.addSublayer(b)}
    }
    func rule(_ x:Double,_ y:Double,_ w:Double){let a=block(Ink.fade(Ink.tar,0.22));a.frame=CGRect(x:x,y:y,width:w,height:1.5);page.addSublayer(a)}
    func number(_ v:String,_ label:String,_ x:Double,_ y:Double,_ size:Double=64){
        text(v,x,y,.loud,size);text(label,x,y-24,.text,16,alpha:0.82)
    }
}
