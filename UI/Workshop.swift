import Cocoa
import QuartzCore

/// Holds the board up for inspection. MenuPilot reads it while the workshop is open.
enum Showroom {
    static var angle=Spring(0,hz:1.3,damp:0.8),lift=Spring(0,hz:1.6,damp:0.85),idle=0.0
    static func pose(_ ride:inout Ride,_ dt:Double){
        idle+=dt;angle.step(dt);lift.step(dt)
        ride.speed=0;ride.vx=0;ride.recovery=0
        ride.air=0.5;ride.flight.altitude=0.10+0.50*lift.x
        ride.flight.pitch = -(Double.pi/2-0.10)*lift.x*Showroom.side
        // Pitch stands the deck up first, so yaw then turns it like a sign on a post.
        ride.flight.bank.angle=0
        ride.flight.spin.angle = -ride.heading+angle.x+(Motion.reduced ? 0:0.13*sin(idle*0.7))*lift.x
    }
    static let side = -1.0
}

/// Deck, wheels, trucks and saved setups. Only parts the renderer can really show are offered.
final class Workshop:Sheet {
    struct Part {
        let slot:String,index:Int,name:String,rule:String,left:Double
        var open:Bool {left<=0}
    }
    /// Rules use trick discoveries and levels, so every unlock comes from play.
    private static func make()->[Part] {
        let l=Logbook.shared,n=Double(Lesson.list.filter{l.trick($0.title).landed>0}.count),v=Double(l.level.number)
        func tricks(_ k:Double)->(String,Double) {("Land \(Int(k)) different tricks",k-n)}
        func level(_ k:Double)->(String,Double) {("Reach level \(Int(k))",k-v)}
        func p(_ s:String,_ i:Int,_ name:String,_ r:(String,Double))->Part {Part(slot:s,index:i,name:name,rule:r.0,left:r.1)}
        let free=("",0.0)
        return [p("deck",0,"Tideworks",free),p("deck",1,"Lagoon",tricks(4)),p("deck",2,"Orchid",tricks(9)),
            p("wheels",0,"Cream",free),p("wheels",1,"Orange",free),p("wheels",2,"Ice blue",tricks(6)),p("wheels",3,"Black",level(4)),
            p("trucks",0,"Silver",free),p("trucks",1,"Gold",level(5)),p("trucks",2,"Graphite",level(3))]
    }
    static var parts:[Part] {make()}
    /// Anything already on the board stays usable, so an update never takes a part away.
    static func usable(_ p:Part)->Bool {p.open || Int(Settings.value(p.slot))==p.index || Settings.on("own.\(p.slot).\(p.index)")}
    static var locked:[Part] {parts.filter{!usable($0)}}
    private static let deckInk=[0xff5a1c,0x32dfff,0xff58b5],wheelInk=[0xf3e3c4,0xff5922,0x78daff,0x191b21],truckInk=[0xc9ced4,0xe6ac42,0x424652]

