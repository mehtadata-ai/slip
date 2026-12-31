import Cocoa
import QuartzCore

/// What the interface knows about each free-roam park: its name, its jobs, and what has been done there.
/// Shapes and positions always come from `Arena`.
enum Parks {
    static let names=["Tideworks Quay","The Slipway","Cold Store","Ninth & Canal"]
    static let lines=["Low ledges, a long centre rail and a second one set at an angle.","A launch down the middle, then a diagonal way home.","Low rails in pairs, with plywood launches facing each other.","Offset ledges and diagonal rails between the blocks."]
    static let all=(0..<4).map{Arena($0)}
    struct Job {let id:String,title:String,line:String,have:Double,want:Double;var done:Bool {have>=want}}

    /// The game keeps wheels under its own key. Read them there so there is only one record.
    static func wheels(_ id:Int)->Set<Int> {Set((UserDefaults.standard.array(forKey:"wheels.\(id)") as? [Int]) ?? [])}

    static func jobs(_ id:Int)->[Job] {
        let p=Logbook.shared.park(id)
        func g(_ i:Int)->Double {p.grind[i] ?? 0}
        func s(_ i:Int)->Double {p.slide[i] ?? 0}
        func j(_ k:String,_ t:String,_ l:String,_ h:Double,_ w:Double)->Job {Job(id:k,title:t,line:l,have:h,want:w)}
        func flag(_ k:String)->Double {p.marks.contains(k) ? 1:0}
        let line=Double(p.bestLine)
        switch id {
        case 0:return [
            j("pier","END OF THE PIER","Grind the centre rail for 9 metres",g(1),9),
            j("double","BOTH LEDGES","Clear both low ledges in one line",flag("double"),1),
            j("tide","CROSS TIDE","Boardslide the west rail for 3 metres",s(6),3),
            j("deck","DECKHAND","Pop out of a rail and land it, 3 times",Double(p.popOuts),3),
            j("bank","HIGH WATER","Bank 2,500 in one line",line,2500)]
        case 1:return [
            j("launch","ALL THREE LAUNCHES","Use every ramp in one run",flag("launch"),1),
            j("slip","FULL SLIP","Grind the centre rail for 8 metres",g(1),8),
            j("side","SIDE LAUNCH","Boardslide the east rail for 3 metres",s(5),3),
            j("chain","KEEP IT ROLLING","Land 5 tricks in one line",Double(p.longest),5),
            j("bank","FULL STEAM","Bank 3,000 in one line",line,3000)]
        case 2:return [
            j("pair","THE PAIR","Lock onto both front rails in one run",flag("pair"),1),
            j("cold","HOLD IT COLD","Grind the first rail for 6 metres",g(0),6),
            j("back","BACK WALL","Boardslide the west rail for 4 metres",s(6),4),
            j("out","EARLY EXIT","Pop out of a rail and land it, 5 times",Double(p.popOuts),5),
            j("bank","COLD CASH","Bank 3,000 in one line",line,3000)]
        default:return [
            j("cross","CROSSTOWN","Lock onto both rails in one run",flag("cross"),1),
            j("long","THE LONG BLOCK","Grind the north rail for 9 metres",g(5),9),
            j("jay","JAYWALK","Boardslide the diagonal rail for 3 metres",s(2),3),
            j("kerb","KERB TO KERB","Clear all three ledges in one run",flag("kerb"),1),
            j("bank","RUSH HOUR","Bank 3,500 in one line",line,3500)]
        }
    }
    struct Tally {var wheels=0,ridden=0,features=0,jobs=0,total=0,done=0;var share:Double {total>0 ? Double(done)/Double(total):0}}
    /// Wheels, obstacles ridden and challenges each count one towards a park.
    static func tally(_ id:Int)->Tally {
        let n=all[id].features.count,w=wheels(id).count,r=Logbook.shared.park(id).hits.count,j=jobs(id),d=j.filter{$0.done}.count
        return Tally(wheels:w,ridden:min(n,r),features:n,jobs:d,total:3+n+j.count,done:w+min(n,r)+d)
    }
}

