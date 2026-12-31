import Cocoa
import SceneKit
import Metal
/// Places the game can be set. Quay is the original street. The others are dressed around the park course.
enum Venue:Int,CaseIterable{
    case quay=0,slipway,coldstore,downtown
    var name:String{["quay","slipway","coldstore","downtown"][rawValue]}
    var title:String{["TIDEWORKS QUAY","THE SLIPWAY","COLD STORE","NINTH & CANAL"][rawValue]}
    /// Loop length. Park venues match the course so scenery and obstacles stay registered.
    var period:Float{self == .quay ? 112:Float(Park.period)}
    var count:Int{self == .quay ? 7:4}
    var chunk:Float{period/Float(count)}
    var rings:Int{self == .quay ? 2:3}
    var indoor:Bool{self == .coldstore}
    var water:Bool{self == .quay || self == .slipway}
    var skyline:Bool{!indoor}
    var course:Bool{self != .quay}
    var haze:Float{indoor ? 0.45:1}
    var damp:Float{indoor ? 0.12:1}          // how strongly rain darkens upward faces
    func build(_ i:Int)->Mesh{
        Plaza.materials();if self != .quay{Venue.materials()}
        switch self{
        case .quay:return Plaza.build(i)
        case .slipway:return Slipway.build(i)
        case .coldstore:return ColdStore.build(i)
        case .downtown:return Downtown.build(i)
        }
    }
    /// Skate surface: scan, tint, puddle shift, damp shift, stencil chunk, stencil art.
    var floor:(scan:String,tint:V3,puddle:Float,damp:Float,mark:Int){
        switch self{
        case .quay:return("concrete_floor_worn_001",V3(2.3,2.28,2.28),0,0,-1)
        case .slipway:return("concrete_floor_worn_001",V3(2.75,2.68,2.60),0.030,-0.03,2)
        case .coldstore:return("concrete_floor_worn_001",V3(2.35,2.25,2.10),0.105,0.02,3)
        case .downtown:return("concrete_floor_worn_001",V3(0.80,0.82,0.88),0.000,0.02,3)
        }
    }
    /// Lights that pass over the board, repeated every period: x, height, course distance.
    var keys:[(Double,Double,Double)]{
        switch self{
        case .quay:return []
        case .slipway:return [(-6.6,6.6,0),(6.6,6.6,18),(-6.6,6.6,36),(6.6,6.6,54),(0,4.4,4)]
        case .coldstore:return (0..<12).flatMap{k in [(-2.9,5.5,Double(k)*6),(2.9,5.5,Double(k)*6)]}
        case .downtown:return [(-4.9,5.5,9),(4.9,5.5,18),(-4.9,5.5,27),(4.9,5.5,45),(-4.9,5.5,54),(4.9,5.5,63)]
        }
    }
    func gain(_ m:Mood)->Float{indoor ? [9,3.4,2.8][m.rawValue]:[self == .downtown ? 3:0.6,10,15][m.rawValue]}
    /// Outdoor venues use the shared looks untouched. Indoors the key comes from the ceiling, not the sun.
    func look(_ m:Mood)->Look{
        var l=Look.at(m);l.fog*=haze
        guard indoor else{return l}
        l.sun=normalize(V3(0.10,0.97,-0.22));l.key=lin(0xffe2bd)*[0.95,0.34,0.27][m.rawValue]
        l.fogA=V3(0.30,0.27,0.24)*[0.62,0.20,0.16][m.rawValue];l.fogB=l.fogA*1.15
        return l
    }
    /// Reflections indoors come from the hall, not the open sky.
    func probe(_ m:Mood)->Sky?{
        guard indoor else{return nil}
        let g:Float=[1.0,0.36,0.29][m.rawValue],day=[V3(1.5,1.25,1.0),V3(0.30,0.22,0.30),V3(0.05,0.07,0.16)][m.rawValue]
        func c(_ d:V3)->V3{
            let y=max(0.02,abs(d.y)),u=d.x/y,v=d.z/y
            var r=V3(0.22,0.17,0.13)*g*(0.5+0.5*(1-y))
            if y>0.25{
                let a=abs(abs(u)-0.55),b=abs(v-(v/1.1).rounded()*1.1)
                r += V3(1.0,0.86,0.66)*g*9*exp(-(a*a+b*b)*90)
                if b>0.42 && abs(u)<1.5{r += day*0.8}
            }else{r += V3(0.34,0.24,0.17)*g*(0.6+0.4*sin(atan2(d.x,d.z)*9))}
            return r
        }
        let w=512,h=256;var px=[Float16](repeating:1,count:w*h*4),sum=V3.zero
        for y in 0..<h{for x in 0..<w{
            let t=(Float(y)+0.5)/Float(h) * .pi,p=((Float(x)+0.5)/Float(w)-0.5)*2 * .pi
            let k=c(V3(sin(p)*sin(t),cos(t),-cos(p)*sin(t))),o=(y*w+x)*4
            px[o]=Float16(k.x);px[o+1]=Float16(k.y);px[o+2]=Float16(k.z);sum+=k
        }}
        let N=64,d=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.rgba16Float,size:N,mipmapped:true)
        let cube=Assets.device.makeTexture(descriptor:d)!
        for f in 0..<6{
            var face=[Float16](repeating:1,count:N*N*4)
            for y in 0..<N{for x in 0..<N{
                let a=(Float(x)+0.5)/Float(N)*2-1,b=1-(Float(y)+0.5)/Float(N)*2
                let r=normalize([V3(1,b,-a),V3(-1,b,a),V3(a,1,-b),V3(a,-1,b),V3(a,b,1),V3(-a,b,-1)][f])
                let k=c(r)*(r.y<0 ? 0.4:1),o=(y*N+x)*4
                face[o]=Float16(k.x);face[o+1]=Float16(k.y);face[o+2]=Float16(k.z)
            }}
            cube.replace(region:MTLRegionMake2D(0,0,N,N),mipmapLevel:0,slice:f,withBytes:face,bytesPerRow:N*8,bytesPerImage:N*N*8)
        }
        Assets.mips(cube)
        return Sky(tex:Assets.half(w,h,px,mip:true),cube:cube,rot:0,mean:V3(0.95,0.80,0.62)*g*0.9)
    }
    static func materials(){
        guard Mesh.mats["ply"]==nil else{return}
        let D=Mesh.def,off=[V3.zero,.zero,.zero]
        func g(_ c:Int,_ a:Float,_ b:Float,_ e:Float)->[V3]{[lin(c)*a,lin(c)*b,lin(c)*e]}
        _=D(Mat(id:"ply",image:Props.plywood,tint:V3(0.95,0.90,0.84),albedo:V3(0.42,0.30,0.18),rough:0.85,scale:0.55,wet:0.2))
        _=D(Mat(id:"skate",image:Props.composite,tint:V3(0.95,0.92,0.90),albedo:V3(0.18,0.12,0.08),rough:0.62,bump:0.5,scale:0.41,wet:0.2))
        _=D(Mat(id:"tread",image:Props.treadplate,tint:V3(0.8,0.82,0.85),albedo:V3(0.3,0.3,0.31),rough:0.8,metal:0.8,scale:1.0,wet:0.5))
        _=D(Mat(id:"pour",tex:"concrete_floor_worn_001",tint:V3(2.5,2.46,2.38),albedo:V3(0.34,0.33,0.31),rough:0.85,bump:0.6,scale:0.32,wet:0.45))
        _=D(Mat(id:"asphalt",tex:"concrete_floor_worn_001",tint:V3(0.62,0.63,0.67),albedo:V3(0.09,0.09,0.1),scale:0.33,wet:0.95))
        _=D(Mat(id:"panel",tint:V3(0.66,0.69,0.70),albedo:V3(0.62,0.65,0.66),rough:0.42,wet:0))
        _=D(Mat(id:"redlead",tex:"rusty_painted_metal",tint:lin(0x8e2f22)*2.4,albedo:lin(0x8e2f22),rough:0.8,scale:0.35))
        _=D(Mat(id:"hullblue",tex:"rusty_painted_metal",tint:lin(0x1d3c50)*2.4,albedo:lin(0x1d3c50),rough:0.7,scale:0.35))
        _=D(Mat(id:"yellow",tint:lin(0xe9b12b),albedo:lin(0xe9b12b),rough:0.5))
        _=D(Mat(id:"sage",tint:lin(0x5f7d6c),albedo:lin(0x5f7d6c),rough:0.5))
        _=D(Mat(id:"rubber",tint:V3(repeating:0.02),albedo:V3(repeating:0.02),rough:0.85))
        _=D(Mat(id:"net",tint:lin(0x2d6b5d),albedo:lin(0x2d6b5d)*0.6,rough:0.9))
        _=D(Mat(id:"stone",tex:"concrete_wall_007",tint:V3(1.25,1.18,1.05),albedo:V3(0.45,0.42,0.36),bump:0.6,scale:0.5))
        _=D(Mat(id:"sand",tex:"concrete_floor_worn_001",tint:V3(2.6,2.0,1.3),albedo:V3(0.4,0.3,0.2),scale:0.8))
        _=D(Mat(id:"strip",tint:V3(0.5,0.6,0.62),albedo:V3(0.5,0.55,0.55),rough:0.25,wet:0,glow:[V3(repeating:0.05),V3(repeating:0.03),V3(repeating:0.03)]))
        _=D(Mat(id:"bayglow",tint:.one,albedo:.one,glow:g(0xffdcae,14,8,7)))
        _=D(Mat(id:"iceglow",tint:.one,albedo:.one,glow:g(0xbfe4ff,13,7,6)))
        _=D(Mat(id:"amberglow",tint:.one,albedo:.one,glow:g(0xffa030,1.5,6,8)))
        _=D(Mat(id:"greenglow",tint:.one,albedo:.one,glow:g(0x3dff9a,1.5,6,8)))
        _=D(Mat(id:"farwinlit",tint:.one,albedo:.one,wet:0,glow:g(0xffcf8f,0.6,4,5)))
        _=D(Mat(id:"dtower",tint:V3(0.06,0.075,0.085),albedo:V3(repeating:0.07),rough:0.4,wet:0))
        for i in 0..<4{
            _=D(Mat(id:"dglass\(i)",tint:.one,albedo:V3(repeating:0.05),rough:0.05,wet:0,glow:[V3(1.5,0,0),V3(1.4,0,0),V3(1.8,0,0)],kind:1))
        }
        // Course language. Orange means take-off, mint means grind, striped orange and white means clear it.
        func art3(_ id:String,_ im:@escaping()->NSImage,_ e:[Float]){_=Plaza.sign(id,im,e)}
        art3("chevO",{Marks.chevron(0xe85a1e)},[0.02,0.02,0.025]);art3("chevM",{Marks.chevron(0x55cdb0)},[0.02,0.02,0.025]);art3("chevW",{Marks.chevron(0xf3ead8)},[0.0,0.012,0.015])
        art3("hazard",{Marks.hazard()},[0.0,0.012,0.018])
        for (id,t,c) in [("wPOP","POP",0xf3ead8),("wKICK","KICK",0xd8551f),("wGRIND","GRIND",0x4fbfa4)]{art3(id,{Marks.word(t,c)},[0.005,0.008,0.010])}
        _=off
    }
}
/// Painted cues and small original graphics for the course.
enum Marks{
    static func clear(_ r:CGRect){NSColor(white:0,alpha:0).setFill();r.fill(using:.copy)}
    static func chevron(_ c:Int)->NSImage{art(512,256){r in
        clear(r);color(c).setFill()
        let p=NSBezierPath();p.move(to:.init(x:14,y:20));p.line(to:.init(x:256,y:168));p.line(to:.init(x:498,y:20));p.line(to:.init(x:498,y:100));p.line(to:.init(x:256,y:246));p.line(to:.init(x:14,y:100));p.close();p.fill()
    }}
    static func hazard()->NSImage{art(1024,128){r in
        color(0xf3ead8).setFill();r.fill();color(0xf4501a).setFill()
        for k in -1..<12{let x=Double(k)*96;let p=NSBezierPath();p.move(to:.init(x:x,y:0));p.line(to:.init(x:x+48,y:0));p.line(to:.init(x:x+112,y:128));p.line(to:.init(x:x+64,y:128));p.close();p.fill()}
        Signs.grime(r,500,71,0.22)
    }}
    static func word(_ t:String,_ c:Int)->NSImage{art(1024,512){r in
        clear(r);var s=460.0;let n="DINCondensed-Bold"
        while t.size(withAttributes:[.font:Signs.font(n,s),.kern:14]).width>990{s-=10}
        Signs.text(t,Signs.font(n,s),color(c),512,(512-s*1.0)/2-20,kern:14)
        // Wheels wear paint away in streaks
        var d=Dice(t.count*13+7);NSGraphicsContext.current!.compositingOperation = .destinationOut
        for _ in 0..<150{NSColor(white:0,alpha:Double(d.range(0.3,1))).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*512-40,width:Double(d.range(1,7)),height:Double(d.range(12,150))).fill()}
        NSGraphicsContext.current!.compositingOperation = .sourceOver
    }}
    /// Trackside plate naming what comes next.
    static func plate(_ t:String,_ sub:String,_ kind:Int)->NSImage{art(512,640){r in
        let c=[0xff6420,0x62f5d0,0xf3ead8][kind]
        color(0x14191e).setFill();r.fill();color(c).setFill();CGRect(x:0,y:0,width:512,height:26).fill()
        color(c).setFill();color(c).setStroke()
        let p=NSBezierPath();p.lineWidth=20
        switch kind{
        case 0:p.move(to:.init(x:80,y:300));p.line(to:.init(x:430,y:300));p.line(to:.init(x:430,y:470));p.close();p.fill()
        case 1:p.move(to:.init(x:70,y:440));p.line(to:.init(x:442,y:440));for x in [130.0,256,382]{p.move(to:.init(x:x,y:440));p.line(to:.init(x:x,y:300))};p.stroke()
        default:CGRect(x:120,y:300,width:272,height:80).fill();p.move(to:.init(x:80,y:400));p.curve(to:.init(x:432,y:400),controlPoint1:.init(x:170,y:590),controlPoint2:.init(x:342,y:590));p.stroke()
        }
        Signs.text(t,Signs.font("DINCondensed-Bold",150),color(0xf3ead8),256,110,kern:4)
        Signs.text(sub,Signs.font("HelveticaNeue-Bold",44),color(c),256,56,kern:3)
        Signs.grime(r,500,t.count,0.2)
    }}
    static func banner(_ t:String,_ sub:String,_ bg:Int,_ fg:Int,_ ac:Int)->NSImage{art(1536,384){r in
        color(bg).setFill();r.fill();color(ac).setFill()
        for k in 0..<5{let x=Double(k)*46;let p=NSBezierPath();p.move(to:.init(x:x-30,y:0));p.line(to:.init(x:x-4,y:0));p.line(to:.init(x:x+66,y:384));p.line(to:.init(x:x+40,y:384));p.close();p.fill()}
        var s=250.0;while t.size(withAttributes:[.font:Signs.font("Futura-CondensedExtraBold",s),.kern:6]).width>1150{s-=6}
        Signs.text(t,Signs.font("Futura-CondensedExtraBold",s),color(fg),870,sub.isEmpty ? 192-s*0.62:216-s*0.5,kern:6)
        if !sub.isEmpty{Signs.text(sub,Signs.font("HelveticaNeue-Bold",46),color(ac),870,36,kern:8)}
        Signs.grime(r,900,t.count*7,0.12)
    }}
    /// Hand-lettered board for the volunteer build corner.
    static let handmade={()->NSImage in art(1024,768){r in
        color(0xd8b27a).setFill();r.fill();var d=Dice(12)
        for _ in 0..<500{color(0x8a5c30).withAlphaComponent(Double(d.range(0.05,0.25))).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*768,width:Double(d.range(60,400)),height:2).fill()}
        for (i,l) in ["POURED BY HAND","EVERY SUNDAY","SINCE 2019","BRING A BAG OF MIX"].enumerated(){
            Signs.text(l,Signs.font("MarkerFelt-Wide",i==0 ? 124:96),color(i==3 ? 0xd9481c:0x17323b),512+Double(d.range(-14,14)),570-Double(i)*156)}
        Signs.grime(r,1200,4,0.15)
    }}
    static let frozen={()->NSImage in art(2048,768){r in
        color(0xb9b4a4).setFill();r.fill()
        Signs.text("HARBOUR ICE & COLD STORE",Signs.font("DINCondensed-Bold",150),color(0x274b57),1024,520,kern:14)
        Signs.text("KEEP FROZEN",Signs.font("DINCondensed-Bold",360),color(0x9c3a22),1024,150,kern:20)
        Signs.text("EST. 1934     FISH  /  FRUIT  /  FURS",Signs.font("HelveticaNeue-Bold",56),color(0x274b57),1024,80,kern:12)
        Signs.grime(r,26000,33,0.34)
        var d=Dice(5);for _ in 0..<900{color(0x7a4a38).withAlphaComponent(Double(d.range(0.05,0.4))).setFill();CGRect(x:Double(d.next())*2048,y:Double(d.next())*768,width:Double(d.range(4,50)),height:Double(d.range(3,18))).fill()}
    }}
    /// Retired decks hung as a wall display. Each is a different original design.
    static func deck(_ i:Int)->NSImage{art(256,900){r in
        clear(r);let pal=[(0xf2e6cf,0x12303a,0xff6426),(0x12303a,0x62f5d0,0xf2e6cf),(0xff6426,0x17181f,0xf2e6cf),(0x3d3a55,0xf0b13a,0xf2e6cf),(0x9fc7bd,0x223138,0xd9481c),(0x17181f,0xff58b5,0x62f5d0)][i%6]
        let o=NSBezierPath(roundedRect:r.insetBy(dx:14,dy:8),xRadius:112,yRadius:112);o.addClip();color(pal.0).setFill();r.fill()
        var d=Dice(i*31+3);color(pal.1).setFill()
        switch i%3{
        case 0:for k in 0..<6{let p=NSBezierPath();p.appendArc(withCenter:.init(x:128,y:260),radius:40+Double(k)*52,startAngle:0,endAngle:180);p.lineWidth=20;color(k%2==0 ? pal.1:pal.2).setStroke();p.stroke()}
        case 1:for k in 0..<7{let y=80+Double(k)*110;let p=NSBezierPath();p.move(to:.init(x:0,y:y));p.line(to:.init(x:256,y:y+90));p.line(to:.init(x:256,y:y+140));p.line(to:.init(x:0,y:y+50));p.close();color(k%2==0 ? pal.1:pal.2).setFill();p.fill()}
        default:NSBezierPath(ovalIn:.init(x:38,y:420,width:180,height:180)).fill();color(pal.2).setFill();CGRect(x:0,y:180,width:256,height:150).fill()
        }
        for _ in 0..<130{color(0xd8a66a).withAlphaComponent(Double(d.range(0.2,0.8))).setFill();CGRect(x:Double(d.next())*230,y:330+Double(d.next())*260,width:Double(d.range(10,120)),height:Double(d.range(1,5))).fill()}
    }}
}
extension Venue{
    static func stencilOffset(_ v:Venue)->Float{v == .slipway ? 7.0:v == .coldstore ? 1.0:-1.0}
    static func stencil(_ v:Venue)->NSImage{art(1024,1024){r in
        Marks.clear(r);let c=color(0xd8d3c4)
        let t:(String,String)=v == .slipway ? ("LOW TIDE","POURED 2019"):v == .coldstore ? ("BAY 4","KEEP CLEAR"):("NINTH","NO CARS TODAY")
        var s=360.0;while t.0.size(withAttributes:[.font:Signs.font("DINCondensed-Bold",s),.kern:12]).width>940{s-=8}
        Signs.text(t.0,Signs.font("DINCondensed-Bold",s),c,512,440,kern:12);Signs.text(t.1,Signs.font("DINCondensed-Bold",120),c,512,320,kern:12)
        c.setFill();CGRect(x:130,y:296,width:764,height:14).fill();CGRect(x:130,y:800,width:764,height:14).fill()
    }}
}