    private let slots=["deck","wheels","trucks","setup"]
    private var row=0,col=0,hits=[(Int,Int,CGRect)](),dragX:Double?,note="",noteLife=0.0
    private let shout=Loud()
    init(){
        super.init("BOARD","↑↓ part    ←→ choose    Return fit    S save setup    Drag to turn the board    Esc back")
        root.addSublayer(shout)
    }
    override func enter(_ on:Bool){
        if on && !open {row=0;col=Int(Settings.value("deck"));Showroom.angle.target=0;for s in ["deck","wheels","trucks"] {Settings.set("own.\(s).\(Int(Settings.value(s)))",1)}}
        Showroom.lift.target=on ? 1:0
        super.enter(on)
    }
    private func count(_ r:Int)->Int {[3,4,3,3][r]}
    private func setup(_ i:Int)->[Int]? {
        let v=Int(Settings.value("setup.\(i)"));return v==0 ? nil:[(v-1)/100,(v-1)/10%10,(v-1)%10]
    }
    override func rebuild(){
        super.rebuild();hits=[]
        let parts=Workshop.parts,x=250.0,w=slabW-x-40
        let tall=[212.0,122,108,104],names=["Deck","Wheels","Trucks","Setups"],k=min(1,(H-210)/560)
        var top=H-152.0
        for r in 0..<4 {
            let h=tall[r]*k
            if r==row {paint(CGRect(x:-10,y:top-h*0.5-26,width:226,height:52))}
            text(names[r],58,top-h*0.5-13,.loud,42)
            let n=count(r),cw=w/Double(n)
            for c in 0..<n {
                let box=CGRect(x:x+Double(c)*cw,y:top-h,width:cw,height:h),mid=CGPoint(x:box.midX,y:box.midY+13)
                hits.append((r,c,box))
                let on=r==row && c==col
                if r==3 {drawSetup(c,mid,on,k);continue}
                let p=parts.first{$0.slot==slots[r] && $0.index==c}!,ok=Workshop.usable(p),fitted=Int(Settings.value(p.slot))==c
                let art=CALayer();art.position=mid;page.addSublayer(art)
                art.opacity=ok ? 1:0.30;art.transform=CATransform3DMakeScale(k*(on ? 1.08:1),k*(on ? 1.08:1),1)
                switch r {
                case 0:deck(art,Workshop.deckInk[c])
                case 1:wheel(art,Workshop.wheelInk[c])
                default:truck(art,Workshop.truckInk[c])
                }
                let label=text(ok ? p.name:p.rule,box.midX,box.minY+8,ok ? .loud:.text,ok ? 22:14,align:.centre,maxWidth:cw-14)
                if fitted {
                    let q=shape(Mark.loop(CGRect(x:box.midX-label.width/2-15,y:box.minY-1,width:label.width+30,height:32)),stroke:Ink.orange,4);page.insertSublayer(q,at:0)
                }
                if on {let u=block(Ink.tar);u.frame=CGRect(x:box.midX-label.width/2,y:box.minY+1,width:label.width,height:3);page.addSublayer(u)}
            }
            top-=h+12*k;if r<3 {rule(x,top+6*k,w)}
        }
        let msg=note.isEmpty ? "Every board rides the same. This is about looks.":note
        text(msg,x,62,.text,17,maxWidth:w)
    }
    private func deck(_ l:CALayer,_ ink:Int){
        // Lying down: grip above, print below, as if you were choosing from a wall.
        func body(_ y:Double)->CGPath {CGPath(roundedRect:.init(x:-86,y:y-23,width:172,height:46),cornerWidth:23,cornerHeight:23,transform:nil)}
        l.addSublayer(shape(body(38),fill:Ink.tar,stroke:Ink.hex(0xE8C08C),3))
        let s=CGMutablePath();for i in -1...1 {let q=Double(i)*15;s.move(to:.init(x:q-7,y:22));s.addLine(to:.init(x:q+5,y:54))}
        l.addSublayer(shape(s,stroke:Ink.hex(ink),7))
        let under=CALayer();under.addSublayer(shape(body(-20),fill:Ink.hex(0xF2E6CF)));
        let sea=CGMutablePath();sea.addRect(.init(x:10,y:-43,width:80,height:46));under.addSublayer(shape(sea,fill:Ink.hex(0x12303A)))
        under.addSublayer(shape(CGPath(ellipseIn:.init(x:-8,y:-38,width:36,height:36),transform:nil),fill:Ink.hex(ink)))
        for (i,c) in [0x1C8480,0x62F5D0].enumerated() {under.addSublayer(shape(CGPath(rect:.init(x:32+Double(i)*20,y:-43,width:20,height:46),transform:nil),fill:Ink.hex(c)))}
        under.mask=shape(body(-20),fill:Ink.tar);l.addSublayer(under);l.addSublayer(shape(body(-20),stroke:Ink.tar,3))
    }
    private func wheel(_ l:CALayer,_ ink:Int){
        func ring(_ r:Double)->CGPath {CGPath(ellipseIn:.init(x:-r,y:-r,width:r*2,height:r*2),transform:nil)}
        l.addSublayer(shape(ring(32),fill:Ink.hex(ink),stroke:Ink.tar,3));l.addSublayer(shape(ring(17),fill:Ink.hex(0x9AA1A8),stroke:Ink.tar,3));l.addSublayer(shape(ring(6),fill:Ink.tar))
    }
    private func truck(_ l:CALayer,_ ink:Int){
        let p=CGMutablePath();p.addRect(.init(x:-24,y:14,width:48,height:9));p.move(to:.init(x:-14,y:14));p.addLine(to:.init(x:14,y:14));p.addLine(to:.init(x:9,y:-4));p.addLine(to:.init(x:44,y:-9));p.addLine(to:.init(x:44,y:-18));p.addLine(to:.init(x:-44,y:-18));p.addLine(to:.init(x:-44,y:-9));p.addLine(to:.init(x:-9,y:-4));p.closeSubpath()
        l.addSublayer(shape(p,fill:Ink.hex(ink),stroke:Ink.tar,3))
        for x in [-58.0,58] {l.addSublayer(shape(CGPath(roundedRect:.init(x:x-9,y:-27,width:18,height:27),cornerWidth:4,cornerHeight:4,transform:nil),fill:Ink.chalk,stroke:Ink.tar,3))}
    }
    private func drawSetup(_ i:Int,_ m:CGPoint,_ on:Bool,_ k:Double){
        let s=setup(i)
        if let q=s {
            for (n,c) in [Workshop.deckInk[q[0]],Workshop.wheelInk[q[1]],Workshop.truckInk[q[2]]].enumerated() {
                let b=CGRect(x:m.x-51+Double(n)*34,y:m.y-12,width:31,height:31)
                page.addSublayer(shape(CGPath(rect:b,transform:nil),fill:Ink.hex(c),stroke:Ink.tar,3))
            }
        } else {let q=shape(CGPath(rect:.init(x:m.x-51,y:m.y-12,width:99,height:31),transform:nil),stroke:Ink.fade(Ink.tar,0.6),2);q.lineDashPattern=[5,6];page.addSublayer(q)}
        let t=text(s==nil ? "Empty":"Setup \(i+1)",m.x,m.y-39,.loud,22,align:.centre)
        if on {let u=block(Ink.tar);u.frame=CGRect(x:m.x-t.width/2,y:m.y-46,width:t.width,height:3);page.addSublayer(u)}
    }
    private func say(_ s:String){note=s;noteLife=4;rebuild()}
    private func fit(){
        if row==3 {
            guard let q=setup(col) else {save();return}
            for (s,v) in zip(["deck","wheels","trucks"],q) {Settings.set(s,Double(v))}
            say("Setup \(col+1) fitted.");onTap();return
        }
        let p=Workshop.parts.first{$0.slot==slots[row] && $0.index==col}!
        guard Workshop.usable(p) else {say("\(p.name) is locked. \(p.rule) to unlock it.");return}
        Settings.set(p.slot,Double(col));say("\(p.name) \(slots[row]) fitted.");onTap()
    }
    private func save(){
        guard row==3 else {say("Choose a setup slot, then press S to save this board there.");return}
        let v=[Settings.value("deck"),Settings.value("wheels"),Settings.value("trucks")]
        Settings.set("setup.\(col)",1+v[0]*100+v[1]*10+v[2]);say("Saved to setup \(col+1).");onTap()
    }
    private func look(){
        // Turn the relevant side toward the camera.
        Showroom.angle.target=[Showroom.angle.target,1.15+Double.pi*0.5,Double.pi,Showroom.angle.target][row]
        if row==0 && dragX==nil {Showroom.angle.target=col%2==0 ? 0:Double.pi}
    }
    private func move(_ r:Int,_ c:Int){
        guard r>=0,r<4 else {return}
        row=r;col=min(count(r)-1,max(0,c));note="";look();rebuild();onTap()
    }
    override func key(_ k:MenuKey){
        switch k {
        case .up:if row>0 {move(row-1,row-1<3 ? Int(Settings.value(slots[row-1])):0)}
        case .down:if row<3 {move(row+1,row+1<3 ? Int(Settings.value(slots[row+1])):0)}
        case .left:if col>0 {move(row,col-1)}
        case .right:if col+1<count(row) {move(row,col+1)}
        case .next:move((row+1)%4,0)
        case .previous:move((row+3)%4,0)
        case .enter:fit()
        case .save:save()
        case .back:onClose()
        }
    }
    override func press(_ p:CGPoint){
        if p.x>slabW {dragX=p.x;return}
        if let h=hits.first(where:{$0.2.contains(p)}) {
            if h.0 != row || h.1 != col {move(h.0,h.1)}
            fit()
        }
    }
    override func drag(_ p:CGPoint){
        guard let q=dragX else {return}
        Showroom.angle.target+=(p.x-q)*0.012;Showroom.angle.x=Showroom.angle.target;Showroom.angle.v=0;dragX=p.x
    }
    override func release(){dragX=nil}
    override func tick(_ dt:Double){
        super.tick(dt)
        guard !root.isHidden else {return}
        if noteLife>0 {noteLife-=dt;if noteLife<=0 {note="";rebuild()}}
        shout.opacity=Float(clamp(show.x))
        let n=["Tideworks","Lagoon","Orchid"][min(2,Int(Settings.value("deck")))]
        shout.set(n.uppercased(),.loud,64);shout.position=CGPoint(x:slabW+40,y:60)
    }
}