/// A park from above, drawn to scale from the shapes the physics uses. Origin is the park centre, north is up.
/// Painted obstacles are ones you've ridden.
final class ArenaPlan {
    let root=CALayer()
    private(set) var scale=6.0,id = -1
    private var parts=[(CAShapeLayer,CGColor,Double)](),marks=[CAShapeLayer]()
    private var lit = -2
    static let ring:CGPath={let p=CGMutablePath();p.addEllipse(in:.init(x:-7,y:-7,width:14,height:14));p.addEllipse(in:.init(x:-1.6,y:-1.6,width:3.2,height:3.2));return p}()
    func draw(_ a:Arena,scale k:Double,ridden:Set<Int>=[],wheels:Set<Int>=[],ground:Bool=true){
        id=a.id;scale=k;root.sublayers=nil;parts=[];marks=[];lit = -2
        let R=Arena.radius*k
        if ground {
            let disc=block(nil,Surface.asphalt);disc.frame=CGRect(x:-R,y:-R,width:2*R,height:2*R);disc.cornerRadius=CGFloat(R);disc.masksToBounds=true;root.addSublayer(disc)
        }
        root.addSublayer(shape(CGPath(ellipseIn:.init(x:-R,y:-R,width:2*R,height:2*R),transform:nil),stroke:Ink.chalk,ground ? 3:2.2))
        let w=max(1.6,k*0.36)
        for (i,f) in a.features.enumerated() {
            let c=ridden.contains(i) ? Ink.orange:Ink.chalk,L=f.length*k,B=f.width*k
            var t=CGAffineTransform(translationX:f.x*k,y:f.z*k).rotated(by:-f.angle)
            func add(_ p:CGPath,fill:CGColor?,_ width:Double){
                let s=shape(p.copy(using:&t),fill:fill,stroke:c,width);root.addSublayer(s);parts.append((s,c,width))
            }
            let box=CGPath(rect:.init(x:-B/2,y:-L/2,width:B,height:L),transform:nil)
            switch f.kind {
            case .ramp:
                // The arrow points up the slope.
                add(box,fill:Ink.fade(c,0.16),w*0.8)
                root.addSublayer(shape(Mark.arrow(.init(x:0,y:-L*0.28),.init(x:0,y:L*0.30),head:max(4,L*0.22)).copy(using:&t),stroke:c,w*0.9))
                let lip=CGMutablePath();lip.move(to:.init(x:-B/2,y:L/2));lip.addLine(to:.init(x:B/2,y:L/2));root.addSublayer(shape(lip.copy(using:&t),stroke:c,w*1.7))
            case .deck:add(box,fill:Ink.fade(c,0.52),w*0.6)
            case .block:
                let p=CGMutablePath();p.move(to:.init(x:-B/2,y:0));p.addLine(to:.init(x:B/2,y:0));add(p,fill:nil,w*2)
            case .rail:
                let p=CGMutablePath();p.move(to:.init(x:0,y:-L/2));p.addLine(to:.init(x:0,y:L/2))
                for e in [-L/2,L/2] {p.move(to:.init(x:-w*1.5,y:e));p.addLine(to:.init(x:w*1.5,y:e))}
                add(p,fill:nil,w)
            }
        }
        for (i,p) in a.secrets.enumerated() {
            let m=shape(ArenaPlan.ring,stroke:Ink.pink,3.2);m.position=CGPoint(x:p.x*k,y:p.y*k);m.isHidden = !wheels.contains(i)
            root.addSublayer(m);marks.append(m)
        }
    }
    func found(_ s:Set<Int>){for (i,m) in marks.enumerated() {m.isHidden = !s.contains(i)}}
    /// The rail you're lined up with turns yellow. Rails follow the feature order, so indices match.
    func light(_ i:Int){
        guard i != lit else {return}
        lit=i;for (n,p) in parts.enumerated() {p.0.strokeColor=n==i ? Ink.yellow:p.1;p.0.lineWidth=CGFloat(n==i ? p.2*1.7:p.2)}
    }
    func rider(_ x:Double,_ z:Double)->CGPoint {CGPoint(x:x*scale,y:z*scale)}
}

