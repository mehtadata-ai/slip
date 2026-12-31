import Cocoa
import SceneKit
/// Tideworks Quay. A round pier at the end of the promenade: open water on one side, working waterfront on the other.
/// Landmarks: lighthouse to the north-west, clock tower and ferry terminal to the north-east, boathouse to the east, night ferry to the south-west.
enum YardQuay{
    static let warm=lin(0xffc48a),X:Float=8.7,w0:Float=192,w1:Float=374
    static let plan=Yard.Plan(a:("concrete_floor_worn_001",V3(2.3,2.28,2.28),0.3125),b:("weathered_planks",V3(1.15,1.08,1.0),0.5),kind:0,slab:V2(2.5,4),puddle:0,damp:0,bump:1,albedo:V3(0.17,0.16,0.15))
    static func zones(){
        // Timber boardwalk follows the water, with the old jetty running straight across.
        Floor.zone(1,0.50,0.56);let p=NSBezierPath();p.appendArc(withCenter:.zero,radius:29.6,startAngle:90-188,endAngle:90-378,clockwise:true);p.lineWidth=9;p.stroke()
        CGRect(x:-3.4,y:-34,width:6.8,height:68).fill()
        Floor.zone(0,0.62,0.58);NSBezierPath(ovalIn:.init(x:14,y:12,width:9,height:5)).fill()
    }
    static func floor(_ a:Arena){
        for r in [25.0,33.0]{Floor.arc(0x8f9a9a,r,188,378,0.16,0.8)}
        Floor.rose(3.0,0xe6ddca,0xe85a1e,[(330,"LIGHT"),(40,"FERRY"),(90,"PIER 9"),(150,"SHOPS"),(232,"NIGHT BOAT")])
        for k in 0..<72{Floor.at(0,0,Double(k)*5){Floor.rect(0xe6ddca,0,20.6,k%9==0 ? 0.12:0.05,k%9==0 ? 1.0:0.5,0.8)}}
        for (b,t) in [(0.0,"N"),(45,"NE"),(90,"E"),(135,"SE"),(180,"S"),(225,"SW"),(270,"W"),(315,"NW")]{Floor.at(0,0,b){Floor.text(t,1.0,0xe6ddca,0,21.9)}}
        Floor.at(17.4,-19,90){Floor.text("TIDEWORKS QUAY",1.7,0xd8d3c4,0,0)};Floor.at(23,17,45){Floor.text("FERRY  QUEUE HERE",1.0,0xe9b12b,0,0);for k in 0..<4{Floor.rect(0xe9b12b,0,-1.2-Double(k)*1.0,5.0,0.08)}}
        // A message for anyone who follows the boardwalk round
        for (k,w) in ["WHAT","THE","TIDE","TAKES","IT","BRINGS","BACK"].enumerated(){Floor.at(0,0,214+Double(k)*20){Floor.text(w,0.9,0xe6ddca,0,30.2)}}
        for p in a.secrets{let b=atan2(p.x,p.y) * 180 / .pi;Floor.at(0,0,b+7){Floor.arc(0x4fbfa4,0.16,0,360,0.07,0.9,0,24);Floor.poly(0x4fbfa4,[(0.35,23.9),(0.6,24.05),(0.35,24.2)],0.9)}}
    }
    static func build(_ m:Mesh){
        // Water side: granite edge, step, railing, piles
        m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.34),V2(33.2,0.34),V2(33.2,0.18)],w0,w1);m.ring("inox",[V2(Yard.edge-0.003,0.31),V2(Yard.edge-0.003,0.343),V2(Yard.edge+0.04,0.343)],w0,w1)
        m.ring("boards",[V2(33.2,0.18),V2(35.1,0.18)],w0,w1);m.ring("granite",[V2(35.1,0.22),V2(35.4,0.22),V2(35.4,-2.6)],w0,w1)
        m.around(34.95,w0,w1,2.0){s,k in s.box("steel",0,0.76,0,0.05,1.1,0.09,0.01,2);if k%2==0{s.tube("bark",V3(0,-2.6,-0.75),V3(0,0.1,-0.75),0.19,seg:9,cap:true)}}
        for y in [Float(0.42),0.62,0.82,1.02]{m.ringTube("inox",34.95,y,w0,w1,0.008,seg:5)};m.ring("deckwood",[V2(34.86,1.30),V2(34.86,1.35),V2(35.04,1.35)],w0,w1)
        m.around(33.75,198,368,4.3,0.18){s,k in s.tube("black",V3(0,0,0),V3(0,0.34,0),0.07,seg:12,cap:true);s.tube("lampglow",V3(0,0.26,0),V3(0,0.30,0),0.072,seg:12);if k%2==0{s.lamp(0,0.28,0.2,[.zero,warm*1.0,warm*1.6],0.1)}}
        for b in [Float(206),262,318,352]{m.face(b,34.95){$0.place("lifebuoy",0.6,0.85,0.14)}};for b in [Float(218),246,276,304,340]{m.face(b,34.52){$0.place("bench",0,0.18,0)}};for b in [Float(200),232,290,346,366]{m.streetlamp(b,35.0,0.0)}
        // Land side: one long granite step, promenade, frontages
        m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.17),V2(33.1,0.17)],14,192);m.ring("paver",[V2(33.1,0.15),V2(45,0.15)],14,192);m.ringCap("granite",[V2(Yard.edge,0.17),V2(45,0.15)],14,true);m.ringCap("granite",[V2(Yard.edge,0.17),V2(45,0.15)],192,false)
        m.canopy(12,6,35.6,"steel",[13,24.5],[warm*2.5,warm*13,warm*19],[warm*2.5,warm*14,warm*20])
        lighthouse(m);terminal(m);frontage(m);ferry(m);barge(m)
        for (b,s) in [(Float(24),21),(76,34),(108,8),(134,55),(176,63)]{m.lot(b,36.4){Plaza.tree($0,X,0,4.8,s)}}
        for b in [Float(18),36,60,100,126,152,184]{m.streetlamp(b,35.2,0.02)}
        for (b,p,q) in [(Float(48),"bench",Float(36.0)),(68,"bin",36),(88,"bench",36.2),(116,"bench",36.2),(121,"bin",36),(144,"hydrant",35.6),(160,"bench",36.2)]{m.lot(b,q){$0.place(p,X,0.15,0,yaw:-.pi/2)}}
        for (a,b) in [(Float(100),Float(126)),(126,152),(152,184)]{let p={(q:Float)->V3 in V3(35.0*sin(q*rad),5.1,-35.0*cos(q*rad))};Plaza.string(m,p(a),p(b),1.0)}
        m.ring("asphalt",[V2(45,-0.02),V2(130,-0.02)],14,192,step:8,cell:12);m.ring("farwall",[V2(130,-0.06),V2(900,-0.06)],8,196,step:80,cell:300)
        m.city(20,188,66,3,16,34,77,["slab","brick","cast","factory"],["glass1","glass2","glass5"])
    }
    /// Old light on the end of the mole. The lamp still turns in the painting; here it burns steady.
    static func lighthouse(_ m:Mesh){
        m.face(330,0){s in
            s.box("oldstone",0,-0.9,-46,5.0,2.8,24,0.2,1.4);s.tube("oldstone",V3(0,-2.6,-60),V3(0,1.2,-60),7.4,6.6,seg:28,cell:1.4,cap:true)
            var y:Float=1.2;for k in 0..<6{let h:Float=3.1,r0=2.9-Float(k)*0.24;s.tube(k%2==0 ? "white":"coral",V3(0,y,-60),V3(0,y+h,-60),r0,r0-0.24,seg:30,cell:0.9);y+=h}
            s.tube("steel",V3(0,y,-60),V3(0,y+0.25,-60),2.4,2.4,seg:28,cap:true);for k in 0..<18{let a=Float(k)/18*6.283;s.box("steel",sin(a)*2.25,y+0.75,-60+cos(a)*2.25,0.05,1.0,0.05,0,3)};s.tube("beam",V3(0,y+0.5,-60),V3(0,y+2.0,-60),0.7,seg:20);for k in 0..<10{let a=Float(k)/10*6.283;s.box("steel",sin(a)*1.25,y+1.35,-60+cos(a)*1.25,0.07,2.2,0.07,0,3)}
            s.tube("coral",V3(0,y+2.4,-60),V3(0,y+3.7,-60),1.6,0.1,seg:26);s.tube("brass",V3(0,y+3.6,-60),V3(0,y+4.7,-60),0.06,seg:6);s.lamp(0,y+1.2,-56.8,[lin(0xfff0c8)*2,lin(0xfff0c8)*9,lin(0xfff0c8)*13],0.8)
            for (h,a) in [(Float(6),Float(0.2)),(11,-0.3)]{s.box("black",sin(a)*2.52,h,-60+cos(a)*2.55,0.5,0.9,0.12,0,1);s.box("farwinlit",sin(a)*2.52,h,-60+cos(a)*2.63,0.34,0.7,0.02,0,1)}
            for x in [Float(-2.1),2.1]{for k in 0..<10{s.box("steel",x,1.0,-36-Float(k)*2.2,0.05,1.0,0.05,0,2)};s.tube("inox",V3(x,1.48,-35),V3(x,1.48,-56),0.02,seg:6,cell:4)}
            // Fishing kit, a kettle, and Gus in uniform
            s.box("teal",1.4,0.8,-38.5,0.6,0.5,0.45,0.03,1);s.prop("plastic_monobloc_chair_01",0.4,0.5,-38.3,yaw:0.3);s.tube("deckwood",V3(0.9,0.6,-37.8),V3(2.6,3.4,-35.8),0.015,seg:5)
        }
        m.face(330,57.05){s in s.panelArt(Graf.gus(0x12303a,3),0,1.6,0,1.5,1.5)}
    }
    static func terminal(_ m:Mesh){
        m.lot(38,42){s in
            Plaza.facade(s,X,-11,11,0.14,6.2,6,[Plaza.Open(y0:0.3,y1:4.6,w:3.0,cols:3,rows:3)],"white","glass3","teal",depth:0.35,sill:nil);Plaza.shell(s,X,X+12,0.14,6.34,-11,11,"white")
            for z in [Float(-11.4),0]{let e=z+11.4;s.quad(V3(X-1.4,6.3,z),V3(X-1.4,6.3,e),V3(X+5,9.2,e),V3(X+5,9.2,z),"copper",1.4)};s.box("teal",X-1.4,6.25,0,0.2,0.34,22.8,0.02,2,skipBottom:false);for k in 0..<7{let z = -10.8+Float(k)*3.6;s.tube("teal",V3(X-1.2,0.15,z),V3(X-1.2,6.2,z),0.09,seg:10)}
            Plaza.wall(s,X-0.05,4.85,5.85,-7.5,3.5,Plaza.sign("ferryt",{Signs.board("FERRY TERMINAL","HARBOUR  /  ISLANDS  /  LAST BOAT 23:40",0x12404a,0xf3ead8,3)},[0.05,0.5,0.65]),1,uv:true);for z in [Float(-8),-2.7,2.7,8]{s.box("lampglow",X-0.7,6.0,z,0.3,0.03,1.2,0,3,skipBottom:false);s.lamp(X-1.8,5.2,z,[warm*0.5,warm*6,warm*8],0.4)}
            // Clock tower. Stopped at high water like every clock in this town.
            s.box("brick",X+3.2,9.5,7.6,4.6,19,4.6,0.05,1);for y in [Float(7.2),13.6,19.0]{s.box("cast",X+3.2,y,7.6,5.1,0.4,5.1,0.04,1.4)};for q in [Float(0),1]{let f=Mesh();f.tube("clockglow",V3(0,0,0),V3(0,0,0.08),1.55,seg:36,cap:true);f.tube("black",V3(0,0,-0.05),V3(0,0,0.12),1.68,seg:36);for k in 0..<12{let a=Float(k)*30*rad;f.box("black",sin(a)*1.32,cos(a)*1.32,0.10,0.09,0.24,0.02,0,2)};for (a,l,w) in [(Float(230),Float(0.85),Float(0.10)),(240,1.25,0.07)]{let z=a*rad;f.tube("black",V3(0,0,0.13),V3(sin(z)*l,cos(z)*l,0.13),w/2,seg:5)};if q==0{s.add(f,-.pi/2,X+0.88,16.4,7.6)}else{s.add(f,0,X+3.2,16.4,9.92)}}
            s.tube("copper",V3(X+3.2,19.2,7.6),V3(X+3.2,25,7.6),3.4,0.08,seg:4,cell:1.4);s.tube("brass",V3(X+3.2,24.8,7.6),V3(X+3.2,26.6,7.6),0.05,seg:6);s.lamp(X-3.0,14.4,7.6,[.zero,warm*8,warm*10],0.8)
            s.panelArt(Plaza.sign("tides",{Signs.board("HIGH WATER 7:40","LOW WATER  NOT YET",0xf2e6cf,0x17323b,8)},[0,0.05,0.07]),X-1.35,1.6,11.25,1.8,0.45)
            s.place("crate",X-0.8,0.15,9.0,yaw:0.3);s.prop("trashbag",X-0.6,0.15,-10.0)
        }
    }
    static func frontage(_ m:Mesh){
        // Rope works
        m.lot(66,43){s in Plaza.facade(s,X,-7,7,0.14,12.6,4,[Plaza.Open(y0:0.5,y1:3.4,w:2.3,cols:3,rows:3),Plaza.Open(y0:4.8,y1:7.4,w:2.0,cols:3,rows:4),Plaza.Open(y0:8.6,y1:11.0,w:2.0,cols:3,rows:4)],"brick","glass0");Plaza.shell(s,X,X+11,0.14,12.74,-7,7,"brick")
            s.box("cast",X-0.05,4.1,0,0.35,0.3,14,0.03);s.box("cast",X-0.12,12.75,0,0.5,0.35,14,0.05);for z in [Float(-7),-3.5,0,3.5,7]{s.box("brick",X-0.09,6.4,z,0.22,12.4,0.5,0.02)};Plaza.wall(s,X-0.24,11.35,12.35,-5.2,5.2,Plaza.sign("tideworks",{Signs.board("TIDEWORKS","ROPE & SAIL  /  EST. 1911",0x20323a,0xe9dcc0,1)},[0.02,0.10,0.14]),1,uv:true);s.place("fireescape",X-0.72,6.9,-1.8,yaw:-.pi/2,scale:0.72)
            for k in 0..<3{s.tube("sand",V3(X-1.2,0.15+Float(k)*0.16,4.6),V3(X-1.2,0.31+Float(k)*0.16,4.6),0.62-Float(k)*0.05,seg:20,cap:true)}}
        // Boathouse
        m.lot(91,41.5){s in Plaza.facade(s,X,-9,9,0.14,4.8,2,[Plaza.Open(y0:0.14,y1:4.2,w:6.4,cols:6,rows:4)],"corr","glass4","orange",depth:0.35,sill:nil);Plaza.shell(s,X,X+11,0.14,4.94,-9,9,"corr")
            for k in 0..<3{let z=Float(k)*6-9;s.quad(V3(X,4.94,z),V3(X,4.94,z+6),V3(X,8.2,z+0.5),V3(X,8.2,z+0.45),"corr",0.8);s.quad(V3(X,4.94,z+6),V3(X+11,4.94,z+6),V3(X+11,8.2,z+0.5),V3(X,8.2,z+0.5),"corr",1.5);s.quad(V3(X+11,4.94,z),V3(X,4.94,z),V3(X,8.2,z+0.45),V3(X+11,8.2,z+0.45),"glass4",1.5);s.box("orange",X-0.05,8.22,z+0.5,0.2,0.16,0.2)}
            Plaza.wall(s,X-0.06,5.1,7.0,-8.6,-3.2,Plaza.sign("pier9",{Signs.neon("PIER 9",0xff6a2b,"Futura-CondensedExtraBold",220)},[1.5,4.5,5.5]),1,uv:true);s.lamp(X-1.6,5.8,-5.8,[.zero,lin(0xff6a2b)*13,lin(0xff6a2b)*19],0.5);for z in [Float(-4.5),4.5]{s.lamp(X-0.8,2.4,z,[.zero,warm*11,warm*16],0.7)}
            // Upturned dinghy, half painted
            for k in 0..<10{let a=Float(k)/10 * .pi,b=Float(k+1)/10 * .pi;for (z0,z1,r0,r1) in [(Float(5.0),Float(6.4),Float(0.10),Float(0.62)),(6.4,8.4,0.62,0.66)]{s.quad(V3(X-2.0-cos(a)*r0,0.62+sin(a)*r0*0.6,z0),V3(X-2.0-cos(a)*r1,0.62+sin(a)*r1*0.6,z1),V3(X-2.0-cos(b)*r1,0.62+sin(b)*r1*0.6,z1),V3(X-2.0-cos(b)*r0,0.62+sin(b)*r0*0.6,z0),z0<6 ? "coral":"white",0.8)}};for z in [Float(5.8),8.0]{s.box("deckwood",X-2.0,0.38,z,1.5,0.08,0.1,0,1);for q in [Float(-0.6),0.6]{s.box("deckwood",X-2.0+q,0.26,z,0.08,0.24,0.08,0,1)}}
            s.place("barrel",X-1.0,0.15,-8.0,tint:V3(0.5,0.9,0.95));s.place("barrel",X-1.7,0.15,-7.7,yaw:1,tint:V3(0.5,0.9,0.95))}
        // Skate shop
        m.lot(115,42.5){s in Plaza.facade(s,X,-6,6,0.14,9.0,3,[Plaza.Open(y0:0.32,y1:3.5,w:3.5,cols:2,rows:1),Plaza.Open(y0:4.9,y1:7.6,w:2.5,cols:2,rows:2)],"plaster","glass1");Plaza.shell(s,X,X+9,0.14,9.14,-6,6,"plaster");s.box("navy",X-0.1,4.1,0,0.34,0.62,12,0.02)
            Plaza.wall(s,X-0.28,3.84,4.36,-5,5,Plaza.sign("halfmoon",{Signs.neon("HALFMOON SKATE CO.",0xfff2dc,"Futura-Bold",62)},[1.2,3.4,4.2]),1,uv:true)
            for k in 0..<3{let c=Float(k)*4-4;for i in 0..<8{let z0=c-1.75+Float(i)*0.4375;s.quad(V3(X-1.35,3.02,z0),V3(X-1.35,3.02,z0+0.4375),V3(X-0.02,3.62,z0+0.4375),V3(X-0.02,3.62,z0),i%2==0 ? "orange":"cream",1);s.quad(V3(X-1.35,2.84,z0),V3(X-1.35,2.84,z0+0.4375),V3(X-1.35,3.02,z0+0.4375),V3(X-1.35,3.02,z0),i%2==0 ? "orange":"cream",1)};s.lamp(X-0.6,2.3,c,[.zero,lin(0xffd2a0)*9,lin(0xffd2a0)*13],0.5)}
            s.quad(V3(X-0.9,5.0,6.12),V3(X-0.1,5.0,6.12),V3(X-0.1,8.2,6.12),V3(X-0.9,8.2,6.12),Plaza.sign("blade",{Signs.blade("SKATE",0x101820,0xff7a3c)},[0.9,4.0,5.0]),1,uv:Plaza.unit);s.box("black",X-0.5,6.6,6.06,0.86,3.28,0.1);s.place("cafe",X-2.2,0.15,-3.6,yaw:0.2);s.place("cafe",X-2.2,0.15,2.8,yaw:-0.3);s.prop("standing_chalkboard_01",X-2.4,0.15,5.4,yaw:-1.4)}
        // Mural hall
        m.lot(139,42.5){s in Plaza.wall(s,X,0.14,9.4,-9,9,"slab",0.9);Plaza.wall(s,X-0.03,1.2,7.2,-7,7,Plaza.sign("mural",Signs.mural,[0,0,0.004],kind:0),0.6,uv:true);Plaza.shell(s,X,X+9,0.14,9.54,-9,9,"slab");s.box("cast",X-0.1,9.5,0,0.4,0.3,18,0.04);for z in stride(from:Float(-6),through:6,by:4){s.box("black",X-0.4,7.65,z,0.7,0.06,0.3,0.01,2,skipBottom:false);s.box("lampglow",X-0.6,7.61,z,0.2,0.02,0.24,0,3,skipBottom:false);s.lamp(X-0.8,7.4,z,[.zero,lin(0xffd9a8)*10,lin(0xffd9a8)*16],0.2)}
            Plaza.wall(s,X-0.035,0.3,1.05,-6.6,-4.4,Graf.scrawl("low tide",0x62f5d0,1),1,uv:true);Plaza.wall(s,X-0.035,0.25,1.05,3.6,5.8,Graf.scrawl("miss you K",0xff8a3c,0),1,uv:true)}
        // Factory with the ghost advert and water tower
        m.lot(166,42.5){s in Plaza.facade(s,X,-9,3,0.14,10.2,3,[Plaza.Open(y0:1.0,y1:3.3,w:2.6,cols:4,rows:3),Plaza.Open(y0:4.9,y1:7.9,w:2.6,cols:4,rows:4)],"factory","glass6");Plaza.wall(s,X,0.14,10.34,3,9,"factory");Plaza.wall(s,X-0.015,2.2,7.8,3.2,8.8,Plaza.sign("ghost",Signs.ghost,[0,0.004,0.006],kind:0),0.5,uv:true);Plaza.shell(s,X,X+10,0.14,10.34,-9,9,"factory");s.box("cast",X-0.08,10.4,0,0.4,0.28,18,0.04)
            for q in [Float(-1),1]{for t in [Float(-1),1]{s.tube("steel",V3(12.6+q*1.3,10.4,-3+t*1.3),V3(12.6+q*1.0,15,-3+t*1.0),0.09,seg:6,cell:3)}};s.tube("deckwood",V3(12.6,15,-3),V3(12.6,18.6,-3),1.9,1.85,seg:20,cell:1.5);s.tube("steel",V3(12.6,18.6,-3),V3(12.6,19.9,-3),2.0,0.05,seg:20);let e=Mesh();e.panelArt(Graf.wall("SLIP",4),0,0,0,2.8,1.4);s.add(e,-.pi/2,10.66,16.1,-3)
            s.place("car",X-2.4,0.15,-4.6,yaw:0.03);s.place("utility",X-0.35,0.15,2.6,yaw:-.pi/2)
            Plaza.wall(s,X-0.02,0.4,2.0,-8.7,-5.6,Graf.wall("PIER 9",2),0.6,uv:true)}
    }
    /// White night ferry on her berth, bow ramp facing the pier.
    static func ferry(_ m:Mesh){m.face(234,54){s in
        func hull(_ y0:Float,_ y1:Float,_ g:Float,_ c:String){let n=20;func p(_ k:Int,_ y:Float)->V3{let a=Float(k)/Float(n)*2 * .pi,sx=cos(a),sz=sin(a);return V3((abs(sx)>0 ? (sx>0 ? 1:-1)*pow(abs(sx),0.55):0)*(15+g),y,(abs(sz)>0 ? (sz>0 ? 1:-1)*pow(abs(sz),0.75):0)*(4.6+g))}
            for k in 0..<n{s.quad(p(k+1,y0),p(k,y0),p(k,y1),p(k+1,y1),c,1.4)}}
        hull(-2.2,-0.6,-0.4,"redlead");hull(-0.6,-0.4,-0.3,"white");hull(-0.4,1.7,-0.2,"teal");hull(1.7,2.1,0,"white")
        s.box("deckwood",0,1.95,0,26,0.12,8.4,0,1.6);s.box("white",0,3.4,0,21,2.6,7.0,0.25,1.2);s.box("white",0,6.0,-0.3,15,2.3,5.6,0.25,1.2);s.box("deckwood",0,4.76,0,22,0.10,8.0,0,1.8,skipBottom:false);s.box("white",0,7.9,-0.3,5,1.6,4.6,0.2,1)
        for (y0,y1,w,z,n) in [(Float(2.9),Float(4.1),Float(19.6),Float(3.52),12),(5.5,6.6,13.8,2.52,9)]{for k in 0..<n{let x = -w/2+w*(Float(k)+0.5)/Float(n);s.sign("farwinlit",x-w/Float(n)*0.34,x+w/Float(n)*0.34,y0,y1,z)}};s.sign("farglass",-2.2,2.2,7.7,8.5,2.02)
        s.tube("coral",V3(4.6,7.0,-0.6),V3(5.0,10.4,-0.6),0.95,0.85,seg:20,cap:true);s.tube("black",V3(4.93,9.8,-0.6),V3(5.02,10.5,-0.6),0.97,0.87,seg:20,cap:true);s.tube("white",V3(-1,8.6,-0.4),V3(-1,13,-0.4),0.09,seg:7);s.box("redglow",-1,13.1,-0.4,0.2,0.2,0.2,0,3)
        for k in 0...16{let x = -10.4+Float(k)*1.3;s.box("white",x,5.35,3.9,0.05,1.0,0.05,0,2)};s.tube("white",V3(-10.6,5.85,3.9),V3(10.6,5.85,3.9),0.03,seg:6,cell:3)
        s.sign(Plaza.sign("nferry",{Signs.neon("NIGHT FERRY",0xf3ead8,"DINCondensed-Bold",200)},[0.02,0.8,1.1]),-4.2,4.2,-0.1,1.9,4.55)
        for x in [Float(-7),0,7]{s.lamp(x,3.0,6.6,[.zero,warm*4,warm*5],0.5)};for x in [Float(-11),11]{s.rope("sand",V3(x,1.6,3.6),V3(x*1.05,0.4,18.8),0.8,0.04,8)}
        // Gangway
        s.quad(V3(6.9,0.5,18.3),V3(9.1,0.5,18.3),V3(9.1,2.0,4.4),V3(6.9,2.0,4.4),"boards",0.8);for x in [Float(6.9),9.1]{s.tube("inox",V3(x,1.5,18.3),V3(x,3.0,4.4),0.025,seg:6,cell:3);for k in 0..<7{let t=Float(k)/6;s.box("inox",x,1.0+1.5*t,18.3-13.9*t,0.04,1.0,0.04,0,3)}}
        s.panelArt(Plaza.sign("gate23",{Signs.board("LAST BOAT 23:40","NO BOARDS ON THE DECK. BOARDS OK ON THE DECK",0x12404a,0xffb36a,3)},[0.03,0.3,0.4]),8,2.5,18.3,2.6,0.65);for x in [Float(6.7),9.3]{s.tube("steel",V3(x,0.2,18.25),V3(x,3.2,18.25),0.04,seg:7)}
    }}
    static func barge(_ m:Mesh){
        YardSlipway.crane(m,284,56)
        m.face(262,72){s in s.box("cream",0,-0.9,0,8,1.3,3.0,0.35,1.5);s.box("mint",0,-0.35,0,8.08,0.16,3.08,0.05,2);s.box("cream",-0.8,0.9,0,2.6,2.0,2.0,0.12,1.2);s.sign("farglass",-1.8,0.2,1.0,1.6,1.02);s.tube("inox",V3(-0.8,1.9,0),V3(-0.8,5,0),0.04,seg:6);s.box("redglow",-0.8,5.05,0,0.1,0.1,0.1,0,3)}
        for (b,r,c) in [(Float(306),Float(64),"redglow"),(350,58,"greenglow"),(246,96,"redglow")]{m.face(b,r){s in s.tube(c=="redglow" ? "coral":"sage",V3(0,-1.8,0),V3(0,0.2,0),0.8,0.5,seg:14,cap:true);s.tube("steel",V3(0,0.2,0),V3(0,1.8,0),0.2,0.06,seg:6);s.box(c,0,1.95,0,0.2,0.25,0.2,0,2)}}
    }
}
