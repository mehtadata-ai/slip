import Cocoa
import QuartzCore

struct KerbItem {
    let id:String,title:String,line:String
    var detail=""
    var wet=false          // not built yet: half painted, with a sign
}

/// A row of kerb stones. The selected one is painted and rises; a board grinds along the top to reach it.
/// Used for the main menu, pause and results.
final class KerbMenu:Screen {
    private final class Stone {
        let item:KerbItem,layer=CALayer(),face=block(nil,Surface.concrete),top=block(nil,Surface.concrete),paint=block(nil,Surface.paint)
        let topPaint=block(nil,Surface.paint),wax=block(nil,Surface.wax),mask=shape(fill:Ink.tar),label=TextInk(),shade=block(Ink.fade(Ink.tar,0.28)),paintBox=CALayer()
        var grow=Spring(0,hz:3.6,damp:0.62),lift=Spring(0,hz:4.2,damp:0.42),roll=Spring(0,hz:3,damp:0.95)
        var narrow=0.0,wide=0.0,wear=0.0,x=0.0,w=0.0,seed:Int
        init(_ i:KerbItem,_ n:Int,_ worn:Double){
            item=i;seed=n+1;wear=worn
            label.fillColor=Ink.tar;label.set(i.title,.loud,KerbMenu.big)
            wide=label.width+64;narrow=label.width*KerbMenu.small/KerbMenu.big+46
            for l in [face,top,paintBox,wax,shade,label] {layer.addSublayer(l)}
            paintBox.addSublayer(paint);paintBox.addSublayer(topPaint);paintBox.mask=mask
        }
    }
    static let big=122.0,small=60.0
    let root=CALayer()
    var onChoose:(String)->Void={_ in},onMove:(String)->Void={_ in},onLand:()->Void={},onUp:()->Void={}
    private let kerb=CALayer(),road=block(nil,Surface.asphalt),gutterBox=CALayer(),board=SideBoard(),plate=CALayer()
    private let plateBack=shape(fill:Ink.tar),plateLine=TextInk(),plateDetail=TextInk(),hint=TextInk()
    private let endLeft=block(nil,Surface.concrete),endRight=block(nil,Surface.concrete),endLeftTop=block(nil,Surface.concrete),endRightTop=block(nil,Surface.concrete)
    private var stones=[Stone](),gutter=[(item:KerbItem,label:TextInk,mark:CAShapeLayer,draw:Spring,x:Double)]()
    private(set) var pick=0,low = -1              // low >= 0 means the gutter row has focus
    private var W=1512.0,H=900.0,scroll=Spring(0,hz:2.6,damp:0.85),show=Spring(0,hz:2.3,damp:0.78)
    private var bx=Spring(0,hz:3.1,damp:0.72),by=0.0,vy=0.0,flip=0.0,flipTo=0.0,air=false,first=true
    private var plateKick=Spring(1,hz:4,damp:0.55),shake=Spring(0,hz:9,damp:0.18),sparks=[(CAShapeLayer,CGPoint,CGPoint,Double)]()
    private let wearKey="ui.wear"
    private var time=0.0