/// A deck seen from above, nose up. Marks the player on every map.
func deckMark(_ k:Double=1)->CALayer {
    let l=CALayer(),p=CGMutablePath();p.addRoundedRect(in:.init(x:-5.5*k,y:-14*k,width:11*k,height:28*k),cornerWidth:5.4*k,cornerHeight:5.4*k)
    l.addSublayer(shape(p,fill:Ink.hex(0xE8C08C),stroke:Ink.tar,3.4*k))
    let n=CGMutablePath();n.move(to:.init(x:-5*k,y:18*k));n.addLine(to:.init(x:0,y:24*k));n.addLine(to:.init(x:5*k,y:18*k))
    l.addSublayer(shape(n,stroke:Ink.tar,6.5*k));l.addSublayer(shape(n,stroke:Ink.chalk,3*k));return l
}

/// The gameplay map. In rotating mode, up is always the way the board is rolling.
final class Minimap {
    enum Turn:Int {case rotating,fixed,off}
    let root=CALayer()
    private let clip=CALayer(),world=CALayer(),plan=ArenaPlan(),me=deckMark(0.8),hint=shape(stroke:Ink.pink,3),rim=shape(stroke:Ink.chalk,2.4),north=TextInk("N",.wide,12,Ink.chalk,align:.centre)
    private var R=88.0,drawn="",clock=0.0,ridden=Set<Int>()
    var turn=Turn.rotating,whole=false,hints=true
    init(){
        let back=block(Ink.fade(Ink.tar,0.82));back.name="back"
        clip.addSublayer(back);clip.addSublayer(world);clip.masksToBounds=true;world.addSublayer(plan.root);world.addSublayer(hint)
        for l in [clip,rim,me,north] as [CALayer] {root.addSublayer(l)}
        root.isHidden=true
    }
    var size:Double {2*R}
    func layout(_ r:Double){
        R=r;clip.frame=CGRect(x:-R,y:-R,width:2*R,height:2*R);clip.cornerRadius=CGFloat(R)
        clip.sublayers?.first?.frame=clip.bounds;rim.path=CGPath(ellipseIn:.init(x:-R,y:-R,width:2*R,height:2*R),transform:nil);drawn=""
    }
    func update(_ m:HUDFrame.Map?,target:Int?,_ dt:Double){
        guard let m=m,turn != .off else {root.isHidden=true;return}
        root.isHidden=false;clock+=dt
        let near=whole ? Arena.radius*1.03:17.0,k=R/near
        let hits=Logbook.shared.park(m.arena.id).hits,id="\(m.arena.id)|\(k)|\(hits.count)"
        if id != drawn {drawn=id;ridden=hits;plan.draw(m.arena,scale:k,ridden:hits,wheels:m.found,ground:false)}
        plan.found(m.found);plan.light(target ?? -1)
        let spin=turn == .rotating ? m.bearing:0
        // The rider sits low in the disc when the map turns, so more of what's ahead is visible.
        let seat=whole ? CGPoint.zero:CGPoint(x:0,y:turn == .rotating ? -R*0.34:0)
        let p=plan.rider(m.x,m.z)
        var t=CATransform3DMakeRotation(spin,0,0,1)
        if whole {world.position=CGPoint(x:R,y:R)}
        else {world.position=CGPoint(x:R+seat.x,y:R+seat.y);t=CATransform3DTranslate(t,-p.x,-p.y,0)}
        world.transform=t
        let q=whole ? CGPoint(x:p.x*cos(spin)-p.y*sin(spin),y:p.x*sin(spin)+p.y*cos(spin)):seat
        me.position=q;me.transform=CATransform3DMakeRotation(spin-m.bearing,0,0,1)
        north.position=CGPoint(x:-sin(spin)*(R-11),y:cos(spin)*(R-11)-4.5)
        // A pink pulse once an unfound wheel is close. It gives the area, not the spot.
        hint.isHidden=true
        if hints,let w=m.arena.secrets.indices.filter({!m.found.contains($0)}).map({($0,hypot(m.arena.secrets[$0].x-m.x,m.arena.secrets[$0].y-m.z))}).min(by:{$0.1<$1.1}),w.1<11 {
            let c=plan.rider(m.arena.secrets[w.0].x,m.arena.secrets[w.0].y),beat=(clock*0.9).truncatingRemainder(dividingBy:1),r=k*(1.2+2.6*beat)
            hint.isHidden=false;hint.position=c;hint.path=CGPath(ellipseIn:.init(x:-r,y:-r,width:2*r,height:2*r),transform:nil);hint.opacity=Float(1-beat)
        }
    }
}

