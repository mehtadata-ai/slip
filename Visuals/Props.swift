import Cocoa
/// Small set dressing modelled in code, so the new venues add no downloads or licences.
extension Mesh{
    func prop(_ name:String,_ x:Float,_ y:Float,_ z:Float,yaw:Float=0,scale:Float=1){
        let s=Mesh();Props.make(name,s);let r=cos(yaw),q=sin(yaw)
        for (k,b) in s.m{
            var g=m[k] ?? Buf();let o=UInt32(g.p.count)
            g.p += b.p.map{p in V3((p.x*r+p.z*q)*scale+x,p.y*scale+y,(-p.x*q+p.z*r)*scale+z)}
            g.n += b.n.map{n in V3(n.x*r+n.z*q,n.y,-n.x*q+n.z*r)};g.u += b.u;g.i += b.i.map{$0+o};m[k]=g
        }
    }
}
enum Props{
    static func materials(){
        guard Mesh.mats["kraft"]==nil else{return}
        _=Mesh.def(Mat(id:"kraft",tint:lin(0xa97c4c),albedo:lin(0xa97c4c),rough:0.85,wet:0.3))
        _=Mesh.def(Mat(id:"tape",tint:lin(0xc9a878),albedo:lin(0xc9a878),rough:0.4,wet:0))
        _=Mesh.def(Mat(id:"sack",tint:lin(0xb9b3a4),albedo:lin(0xb9b3a4),rough:0.9,wet:0.5))
        _=Mesh.def(Mat(id:"binbag",tint:V3(repeating:0.02),albedo:V3(repeating:0.02),rough:0.28,wet:0.2))
    }
    static func make(_ n:String,_ m:Mesh){
        materials()
        switch n{
        case "cardboard_box_01":
            m.box("kraft",0,0.17,0,0.52,0.34,0.40,0.004,0.3);m.box("tape",0,0.342,0,0.52,0.002,0.05,0,1);m.box("tape",0.262,0.29,0,0.002,0.10,0.05,0,1);m.box("tape",-0.262,0.29,0,0.002,0.10,0.05,0,1)
        case "cement_bag":
            m.box("sack",0,0.065,0,0.62,0.13,0.40,0.055,0.2);for s in [Float(-1),1]{m.box("sack",s*0.31,0.05,0,0.05,0.03,0.36,0.01,0.3)};m.box("navy",0,0.131,0,0.30,0.003,0.26,0,1);m.box("orange",0,0.133,0,0.30,0.003,0.06,0,1)
        case "old_tyre":
            for (y0,y1,a,b) in [(Float(0),Float(0.05),Float(0.27),Float(0.31)),(0.05,0.13,0.31,0.31),(0.13,0.18,0.31,0.27)]{m.tube("rubber",V3(0,y0,0),V3(0,y1,0),a,b,seg:22)}
            for k in 0..<22{let a=Float(k)/22*6.283,b=Float(k+1)/22*6.283;m.quad(V3(sin(a)*0.27,0.18,cos(a)*0.27),V3(sin(b)*0.27,0.18,cos(b)*0.27),V3(sin(b)*0.18,0.165,cos(b)*0.18),V3(sin(a)*0.18,0.165,cos(a)*0.18),"rubber",1);m.quad(V3(sin(b)*0.18,0,cos(b)*0.18),V3(sin(a)*0.18,0,cos(a)*0.18),V3(sin(a)*0.18,0.165,cos(a)*0.18),V3(sin(b)*0.18,0.165,cos(b)*0.18),"black",1)}
        case "ladder_sectioned_01":
            for x in [Float(-0.22),0.22]{m.tube("inox",V3(x,0,0.55),V3(x,2.9,0),0.022,seg:8,cell:1)};for k in 0..<9{let t=Float(k+1)/10;m.tube("inox",V3(-0.22,2.9*t,0.55*(1-t)),V3(0.22,2.9*t,0.55*(1-t)),0.015,seg:6)}
        case "standing_chalkboard_01":
            for s in [Float(-1),1]{m.quad(V3(-0.3,0.12,s*0.26),V3(0.3,0.12,s*0.26),V3(0.3,1.05,s*0.03),V3(-0.3,1.05,s*0.03),"black",0.5);m.quad(V3(0.3,0.12,s*0.255),V3(-0.3,0.12,s*0.255),V3(-0.3,1.05,s*0.025),V3(0.3,1.05,s*0.025),"black",0.5)}
            for x in [Float(-0.32),0.32]{for s in [Float(-1),1]{m.tube("deckwood",V3(x,0,s*0.29),V3(x,1.1,s*0.02),0.022,seg:6)}}
            m.quad(V3(-0.27,0.20,0.248),V3(0.27,0.20,0.248),V3(0.27,1.0,0.050),V3(-0.27,1.0,0.050),Plaza.sign("chalk",{art(512,768){r in color(0x1c2420).setFill();r.fill();for (i,t) in ["TODAY","SOUP 6","WAX 4","TEA FREE","BAILS FREE"].enumerated(){Signs.text(t,Signs.font("MarkerFelt-Wide",i==0 ? 104:78),color(i==0 ? 0xffb36a:0xe9e4d6),256,600-Double(i)*130)}}},[0,0.02,0.02]),1,uv:Plaza.unit)
        case "metal_tool_chest":
            m.box("orange",0,0.52,0,0.9,0.86,0.46,0.012,0.4);m.box("black",0,0.97,0,0.94,0.04,0.5,0.008,0.6);for k in 0..<5{let y=0.18+Float(k)*0.165;m.box("black",0,y-0.076,0.232,0.86,0.008,0.004,0,1);m.box("inox",0,y+0.03,0.243,0.5,0.018,0.022,0.004,1)}
            for x in [Float(-0.38),0.38]{for z in [Float(-0.17),0.17]{m.tube("rubber",V3(x-0.02,0.045,z),V3(x+0.02,0.045,z),0.045,seg:10,cap:true)}}
        case "plastic_monobloc_chair_01":
            m.box("cream",0,0.42,0,0.46,0.03,0.44,0.012,0.4,skipBottom:false);m.quad(V3(-0.22,0.44,-0.21),V3(0.22,0.44,-0.21),V3(0.21,0.84,-0.31),V3(-0.21,0.84,-0.31),"cream",0.4);m.quad(V3(0.22,0.44,-0.225),V3(-0.22,0.44,-0.225),V3(-0.21,0.84,-0.325),V3(0.21,0.84,-0.325),"cream",0.4)
            for x in [Float(-1),1]{m.tube("cream",V3(x*0.25,0,0.24),V3(x*0.22,0.62,0.18),0.022,seg:6);m.tube("cream",V3(x*0.25,0,-0.28),V3(x*0.22,0.62,-0.24),0.022,seg:6);m.box("cream",x*0.235,0.63,-0.03,0.055,0.025,0.46,0.01,0.5,skipBottom:false)}
        case "korean_fire_extinguisher_01":
            m.tube("redlead",V3(0,0.02,0),V3(0,0.40,0),0.075,seg:16,cap:true);m.tube("redlead",V3(0,0.40,0),V3(0,0.45,0),0.075,0.03,seg:16,cap:true);m.box("black",0,0.485,0.02,0.03,0.05,0.12,0.006,1);m.tube("rubber",V3(0.03,0.46,0.02),V3(0.085,0.16,0.04),0.012,seg:6);m.box("cream",0,0.24,0.0755,0.08,0.12,0.003,0,1)
        case "hand_truck":
            for x in [Float(-0.2),0.2]{m.tube("orange",V3(x,0.06,0.02),V3(x,1.25,-0.18),0.018,seg:7);m.tube("rubber",V3(x-0.03+(x>0 ? 0.06:-0.06),0.12,-0.10),V3(x+0.03+(x>0 ? 0.06:-0.06),0.12,-0.10),0.12,seg:14,cap:true)};for k in 0..<4{let t=Float(k)*0.3+0.12;m.tube("orange",V3(-0.2,1.25*t,0.02-0.2*t),V3(0.2,1.25*t,0.02-0.2*t),0.013,seg:6)};m.box("inox",0,0.03,0.14,0.44,0.012,0.26,0,1)
        case "WetFloorSign_01":
            for s in [Float(-1),1]{m.quad(V3(-0.15*s,0,s*0.14),V3(0.15*s,0,s*0.14),V3(0.10*s,0.62,s*0.01),V3(-0.10*s,0.62,s*0.01),"yellow",0.4);m.quad(V3(-0.07*s,0.2,s*0.103),V3(0.07*s,0.2,s*0.103),V3(0,0.40,s*0.062),V3(0,0.40,s*0.062),"black",1)}
        case "wooden_picnic_table":
            for k in 0..<5{m.box("deckwood",0,0.74,-0.3+Float(k)*0.15,1.8,0.04,0.14,0.005,0.5,skipBottom:false)};for s in [Float(-1),1]{for k in 0..<2{m.box("deckwood",0,0.44,s*(0.66+Float(k)*0.15),1.8,0.04,0.14,0.005,0.5,skipBottom:false)};m.tube("deckwood",V3(s*0.65,0,0.78),V3(s*0.65,0.74,0.2),0.035,seg:6);m.tube("deckwood",V3(s*0.65,0,-0.78),V3(s*0.65,0.74,-0.2),0.035,seg:6);m.box("deckwood",s*0.65,0.42,0,0.05,0.09,1.5,0,0.6)}
        case "portable_generator":
            m.box("yellow",0,0.36,0,0.62,0.34,0.42,0.03,0.3);m.box("black",0,0.20,0,0.54,0.16,0.38,0.02,0.4);m.box("black",0.24,0.40,0.22,0.12,0.2,0.02,0.004,1);for x in [Float(-0.35),0.35]{for z in [Float(-0.24),0.24]{m.tube("steel",V3(x,0.02,z),V3(x,0.60,z),0.014,seg:6)};m.tube("steel",V3(x,0.6,-0.24),V3(x,0.6,0.24),0.014,seg:6);m.tube("steel",V3(x,0.04,-0.24),V3(x,0.04,0.24),0.014,seg:6)};for z in [Float(-0.24),0.24]{m.tube("steel",V3(-0.35,0.6,z),V3(0.35,0.6,z),0.014,seg:6)}
        case "trashbag":
            var last:(Float,Float)=(0.0,0.22);for (y,r) in [(Float(0.10),Float(0.30)),(0.26,0.31),(0.42,0.22),(0.50,0.07),(0.56,0.05),(0.62,0.11)]{m.tube("binbag",V3(0.02*sin(y*9),last.0,0),V3(0.02*sin(y*9),y,0.015),last.1,r,seg:11);last=(y,r)}
        default:break
        }
    }
    static let plywood={()->NSImage in art(1024,1024){r in
        color(0xd0a066).setFill();r.fill();var d=Dice(61)
        for _ in 0..<2600{let y=Double(d.next())*1024;color([0x9a6a38,0xe3bd86,0xb98550][Int(d.next()*2.99)]).withAlphaComponent(Double(d.range(0.04,0.20))).setFill();CGRect(x:Double(d.next())*1024-200,y:y,width:Double(d.range(120,900)),height:Double(d.range(1,4))).fill()}
        for _ in 0..<9{let x=Double(d.next())*1024,y=Double(d.next())*1024;for q in 0..<6{color(0x7a4c22).withAlphaComponent(0.16).setStroke();let e=NSBezierPath(ovalIn:.init(x:x-14-Double(q)*9,y:y-5-Double(q)*3,width:28+Double(q)*18,height:10+Double(q)*6));e.lineWidth=2;e.stroke()}}
        color(0x4a2f18).withAlphaComponent(0.55).setFill();CGRect(x:0,y:0,width:1024,height:3).fill();CGRect(x:0,y:0,width:3,height:1024).fill()
        for x in stride(from:40.0,to:1024,by:236){for y in [22.0,1002]{color(0x5b5650).setFill();NSBezierPath(ovalIn:.init(x:x,y:y-5,width:10,height:10)).fill()}}
        Signs.grime(r,700,9,0.16)
    }}
    /// Dense composite riding surface with wheel polish and scuffs.
    static let composite={()->NSImage in art(1024,1024){r in
        color(0x8a6545).setFill();r.fill();var d=Dice(83)
        for _ in 0..<5200{color(d.next()<0.5 ? 0x5c3e27:0xa98661).withAlphaComponent(Double(d.range(0.03,0.13))).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*1024,width:Double(d.range(4,60)),height:Double(d.range(1,5))).fill()}
        for _ in 0..<130{let p=NSBezierPath(),x=Double(d.next())*1024,y=Double(d.next())*1024;p.move(to:.init(x:x,y:y));p.curve(to:.init(x:x+Double(d.range(-60,60)),y:y+Double(d.range(120,420))),controlPoint1:.init(x:x+20,y:y+60),controlPoint2:.init(x:x-20,y:y+160));p.lineWidth=Double(d.range(2,9));color(d.next()<0.7 ? 0x2b1d13:0xcfb593).withAlphaComponent(Double(d.range(0.05,0.22))).setStroke();p.stroke()}
        color(0x2b1d13).withAlphaComponent(0.7).setFill();CGRect(x:0,y:0,width:1024,height:4).fill();CGRect(x:0,y:0,width:4,height:1024).fill()
    }}
    static let treadplate={()->NSImage in art(512,512){r in
        color(0x8f9599).setFill();r.fill();var d=Dice(19)
        for j in 0..<8{for i in 0..<8{
            NSGraphicsContext.saveGraphicsState();let t=NSAffineTransform();t.translateX(by:Double(i)*64+32,yBy:Double(j)*64+32);t.rotate(byDegrees:(i+j)%2==0 ? 45:-45);t.concat()
            color(0x4c5256).setFill();NSBezierPath(ovalIn:.init(x:-25,y:-9,width:50,height:15)).fill();color(0xd3d8da).setFill();NSBezierPath(ovalIn:.init(x:-23,y:-5,width:46,height:11)).fill();NSGraphicsContext.restoreGraphicsState()
        }}
        for _ in 0..<500{color(d.next()<0.6 ? 0x5b4030:0x2d3134).withAlphaComponent(Double(d.range(0.04,0.25))).setFill();CGRect(x:Double(d.next())*512,y:Double(d.next())*512,width:Double(d.range(3,34)),height:Double(d.range(1,6))).fill()}
    }}
}