    init(_ items:[KerbItem],gutter low:[KerbItem]=[],hint h:String=""){
        root.addSublayer(kerb);kerb.addSublayer(road)
        for l in [endLeft,endRight,endLeftTop,endRightTop] {kerb.addSublayer(l)}
        let worn=UserDefaults.standard.dictionary(forKey:wearKey) as? [String:Double] ?? [:]
        for (n,i) in items.enumerated() {
            let s=Stone(i,n,worn[i.id] ?? 0);stones.append(s);kerb.addSublayer(s.layer)
        }
        kerb.addSublayer(gutterBox)
        for i in low {
            let t=TextInk(i.title,.wide,20,Ink.chalk),m=shape(stroke:Ink.orange,4)
            gutterBox.addSublayer(m);gutterBox.addSublayer(t)
            gutter.append((i,t,m,Spring(0,hz:3,damp:1),0))
        }
        hint.fillColor=Ink.fade(Ink.chalk,0.72);hint.set(h,.text,15,align:.right);gutterBox.addSublayer(hint)
        kerb.addSublayer(board);kerb.addSublayer(plate)
        for l in [plateBack,plateLine,plateDetail] {plate.addSublayer(l)}
        plateLine.fillColor=Ink.chalk;plateDetail.fillColor=Ink.fade(Ink.chalk,0.78)
        root.isHidden=true
    }
    var current:KerbItem {low>=0 ? gutter[low].item:stones[pick].item}
    func enter(_ on:Bool){
        show.target=on ? 1:0
        if on {root.isHidden=false;first=true;describe()}
    }
    /// Rename a gutter entry, such as one that shows a current value.
    func retitle(_ id:String,_ s:String){
        guard let i=gutter.firstIndex(where:{$0.item.id==id}) else {return}
        gutter[i].label.set(s,.wide,20);layout(CGSize(width:W,height:H))
    }
    func detail(_ id:String,_ s:String){details[id]=s;describe()}
    private var details=[String:String]()
    func layout(_ s:CGSize){
        W=s.width;H=s.height;root.frame=CGRect(origin:.zero,size:s)
        var x=60.0
        for i in gutter.indices {gutter[i].x=x;gutter[i].label.position=CGPoint(x:x,y:33);x+=gutter[i].label.width+52
            gutter[i].mark.path=Mark.loop(CGRect(x:gutter[i].x-19,y:19,width:gutter[i].label.width+38,height:43))
        }
        hint.position=CGPoint(x:W-56,y:35)
    }
    private func describe(){
        let i=current,d=details[i.id] ?? i.detail
        plateLine.set(i.wet ? "WET PAINT":i.line,i.wet ? .wide:.text,i.wet ? 19:22)
        plateLine.fillColor=i.wet ? Ink.yellow:Ink.chalk
        plateDetail.set(i.wet ? i.line:d,.text,16)
        let w=max(plateLine.width,plateDetail.width)+40,tall=plateDetail.width>1 ? 72.0:46.0
        plateBack.path=CGPath(rect:.init(x:0,y:0,width:w,height:tall),transform:nil)
        plateLine.position=CGPoint(x:20,y:tall-31);plateDetail.position=CGPoint(x:20,y:17)
        plateKick.v=2.4
    }
    private func select(_ n:Int,flipped:Bool){
        guard n != pick || low>=0 else {return}
        low = -1
        let dir=n>pick ? 1.0:-1.0
        pick=n
        if flipped && !Motion.reduced && !air {vy=640;air=true;flip=0;flipTo=dir*2*Double.pi}
        describe();onMove(stones[n].item.id)
    }
    private func selectLow(_ n:Int){
        guard n != low else {return}
        low=n;describe();onMove(gutter[n].item.id)
    }
    func key(_ k:MenuKey){
        switch k {
        case .left:low>=0 ? selectLow(max(0,low-1)):select(max(0,pick-1),flipped:true)
        case .right:low>=0 ? selectLow(min(gutter.count-1,low+1)):select(min(stones.count-1,pick+1),flipped:true)
        case .down:if low<0 && !gutter.isEmpty {selectLow(0)}
        case .up:if low>=0 {low = -1;describe();onMove(stones[pick].item.id)} else {onUp()}
        case .next:
            if low>=0 {if low+1<gutter.count {selectLow(low+1)} else {select(0,flipped:false)}}
            else if pick+1<stones.count {select(pick+1,flipped:true)} else if !gutter.isEmpty {selectLow(0)}
        case .previous:
            if low>0 {selectLow(low-1)} else if low==0 {select(stones.count-1,flipped:false)}
            else if pick>0 {select(pick-1,flipped:true)}
        case .enter:choose()
        case .back:onChoose("back")
        case .save:break
        }
    }
    private func choose(){
        if current.wet {shake.v=170;plateKick.v=5;onLand();return}
        if low<0 {
            let s=stones[pick];s.lift.v = -260;s.wear=min(1,s.wear+0.12)
            var worn=[String:Double]();for s in stones {worn[s.item.id]=s.wear}
            let old=UserDefaults.standard.dictionary(forKey:wearKey) as? [String:Double] ?? [:]
            UserDefaults.standard.set(old.merging(worn){$1},forKey:wearKey)
        }
        onChoose(current.id)
    }
    private func hit(_ p:CGPoint)->(Int,Bool)? {
        if p.y<78 {
            for (i,g) in gutter.enumerated() where p.x>g.x-24 && p.x<g.x+g.label.width+24 {return (i,true)}
            return nil
        }
        guard p.y<330 else {return nil}
        for (i,s) in stones.enumerated() where p.x>s.x+scroll.x && p.x<s.x+s.w+scroll.x {return (i,false)}
        return nil
    }
    func hover(_ p:CGPoint){
        guard show.target>0,let (i,isLow)=hit(p) else {return}
        if isLow {selectLow(i)} else {select(i,flipped:false)}
    }
    func press(_ p:CGPoint){
        guard show.target>0,let (i,isLow)=hit(p) else {return}
        if isLow {selectLow(i)} else {select(i,flipped:false)}
        choose()
    }
    private func spark(_ p:CGPoint,_ dir:Double){
        guard !Motion.reduced,sparks.count<14 else {return}
        let q=CGMutablePath();q.move(to:.zero);q.addLine(to:.init(x:-7*dir,y:3))
        let l=shape(q,stroke:[Ink.yellow,Ink.chalk,Ink.orange][sparks.count%3],2.4)
        kerb.addSublayer(l)
        sparks.append((l,p,CGPoint(x:-dir*Double.random(in:60...260),y:Double.random(in:40...230)),0.36))
    }
    func tick(_ dt:Double){
        time+=dt
        show.step(dt)
        if show.target==0 && show.x<0.004 {root.isHidden=true;return}
        let base=84.0
        shake.step(dt)
        kerb.position=CGPoint(x:0,y:-370*(1-show.x))
        // Stones
        let start=58.0
        var x=start
        for (i,s) in stones.enumerated() {
            let on=i==pick
            s.grow.target=on ? 1:0;s.lift.target=on ? 1:0
            s.roll.target=on ? (low>=0 ? 0.0:s.item.wet ? 0.52:1):0
            s.grow.step(dt);s.lift.step(dt);s.roll.step(dt)
            let g=s.grow.x
            s.x=x;s.w=mix(s.narrow,s.wide,g)
            let h=mix(118,158,g)+s.lift.x*8,w=s.w-4,top=mix(20,26,g)
            s.layer.position=CGPoint(x:x+scroll.x+(on ? shake.x:0),y:base)
            s.face.frame=CGRect(x:0,y:0,width:w,height:h);Surface.window(s.face,w,h,s.seed)
            s.top.frame=CGRect(x:0,y:h,width:w,height:top);Surface.window(s.top,w,top,s.seed+5)
            s.shade.frame=CGRect(x:0,y:h-2,width:w,height:2.5)
            s.top.opacity=1
            s.paintBox.frame=CGRect(x:0,y:0,width:w,height:h+top)
            s.paint.frame=CGRect(x:0,y:0,width:w,height:h);Surface.window(s.paint,w,h,s.seed+2)
            s.topPaint.frame=CGRect(x:0,y:h,width:w,height:top);s.topPaint.contentsRect=CGRect(x:0.1,y:0.5,width:min(0.9,w/1024),height:0.1)
            s.paintBox.isHidden=s.roll.x<0.01
            if !s.paintBox.isHidden {s.mask.path=Mark.roller((w+34)*clamp(s.roll.x,0,1.05),h+top)}
            s.wax.frame=CGRect(x:0,y:h-6,width:w,height:top+6);s.wax.opacity=Float(0.25+0.75*s.wear);s.wax.contentsRect=CGRect(x:Double(s.seed)*0.07,y:0,width:min(0.5,w/1024),height:1)
            let k=mix(KerbMenu.small/KerbMenu.big,1,g)
            s.label.transform=CATransform3DMakeScale(k,k,1)
            s.label.position=CGPoint(x:mix(21,30,g),y:mix(37,36,g))
            s.label.opacity=Float(mix(0.82,1,g))
            x+=s.w
        }
        // Keep the painted stone comfortably on screen, with a neighbour visible on each side.
        let p=stones[pick],mid=p.x+p.w/2,total=x+58
        scroll.target=total<=W ? 0:min(0,max(W-total,W*0.46-mid));scroll.step(dt)
        let h0=118.0
        endLeft.frame=CGRect(x:-600,y:base,width:596+start+scroll.x,height:h0);Surface.window(endLeft,600,h0,12)
        endLeftTop.frame=CGRect(x:-600,y:base+h0,width:596+start+scroll.x,height:20);Surface.window(endLeftTop,600,20,13)
        let ex=x+scroll.x
        endRight.frame=CGRect(x:ex,y:base,width:max(0,W-ex+10),height:h0);Surface.window(endRight,max(10,W-ex),h0,14)
        endRightTop.frame=CGRect(x:ex,y:base+h0,width:max(0,W-ex+10),height:20);Surface.window(endRightTop,max(10,W-ex),20,15)
        road.frame=CGRect(x:-10,y:-60,width:W+20,height:base+60)
        // The board rides the kerb.
        let height=mix(118,158,p.grow.x)+p.lift.x*8+mix(20,26,p.grow.x)*0.55
        bx.target=p.x+p.w-96+scroll.x
        if first {bx.snap(bx.target-420);first=false}
        bx.step(dt)
        if air {
            vy-=2700*dt;by+=vy*dt
            let left=abs(vy)/640
            flip=vy>0 ? flipTo*0.5*(1-left):flipTo*(0.5+0.5*min(1,left))
            if by<=0 && vy<0 {by=0;vy=0;air=false;flip=0;p.lift.v -= 9;onLand()}
        }
        board.position=CGPoint(x:bx.x,y:base+height+by)
        board.pose(tilt:clamp(bx.v*0.00022,-0.24,0.24)+(air ? vy*0.00032:0),roll:flip)
        if !air && abs(bx.v)>420 {spark(CGPoint(x:bx.x-(bx.v>0 ? 30:-30),y:base+height+3),bx.v>0 ? 1:-1)}
        for i in sparks.indices {
            sparks[i].3-=dt;sparks[i].2.y-=900*dt
            sparks[i].1.x+=sparks[i].2.x*dt;sparks[i].1.y+=sparks[i].2.y*dt
            sparks[i].0.position=sparks[i].1;sparks[i].0.opacity=Float(clamp(sparks[i].3*5))
            if sparks[i].3<=0 {sparks[i].0.removeFromSuperlayer()}
        }
        sparks.removeAll{$0.3<=0}
        // Sign plate, slapped on the stone it describes.
        plateKick.target=1;plateKick.step(dt)
        let px=low>=0 ? gutter[low].x:p.x+scroll.x+2
        plate.position=CGPoint(x:max(40,px),y:low>=0 ? base+height+62:base+height+62)
        plate.transform=CATransform3DRotate(CATransform3DMakeScale(plateKick.x,plateKick.x,1),-0.018+shake.x*0.002,0,0,1)
        for i in gutter.indices {
            gutter[i].draw.target=i==low ? 1:0;gutter[i].draw.step(dt)
            gutter[i].mark.strokeEnd=CGFloat(clamp(gutter[i].draw.x));gutter[i].mark.isHidden=gutter[i].draw.x<0.02
        }
    }
}
