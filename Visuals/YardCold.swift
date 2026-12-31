import Cocoa
import SceneKit
/// Cold Store. One clear-span hall of a 1934 fish market store, floored in timber and ringed with plywood transitions.
/// Landmarks: ice-blue freezer to the north, painted wall to the east, loading docks to the south, orange-lit shop to the west, a giant fish overhead.
enum YardCold{
    static let W:Float=42,EAVE:Float=10.2,RIDGE:Float=12.6
    static let bay=lin(0xffdcae),ice=lin(0xbfe4ff),neon=lin(0xff7a3c)
    static let plan=Yard.Plan(a:("weathered_planks",V3(1.18,1.20,1.20),0.42),b:("",V3(0.74,0.88,1.02),0.41),kind:1,slab:V2(1.22,2.44),puddle:0.16,damp:-0.10,bump:0.7,albedo:V3(0.34,0.24,0.15))
    static func zones(){
        // Composite sheets where the boards wear fastest, plus two roof leaks nobody has fixed.
        Floor.zone(1,0.40,0.35);CGRect(x:-6,y:-34,width:12,height:68).fill();CGRect(x:-34,y:-3,width:68,height:6).fill();CGRect(x:10,y:-18,width:9,height:36).fill()
        Floor.at(-15,9,90){Floor.zone(1,0.40,0.35);CGRect(x:-3,y:-9,width:6,height:18).fill()}
        for (x,y,r) in [(-20.0,-17.0,3.2),(22,14,2.6)]{Floor.zone(0.2,0.74,0.80);NSBezierPath(ovalIn:.init(x:x-r,y:y-r,width:r*2,height:r*1.7)).fill()}
        Floor.zone(0,0.62,0.66);CGRect(x:-9,y:27,width:18,height:8).fill()   // frost melt at the freezer door
    }
    static func floor(_ a:Arena){
        Floor.arc(0xe9b12b,30.6,0,360,0.10,0.85)
        for x in [-6.2,6.2]{Floor.rect(0xe9b12b,x,-26,0.12,9,0.85)};for k in 0..<9{Floor.poly(0xe9b12b,[(-6+Double(k)*1.35,-30.2),(-5.5+Double(k)*1.35,-30.2),(-4.7+Double(k)*1.35,-28.9),(-5.2+Double(k)*1.35,-28.9)],0.8)}
        for (k,x) in [-18.0,0,18].enumerated(){Floor.text("BAY \(k+1)",1.7,0xe9b12b,x*0.62,-26.5)}
        Floor.at(0,24.6,0){Floor.text("KEEP DOOR SHUT",1.5,0x4f9fc0,0,0)}
        Floor.at(23.5,0,90){Floor.text("MAIN HALL",1.7,0xf3ead8,0,0)};Floor.at(-23.5,-1.5,-90){Floor.text("PRO SHOP",1.7,0xe8682a,0,0)}
        // Shadow of the catch: its outline painted straight below it
        for k in 0..<30{let t=Double(k)/29,x = -5.4+t*10.8,h=1.55*sin(.pi*pow(t,0.72))+0.12;Floor.rect(0x2f6f74,x,-1.2,0.24,h*2,0.55)};Floor.poly(0x2f6f74,[(5.0,-1.2),(7.2,0.7),(6.6,-1.2),(7.2,-3.1)],0.55);Floor.disc(0xf3ead8,-4.4,-0.8,0.20)
        Floor.rose(1.9,0xf3ead8,0xe8682a,[(0,"FREEZER"),(90,"WALL"),(180,"DOCKS"),(270,"SHOP")])
        for p in a.secrets{let b=atan2(p.x,p.y) * 180 / .pi;Floor.at(0,0,b-7){Floor.arc(0x4fbfa4,0.16,0,360,0.07,0.9,0,24);Floor.poly(0x4fbfa4,[(-0.35,23.9),(-0.6,24.05),(-0.35,24.2)],0.9)}}
    }
    static func build(_ m:Mesh){
        if Mesh.mats["rooftin"]==nil{_=ColdStore.build(0)}   // registers the shared hall materials
        let D=Mesh.def
        _=D(Mat(id:"crate",tex:"weathered_planks",tint:V3(1.1,0.9,0.68),albedo:V3(0.25,0.18,0.12),bump:1,scale:0.7,wet:0.1));_=D(Mat(id:"frost",tint:V3(0.72,0.82,0.88),albedo:V3(0.7,0.8,0.85),rough:0.35,wet:0,glow:[V3(0.05,0.08,0.10),V3(0.05,0.08,0.10),V3(0.05,0.08,0.10)]))
        for (a0,a1) in [(Float(19),Float(76)),(104,158),(202,247),(293,341)]{
            m.bank("skate","ply",a0,a1,2.5,64,depth:1.6);let t=Mesh.deckTop(2.5,64)
            for a in stride(from:a0+0.01,through:a1,by:(a1-a0)/Float(Int((a1-a0)/2.1))){m.face(a,t.x+1.6){s in s.box("deckwood",0,t.y/2,0.03,0.09,t.y,0.05,0,1)}}}
        shell(m);roof(m);freezer(m);docks(m);shop(m);hall(m);fish(m)
        // Concrete apron and stores behind the plywood
        m.ring("hallfloor",[V2(33.0,0.004),V2(36,0.004)],0,360,cell:0.9);for (x,z,w,d) in [(Float(0),Float(-39),Float(84),Float(7)),(0,39,84,7),(-39,0,7,71),(39,0,7,71)]{m.box("hallfloor",x,0.0,z,w,0.008,d,0,1.0)};for (x,z) in [(Float(-31),Float(-31)),(31,-31),(-31,31),(31,31)]{m.box("hallfloor",x,-0.006,z,16,0.008,16,0,1.0)}
        for (b,r) in [(Float(38),Float(44)),(142,44),(224,45),(318,44)]{m.face(b,r){s in
            for i in 0..<3{for j in 0..<3-i{for k in 0..<2{s.box("crate",Float(j)*1.25-1.2+Float(i)*0.6,0.5+Float(i)*0.98,-Float(k)*1.15,1.15,0.95,1.05,0.01,0.5)}}}
            s.panelArt(Plaza.sign("fishco",{Signs.board("HARBOUR ICE","FISH  /  KEEP UPRIGHT",0xb89468,0x2b3a40,4)},[0,0,0]),0,0.7,0.54,1.7,0.42);s.prop("old_tyre",2.6,0,0.2);s.place("crate",2.0,0,0.8,yaw:0.4)}}
    }
    static func shell(_ m:Mesh){
        // Four walls with tall clerestory windows. The north and south walls have large openings.
        for (b,low,high,gaps) in [(Float(0),"panel","panel",[(Float(-7),Float(7))]),(90,"tile","brick",[]),(180,"tile","brick",[(-20,-12),(-4,4),(12,20)]),(270,"tile","brick",[])] as [(Float,String,String,[(Float,Float)])]{
            m.face(b,W){s in
                func w(_ a:Float,_ e:Float,_ y0:Float,_ y1:Float,_ mt:String,_ c:Float=1.0){s.quad(V3(a,y0,0),V3(e,y0,0),V3(e,y1,0),V3(a,y1,0),mt,c)}
                var x = -W;for g in gaps{w(x,g.0,0,2.6,low);w(x,g.0,2.6,5.4,high);w(g.0,g.1,4.9,5.4,high);for q in [g.0,g.1]{s.quad(V3(q,0,q==g.0 ? 0:-0.8),V3(q,0,q==g.0 ? -0.8:0),V3(q,4.9,q==g.0 ? -0.8:0),V3(q,4.9,q==g.0 ? 0:-0.8),high,1)};x=g.1};w(x,W,0,2.6,low);w(x,W,2.6,5.4,high)
                if gaps.isEmpty || b==180{s.box("cast",0,2.6,0.05,2*W,0.16,0.14,0.02,0.9)}
                w(-W,W,8.6,EAVE,high,1.4)
                for k in 0..<14{let c = -W+3+Float(k)*6,a=c-2,e=c+2;w(c-3,a,5.4,8.6,high);w(e,c+3,5.4,8.6,high)
                    s.quad(V3(a,5.4,0),V3(a,5.4,-0.4),V3(a,8.6,-0.4),V3(a,8.6,0),high,1);s.quad(V3(e,5.4,-0.4),V3(e,5.4,0),V3(e,8.6,0),V3(e,8.6,-0.4),high,1);s.quad(V3(a,5.4,0),V3(e,5.4,0),V3(e,5.4,-0.4),V3(a,5.4,-0.4),"cast",1)
                    for j in 0...5{s.box("steel",a+4*Float(j)/5,7.0,-0.33,0.045,3.2,0.05,0,4)};for j in 0...4{s.box("steel",c,5.42+3.16*Float(j)/4,-0.33,4,0.045,0.05,0,4,skipBottom:false)}}
            }
        }
        // Yard outside the windows
        m.city(0,360,86,1,12,26,31,["brick","slab","factory"],["farglass"])
        for (x,z,w,d) in [(Float(0),Float(-95),Float(260),Float(106)),(0,95,260,106),(-86,0,88,84),(86,0,88,84)]{m.box("asphalt",x,-0.05,z,w,0.04,d,0,14)}
    }
    static func roof(_ m:Mesh){
        let n=8,p=2*W/Float(n)
        for k in 0..<n{let z = -W+Float(k)*p // saw-tooth, glass facing north
            m.quad(V3(-W,RIDGE,z),V3(W,RIDGE,z),V3(W,EAVE,z+p),V3(-W,EAVE,z+p),"rooftin",1.9);m.quad(V3(-W-0.4,RIDGE+0.15,z),V3(-W-0.4,EAVE+0.15,z+p),V3(W+0.4,EAVE+0.15,z+p),V3(W+0.4,RIDGE+0.15,z),"corr",9)
            for s in [Float(-1),1]{for j in 0..<4{let a=z+p*Float(j)/4,b=z+p*Float(j+1)/4,ha=RIDGE-(RIDGE-EAVE)*Float(j)/4,hb=max(EAVE+0.01,RIDGE-(RIDGE-EAVE)*Float(j+1)/4);if s>0{m.quad(V3(W,EAVE,a),V3(W,EAVE,b),V3(W,hb,b),V3(W,ha,a),"brick",1.4)}else{m.quad(V3(-W,EAVE,b),V3(-W,EAVE,a),V3(-W,ha,a),V3(-W,hb,b),"brick",1.4)}}}
            for j in 0...28{m.box("steel",-W+2*W*Float(j)/28,(EAVE+RIDGE)/2,z+0.03,0.05,RIDGE-EAVE,0.05,0,3)}
            m.box("steel",0,EAVE+0.04,z+0.1,2*W,0.2,0.22,0,3,skipBottom:false);m.box("steel",0,RIDGE,z+0.06,2*W,0.14,0.14,0,4,skipBottom:false)}
        // Four deep trusses carry it, on columns that stand clear of the floor
        for (z,x) in [(Float(-31.5),Float(20)),(-10.5,35.2),(10.5,35.2),(31.5,20)]{
            for y in [EAVE-2.0,EAVE-0.1]{m.box("sage",0,y,z,2*W,0.24,0.30,0.01,2.4,skipBottom:false)}
            for j in 0..<28{let a = -W+3*Float(j),up=j%2==0;m.tube("sage",V3(a,EAVE-(up ? 2.0:0.1),z),V3(a+3,EAVE-(up ? 0.1:2.0),z),0.055,seg:6,cell:3);m.box("sage",a,EAVE-1.05,z,0.09,1.8,0.09,0,3)}
            for s in [Float(-1),1]{m.tube("cream",V3(s*x,1.6,z),V3(s*x,EAVE-2.1,z),0.20,seg:16);m.tube("sage",V3(s*x,0,z),V3(s*x,1.6,z),0.205,seg:16);m.box("rubber",s*x,0.4,z,0.7,0.8,0.7,0.08,0.7);m.box("cream",s*x,EAVE-2.25,z,0.8,0.2,0.8,0.04,1,skipBottom:false)
                m.sign(Plaza.sign("col\(Int(z))\(Int(s))",{Signs.board(["A","B","C","D"][Int((z+31.5)/21+0.2)]+(s<0 ? "1":"2"),"",0xe9b12b,0x17181f,2)},[0.03,0.02,0.02]),s*x-0.35,s*x+0.35,3.0,3.18,z+0.22)}
        }
        for z in [Float(-26),-17,-5.5,5.5,17,26]{for x in [Float(-27),-18,-9,0,9,18,27]{guard hypot(x,z)<36,!(abs(x)<8 && abs(z)<6) else{continue}
            m.tube("black",V3(x,EAVE,z),V3(x,6.9,z),0.009,seg:4,cell:6);m.tube("sage",V3(x,6.9,z),V3(x,6.5,z),0.09,0.42,seg:18);m.tube("bayglow",V3(x,6.545,z),V3(x,6.53,z),0.33,seg:16,cap:true);m.lamp(x,6.35,z,[bay*15,bay*6.6,bay*5.6],0.4)}}
        // Travelling crane on yellow beams
        for x in [Float(-34.6),34.6]{m.box("yellow",x,7.6,0,0.35,0.5,20.6,0.02,1.4,skipBottom:false)};m.box("yellow",0,7.95,8.2,69.2,0.75,0.5,0.03,1.8,skipBottom:false);m.box("yellow",0,7.95,9.4,69.2,0.75,0.5,0.03,1.8,skipBottom:false);m.box("navy",13,8.5,8.8,1.8,0.8,1.7,0.05,1,skipBottom:false)
        m.panelArt(Plaza.sign("swl",{Signs.board("SAFE LOAD 5 TONS","OR ONE GOOD IDEA",0xe9b12b,0x17181f,2)},[0.04,0.02,0.02]),0,7.66,9.66,4.2,0.6)
        for x in [Float(12.4),13.6]{m.tube("steel",V3(x,8.1,8.8),V3(13,5.4,8.8),0.018,seg:5,cell:4)};m.box("orange",13,5.2,8.8,0.4,0.5,0.4,0.05,1,skipBottom:false)
        // Services
        for (y,r,c) in [(Float(8.9),Float(0.16),"inox"),(8.55,0.07,"redlead"),(8.35,0.05,"yellow")]{m.tube(c,V3(-41.4,y,41),V3(-41.4,y,-41),r,seg:10,cell:2.5);m.tube(c,V3(-41,y,41.4),V3(41,y,41.4),r,seg:10,cell:2.5)}
        m.tube("rooftin",V3(40.4,8.6,41),V3(40.4,8.6,-41),0.5,seg:20,cell:2)
    }
    /// North: the old freezer, doors open, still colder than the hall.
    static func freezer(_ m:Mesh){
        m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.12),V2(34,0.12),V2(36,0.0)],-19,19)
        m.face(0,W){s in
            for x in [Float(-7.4),7.4]{s.box("yellow",x,2.5,0.12,0.5,5.0,0.4,0.03,1);s.box("panel",x*1.62,2.55,0.45,7.0,5.1,0.32,0.08,1);for y in [Float(1.0),4.0]{s.tube("inox",V3(x*1.05,y,0.7),V3(x*1.6,y,0.7),0.06,seg:8)}}
            for k in 0..<22{let x = -6.7+Float(k)*0.64;s.box("strip",x,4.0-abs(Float(k)-11)*0.03,0.1,0.56,1.7,0.012,0,1,skipBottom:false)}
            s.box("black",0,6.0,0.35,15.0,1.6,0.08,0,2);s.sign(Plaza.sign("freezer",{Signs.board("FREEZER  -18°","HEATING OFF SINCE 1998",0xdfeaee,0x1f5f78,7)},[0.45,0.20,0.17]),-3.1,3.1,5.25,6.75,0.41)
            for x in [Float(-5.4),5.4]{s.sign(Plaza.sign("flake",{art(256,256){r in Marks.clear(r);color(0x9fe0ff).setStroke();for k in 0..<6{let p=NSBezierPath(),a=Double(k) * .pi/3;p.lineWidth=16;p.lineCapStyle = .round;p.move(to:.init(x:128,y:128));p.line(to:.init(x:128+cos(a)*104,y:128+sin(a)*104));for q in [-0.5,0.5]{p.move(to:.init(x:128+cos(a)*62,y:128+sin(a)*62));p.line(to:.init(x:128+cos(a)*62+cos(a+q)*36,y:128+sin(a)*62+sin(a+q)*36))};p.stroke()}}},[2.2,1.0,0.9]),x-0.65,x+0.65,5.35,6.65,0.42)}
            // Room behind the doors
            let z0:Float = -16;s.quad(V3(-13,0,z0),V3(13,0,z0),V3(13,5.4,z0),V3(-13,5.4,z0),"panel",1);for x in [Float(-13),13]{if x<0{s.quad(V3(x,0,0),V3(x,0,z0),V3(x,5.4,z0),V3(x,5.4,0),"panel",1)}else{s.quad(V3(x,0,z0),V3(x,0,0),V3(x,5.4,0),V3(x,5.4,z0),"panel",1)}}
            s.quad(V3(-13,5.4,z0),V3(13,5.4,z0),V3(13,5.4,0),V3(-13,5.4,0),"panel",1.4);s.quad(V3(-13,0.012,0),V3(13,0.012,0),V3(13,0.012,z0),V3(-13,0.012,z0),"frost",1)
            for x in [Float(-4.5),0,4.5]{for z in [Float(-4),-10]{s.box("iceglow",x,5.32,z,2.6,0.05,0.3,0,2,skipBottom:false);s.lamp(x,5.0,z,[ice*16,ice*11,ice*10],0.6)}}
            for k in 0..<5{for j in 0..<3{let x = -9.6+Float(k)*4.8;s.box("steel",x,0.6+Float(j)*1.5,-14.6,4.4,0.08,1.6,0,2);for i in 0..<3 where (k+j+i)%4 != 0{s.box("frost",x-1.4+Float(i)*1.35,1.05+Float(j)*1.5,-14.6,1.0,0.8,1.1,0.05,0.6)}}}
            s.panelArt(Graf.gus(0x2f6f86,1),10.2,1.0,0.62,1.5,1.5)
            // One frozen fish, one frozen skateboard
            s.box("frost",3.2,0.6,-6,1.7,1.2,1.0,0.06,0.5);s.box("coral",3.2,0.85,-5.47,0.8,0.02,0.21,0.008,1,skipBottom:false)
            s.lamp(0,4.4,2.2,[ice*13,ice*9,ice*8],1.0)
        }
    }
    static func docks(_ m:Mesh){
        m.ring("cast",[V2(Yard.edge,0),V2(Yard.edge,0.30),V2(33.6,0.30),V2(33.6,0.0)],158,202);m.ring("yellow",[V2(Yard.edge-0.003,0.22),V2(Yard.edge-0.003,0.30)],158,202)
        m.face(180,W){s in
            for (k,x) in [Float(-16),0,16].enumerated(){
                for q in [Float(-1),1]{s.box("yellow",x+q*4.2,2.45,0.15,0.4,4.9,0.4,0.02,1);s.box("rubber",x+q*3.6,0.6,0.2,0.5,1.0,0.35,0.05,1)}
                s.sign(Plaza.sign("bay\(k)",{Signs.board("BAY \(k+1)","",0xe9b12b,0x17181f,k+3)},[0.25,0.12,0.10]),x-1.6,x+1.6,5.0,5.8,0.1);s.box("amberglow",x+3.2,5.3,0.2,0.25,0.25,0.2,0.04,3);s.lamp(x,4.6,1.4,[bay*7,bay*5,bay*5],0.5)
                if k==1{ // open to the yard, with a van backed in
                    s.box("cream",x,2.1,-5.0,3.3,3.4,6.4,0.10,1);for q in [Float(-1),1]{s.box("cream",x+q*2.4,2.1,-1.9,1.6,3.2,0.08,0.02,1);s.box("redglow",x+q*1.5,0.75,-1.76,0.24,0.14,0.05,0,2)};s.box("black",x,2.1,-1.85,3.0,3.1,0.1,0,1)
                    s.panelArt(Plaza.sign("van",{Signs.board("NIGHT NOODLES","WE ALSO DELIVER",0x17181f,0xffb36a,4)},[0.05,0.04,0.05]),x-2.4,2.2,-1.84,1.5,0.5);for j in 0..<3{s.prop("cardboard_box_01",x-0.8+Float(j)*0.7,0.55,-2.1,yaw:Float(j))}
                }else{for j in 0..<16{s.box("corr",x,0.16+Float(j)*0.3,-0.55,7.0,0.28,0.06,0.02,1.2)};s.panelArt(Graf.wall(k==0 ? "DEFROST":"THAW",k==0 ? 3:2),x,1.0,-0.50,6.0,2.2)}
            }
            for (x,z,a) in [(Float(-8),Float(1.2),Float(0.3)),(-8.7,1.4,0.9),(-8.2,1.3,0.1),(8.6,1.6,0.6)]{s.prop("cardboard_box_01",x,x == -8.2 ? 0.34:0,z,yaw:a)};s.prop("hand_truck",7.6,0,1.4,yaw:-0.4);s.prop("korean_fire_extinguisher_01",10.2,0.5,0.15)
            // Forklift
            s.box("orange",8.6,0.75,4.6,1.2,0.8,1.9,0.08,0.6);s.box("black",8.6,1.25,5.2,1.1,0.4,0.7,0.06,1);for q in [Float(-0.5),0.5]{s.box("black",8.6+q,1.6,3.75,0.09,2.8,0.12,0.01,1);s.box("steel",8.6+q*0.7,0.12,3.1,0.12,0.05,1.2,0,1);for z in [Float(4.0),5.2]{s.tube("rubber",V3(8.6+q*1.05,0.3,z),V3(8.6+q*1.35,0.3,z),0.3,seg:16,cap:true);s.tube("rubber",V3(8.6+q*1.35,0.3,z),V3(8.6+q*1.05,0.3,z),0.3,seg:16,cap:true)};s.tube("black",V3(8.6+q,1.1,5.4),V3(8.6+q,2.2,5.0),0.03,seg:6)};s.box("black",8.6,2.22,4.7,1.2,0.06,1.2,0.02,1,skipBottom:false)
            for j in 0..<3{s.box("crate",8.6,0.34+Float(j)*0.42,2.9,1.1,0.40,1.0,0.01,0.5)}
        }
    }
    static func shop(_ m:Mesh){
        m.ring("cast",[V2(Yard.edge,0),V2(Yard.edge,0.24),V2(33.4,0.24),V2(33.4,0.0)],247,293)
        m.lot(270,37.2){s in let X:Float=8.7
            s.box("steel",X+2.2,3.25,0,4.4,0.26,26,0.02,1,skipBottom:false);s.box("ply",X+2.2,3.40,0,4.4,0.05,26,0,1);for k in 0...6{let z = -12.8+Float(k)*4.26;s.box("steel",X+0.1,1.6,z,0.16,3.2,0.16,0,1.4);s.box("steel",X+0.04,3.95,z,0.05,1.1,0.05,0,2)};for y in [Float(3.85),4.48]{s.tube("inox",V3(X+0.04,y,13),V3(X+0.04,y,-13),0.024,seg:7,cell:2.5)}
            s.box("ply",X+1.3,0.55,-3,0.8,1.1,6.4,0.01,0.6);s.box("deckwood",X+1.3,1.13,-3,0.96,0.07,6.6,0.01,0.6);s.box("black",X+1.5,1.35,-1.0,0.5,0.35,0.5,0.02,1)
            for k in 0..<14{let z = -7.2+Float(k)*0.66;Plaza.wall(s,X+4.6,1.2,2.6,z,z+0.40,Plaza.sign("deck\(k%6)",{Marks.deck(k%6)},[0.05,0.02,0.02]),1,uv:true)}
            for k in 0..<12{let z=3.4+Float(k)*0.62;s.box(["sage","orange","navy","cream"][k%4],X+4.2,1.05,z,0.65,2.0,0.6,0.015,0.7);s.box("black",X+3.87,1.3,z+0.2,0.012,0.12,0.03,0,1)}
            Plaza.wall(s,X-0.04,3.44,4.55,-6.5,2.5,Plaza.sign("openlate",{Signs.neon("OPEN TIL LATE",0xff7a3c,"Futura-Bold",108)},[4.5,2.4,2.1]),1,uv:true);s.lamp(X-1.2,4.0,-2,[neon*11,neon*6,neon*5.5],0.8)
            for z in [Float(-10),-6,-2,2,6,10]{s.box("bayglow",X+2.2,3.06,z,0.12,0.03,1.6,0,3,skipBottom:false);s.lamp(X+2.2,2.9,z,[bay*7,bay*3,bay*2.6],0.4)}
            // Sofas upstairs, tea downstairs, and a doll's-house skatepark on the counter
            for z in [Float(-9.5),6.0]{s.box("coral",X+1.6,3.65,z,0.9,0.45,2.2,0.12,0.6);s.box("coral",X+2.0,4.05,z,0.25,0.6,2.2,0.10,0.6)};s.prop("standing_chalkboard_01",X-0.9,0,2.4,yaw:-1.57);s.prop("metal_tool_chest",X+4.1,0,-8.6,yaw:-1.57);s.prop("plastic_monobloc_chair_01",X-0.2,0,5.5,yaw:-1.2);s.prop("plastic_monobloc_chair_01",X-0.1,0,6.8,yaw:-1.9);s.prop("ladder_sectioned_01",X+3.9,0,12.0,yaw:-1.57);s.place("bin",X-0.4,0,-7.6)
            s.box("cream",X+1.2,1.175,-4.6,0.5,0.02,0.9,0,1);s.quad(V3(X+0.98,1.187,-4.30),V3(X+1.42,1.187,-4.30),V3(X+1.42,1.25,-4.50),V3(X+0.98,1.25,-4.50),"orange",1);s.tube("mint",V3(X+1.2,1.225,-4.62),V3(X+1.2,1.225,-4.95),0.008,seg:6);s.box("deckwood",X+1.1,1.192,-4.2,0.096,0.006,0.028,0.002,1)
        }
    }
    static func hall(_ m:Mesh){
        m.ring("cast",[V2(Yard.edge,0),V2(Yard.edge,0.24),V2(33.4,0.24),V2(33.4,0.0)],76,104)
        m.face(90,W-0.03){s in
            s.sign(Plaza.sign("frozen",Marks.frozen,[0.03,0,0],kind:0),-11.4,-1.4,2.75,5.35,0)
            for (x,t,i,h) in [(Float(5.2),"COLD ONE",1,Float(2.4)),(12.6,"BAY 4",4,2.6)]{s.panelArt(Graf.wall(t,i),x,2.72,0.0,h*2.7,h)}
            s.panelArt(Graf.wall("KEEP IT ROLLING",0),1.5,0.15,0.02,9.2,2.2)
            for k in 0..<4{let f=Float(k);s.box("crate",0,0.25+f*0.25,6.0-f*0.95,22,0.5+f*0.5,0.96,0.02,0.9);s.box("boards",0,0.52+f*0.5,6.0-f*0.95+0.1,21.6,0.05,0.6,0.01,1)}
            for k in 0..<5{let x = -20+Float(k)*10;s.sign(Plaza.sign("fl\(k%3)",{Marks.banner(["LOW TIDE","HALFMOON","PIER 9"][k%3],"",[0xd9481c,0x1c6f6c,0x2b2f45][k%3],0xf3ead8,0xffb36a)},[0.05,0.02,0.02]),x-1.9,x+1.9,6.6,7.6,1.6)}
            s.prop("trashbag",9.2,1.05,5.2);s.box("orange",-4.0,0.70,5.9,0.34,0.24,0.24,0.02,1);s.prop("plastic_monobloc_chair_01",-12.4,0,5.8,yaw:0.4)
        }
        // The clock stopped at high water, 7:40
        m.face(135,48){_ in};m.face(180,W-0.05){s in s.tube("cream",V3(0,9.35,0),V3(0,9.35,0.18),0.72,seg:28,cap:true);s.tube("black",V3(0,9.35,0),V3(0,9.35,0.12),0.80,seg:28);for (a,l,w) in [(Float(230),Float(0.40),Float(0.05)),(240,0.60,0.035)]{let q=a*rad;s.tube("black",V3(0,9.35,0.20),V3(sin(q)*l,9.35+cos(q)*l,0.20),w/2,seg:5)}}
    }
    /// Eleven metres of retired decks, hung as the one that got away.
    static func fish(_ m:Mesh){
        let s=Mesh(),L:Float=11,cols=["coral","teal","cream","orange","mint","navy","yellow"]
        func R(_ t:Float)->(Float,Float){let b=sin(.pi*pow(t,0.72));return (0.42+1.45*b,0.22+0.72*b)}
        for i in 0..<15{let t=Float(i)/14*0.93+0.02,x = -L/2+t*L,r=R(t),n=16
            for k in 0..<n{let a=(Float(k)+(i%2==0 ? 0:0.5))/Float(n)*2 * .pi,y=cos(a)*r.0,z=sin(a)*r.1,nv=normalize(V3(-0.25,cos(a)/r.0,sin(a)/r.1)),tv=normalize(cross(nv,V3(0,-sin(a)*r.0,cos(a)*r.1))),u:V3=normalize(cross(tv,nv)),c=V3(x,y,z),hl:Float=0.47,hw=min(0.17,r.0 * .pi/Float(n)*0.95)
                let id=cols[(i*3+k*5+(i*k)%3)%cols.count];s.quad(c-tv*hl-u*hw+nv*0.03,c+tv*hl-u*hw,c+tv*hl+u*hw,c-tv*hl+u*hw+nv*0.03,"deckwood",0.9);s.quad(c+tv*hl-u*hw-nv*0.02,c-tv*hl-u*hw,c-tv*hl+u*hw,c+tv*hl+u*hw-nv*0.02,id,0.9)}}
        for i in 0..<14{let a=Float(i)/14*2 * .pi,x = -L/2+Float(i)/14*L*0.88+0.5,r=R(Float(i)/14*0.88+0.05);_=a;s.tube("steel",V3(x,-r.0+0.1,0),V3(x,r.0-0.1,0),0.03,seg:5,cell:3)}
        for (q,h) in [(Float(1),Float(2.0)),(-1,1.8)]{for k in 0..<4{let f=Float(k);let a=V3(L/2-0.5,q*0.1,0),e=V3(L/2+1.5+f*0.12,q*(h-f*0.42),0);for g in [Float(-0.02),0.02]{if g>0{s.quad(a+V3(0,-0.16,g),e+V3(0,-0.17,g),e+V3(0,0.17,g),a+V3(0,0.16,g),cols[k+1],0.8)}else{s.quad(e+V3(0,-0.17,g),a+V3(0,-0.16,g),a+V3(0,0.16,g),e+V3(0,0.17,g),cols[k+1],0.8)}}}}
        for z in [Float(-1),1]{s.tube("cream",V3(-4.35,0.45,z*0.72),V3(-4.35,0.45,z*0.98),0.30,seg:18,cap:true);s.tube("black",V3(-4.35,0.45,z*0.97),V3(-4.35,0.45,z*1.04),0.17,seg:16,cap:true)}
        for k in 0..<5{let x = -1.6+Float(k)*0.55;s.quad(V3(x,1.75,0),V3(x+0.5,1.8,0),V3(x+0.9,2.7-Float(k)*0.12,0),V3(x+0.55,2.75-Float(k)*0.12,0),"coral",0.8);s.quad(V3(x+0.5,1.8,0),V3(x,1.75,0),V3(x+0.55,2.75-Float(k)*0.12,0),V3(x+0.9,2.7-Float(k)*0.12,0),"coral",0.8)}
        for x in [Float(-3.6),0,3.2]{s.tube("black",V3(x,1.3,0),V3(x,4.6,0),0.02,seg:5,cell:4)}
        m.add(s,0,0,6.6,1.2);for x in [Float(-3),3]{m.lamp(x,3.8,3.4,[bay*5,bay*2.6,bay*2.4],0.5)}
    }
}