/// Completion and challenges for one park, as die-cut text over the live view. Used on park select and pause.
final class ParkCard {
    let root=CALayer()
    private(set) var tall=0.0
    func draw(_ id:Int,width:Double){
        root.sublayers=nil
        let t=Parks.tally(id),got=Parks.wheels(id),p=Logbook.shared.park(id)
        var y=0.0
        @discardableResult func put(_ s:String,_ f:Face,_ k:Double,_ x:Double,_ y:Double,_ c:CGColor=Ink.chalk,align:Align = .left)->Loud {
            let l=Loud(f,k,c,s,align:align);l.position=CGPoint(x:x,y:y);root.addSublayer(l);return l
        }
        let pc=put("\(Int((t.share*100).rounded()))%",.loud,54,0,y-40)
        // Three wheels that fill as they're found.
        var x=pc.width+30
        for i in 0..<3 {
            let on=got.contains(i),c=CGPoint(x:x+15,y:y-21)
            let o=CGPath(ellipseIn:.init(x:c.x-14,y:c.y-14,width:28,height:28),transform:nil),h=CGPath(ellipseIn:.init(x:c.x-4.5,y:c.y-4.5,width:9,height:9),transform:nil)
            root.addSublayer(shape(o,fill:on ? Ink.pink:Ink.fade(Ink.tar,0.55),stroke:Ink.tar,9))
            root.addSublayer(shape(o,fill:on ? Ink.pink:nil,stroke:on ? Ink.pink:Ink.chalk,3));root.addSublayer(shape(h,fill:on ? Ink.tar:Ink.chalk));x+=37
        }
        x+=12
        put("\(t.ridden) of \(t.features) obstacles ridden",.text,18,x,y-17)
        put(p.attack>0 ? "Score Attack best \(grouped(p.attack))":"No Score Attack run here yet",.text,18,x,y-41)
        y-=84
        for j in Parks.jobs(id) {
            let b=CGRect(x:0,y:y,width:18,height:18)
            root.addSublayer(shape(CGPath(rect:b,transform:nil),fill:j.done ? Ink.orange:Ink.fade(Ink.tar,0.55),stroke:Ink.tar,8))
            root.addSublayer(shape(CGPath(rect:b,transform:nil),fill:j.done ? Ink.orange:nil,stroke:j.done ? Ink.orange:Ink.chalk,3))
            put(j.title,.loud,25,34,y)
            put(j.line,.text,17,246,y+1)
            if !j.done && j.want>1 && j.have>0 {put(j.want>=100 ? "\(grouped(Int(j.have)))/\(grouped(Int(j.want)))":j.id=="chain" || j.id=="deck" || j.id=="out" ? "\(Int(j.have))/\(Int(j.want))":String(format:"%.1f/%.0f m",j.have,j.want),.text,16,min(width,650),y+1,Ink.yellow,align:.right)}
            y-=33
        }
        tall = -y
    }
}
