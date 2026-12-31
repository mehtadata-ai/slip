import Cocoa
import SceneKit
/// Ninth & Canal. A round city plaza closed to traffic, where four streets meet under the elevated railway.
/// Landmarks: theatre to the north, bank behind the railway to the east, glass tower and ribbon sculpture to the south, tenements to the west.
enum YardCanal{
    static let warm=lin(0xffc48a),cool=lin(0xdcecff),X:Float=8.7
    static let plan=Yard.Plan(a:("square_concrete_pavers",V3(1.02,0.96,0.88),0.36),b:("concrete_wall_007",V3(0.62,0.66,0.72),0.42),kind:2,slab:V2(2.4,2.4),puddle:0.0,damp:0.02,bump:1,albedo:V3(0.2,0.18,0.16))
    static func zones(){
        // Granite bands: two rings and four spokes pointing down the streets.
        func ring(_ r:Double,_ w:Double){let p=NSBezierPath();p.appendArc(withCenter:.zero,radius:r,startAngle:0,endAngle:360);p.lineWidth=w;p.stroke()}
        Floor.zone(1,0.52,0.52);ring(24,1.6);ring(12,0.9);ring(33,3.0);for b in [45.0,135,225,315]{Floor.at(0,0,b){CGRect(x:-0.8,y:12,width:1.6,height:22).fill()}};NSBezierPath(ovalIn:.init(x:-3.2,y:-3.2,width:6.4,height:6.4)).fill()
        Floor.zone(0,0.62,0.6);NSBezierPath(ovalIn:.init(x:16,y:14,width:7,height:4)).fill()
    }
    static func floor(_ a:Arena){
        // Street league court: flat colour under the lines, already half skated away.
        for (b0,b1,c) in [(8.0,37.0,0xd8551f),(98,127,0x2f8f86),(188,217,0x2f5d8f),(278,307,0xd9a13a)]{let p=NSBezierPath();p.appendArc(withCenter:.zero,radius:18,startAngle:90-b0,endAngle:90-b1,clockwise:true);p.lineWidth=10;color(c).withAlphaComponent(0.62).setStroke();p.stroke()}
        Floor.arc(0xf3ead8,13,0,360,0.10);Floor.arc(0xf3ead8,23,0,360,0.10)
        for (b,t) in [(45.0,"NINTH ST"),(225,"NINTH ST"),(135,"CANAL ST"),(315,"CANAL ST")]{Floor.at(0,0,b){Floor.text(t,1.7,0xf3ead8,0,25.6);for k in -4...4{Floor.rect(0xf3ead8,Double(k)*1.1,29.8,0.55,2.6)}}}
        Floor.rose(2.3,0xf3ead8,0xd8551f,[(0,"THEATRE"),(90,"BANK"),(180,"TOWER"),(270,"LAUNDRY")])
        Floor.at(0,-20.2,0){Floor.text("NO CARS TODAY",1.5,0xf3ead8,0,0)}
        // Chalk left by kids: hopscotch, and a sun
        for k in 0..<8{let y=17.0+Double(k)*0.62,two=k==2||k==5;for x in two ? [-0.32,0.32]:[0.0]{let p=NSBezierPath(rect:.init(x:-9+x-0.3,y:y,width:0.6,height:0.58));p.lineWidth=0.05;color([0xffb3c8,0x9fe0ff,0xfff2b8][k%3]).setStroke();p.stroke()}}
        Floor.arc(0xfff2b8,0.6,0,360,0.06,1,-12,20);for k in 0..<10{Floor.at(-12,20,Double(k)*36){Floor.rect(0xfff2b8,0,0.95,0.05,0.35)}}
        for p in a.secrets{let b=atan2(p.x,p.y) * 180 / .pi;Floor.at(0,0,b+7){Floor.arc(0x4fbfa4,0.16,0,360,0.07,0.9,0,24);Floor.poly(0x4fbfa4,[(0.35,23.9),(0.6,24.05),(0.35,24.2)],0.9)}}
    }
    static func build(_ m:Mesh){
        // Seat wall with gaps at the streets, then pavement
        for q in 0..<4{let c=Float(q)*90;m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.42),V2(33.3,0.42),V2(33.3,0.14)],c-36,c+36);m.ring("deckwood",[V2(32.85,0.425),V2(32.85,0.47),V2(33.2,0.47),V2(33.2,0.425)],c-30,c-12);m.ring("deckwood",[V2(32.85,0.425),V2(32.85,0.47),V2(33.2,0.47),V2(33.2,0.425)],c+12,c+30)
            m.ring("flagstone",[V2(33.3,0.14),V2(46,0.14)],c-36,c+36);m.ringCap("granite",[V2(Yard.edge,0.42),V2(33.3,0.42)],c-36,true);m.ringCap("granite",[V2(Yard.edge,0.42),V2(33.3,0.42)],c+36,false);m.ringCap("granite",[V2(33.3,0.14),V2(46,0.14)],c-36,true);m.ringCap("granite",[V2(33.3,0.14),V2(46,0.14)],c+36,false)}
        for q in 0..<4{street(m,45+Float(q)*90,q)}
        m.canopy(22.5,8,35.0,"sage",[12.5,23.5],[warm*4,warm*13,warm*19],[warm*4,warm*14,warm*20])
        theatre(m);bank(m);plaza(m);tenements(m);railway(m);furniture(m)
        m.ring("asphalt",[V2(46,-0.04),V2(150,-0.04)],0,360,step:8,cell:12);m.ring("farwall",[V2(150,-0.06),V2(900,-0.06)],0,360,step:80,cell:300)
        // City behind the frontages
        // The north-west stays low, so the evening sun reaches the plaza.
        m.city(322,350,64,2,6,10,71,["brick","factory"],["dglass0","dglass3"])
        for q in 0..<4{let c=Float(q)*90;m.city(q==0 ? -8:c-34,q==3 ? c+26:c+30,62,3,q==0 ? 18:26,q==0 ? 30:48,50+q,["slab","stone","brick","factory"],["dglass0","dglass1","dglass2"])}
    }
    static func block(_ s:Mesh,_ z0:Float,_ z1:Float,_ h:Float,_ wall:String,_ g:String,_ bays:Int,_ up:Float,_ rows:[Plaza.Open]){Downtown.block(s,z0,z1,0,h,wall,g,bays,up,rows)}
    static func street(_ m:Mesh,_ b:Float,_ q:Int){
        m.face(b,33.0){s in
            s.box("asphalt",0,-0.01,-46,11.6,0.05,92,0,1.6);for x in [Float(-1),1]{s.box("granite",x*5.95,0.08,-46,0.34,0.17,92,0.02,2);s.box("flagstone",x*8.0,0.07,-46,3.8,0.15,92,0,2)}
            for k in 0..<12{s.box("yellow",0,0.02,-7-Float(k)*6.5,0.12,0.006,3,0,3)};for k in 0..<9{s.box("cream",-4.8+Float(k)*1.2,0.02,-3.2,0.6,0.006,2.6,0,1)}
            // Closed for the day
            for x in [Float(-4.2),-1.4,1.4,4.2]{s.place("barrier",x,0.01,-1.75)};let on=q%2==0
            s.rope("steel",V3(-9.6,8.8,-6),V3(-3.6,7.4,-6),0.2,0.014,5);s.rope("steel",V3(9.6,8.8,-6),V3(3.6,7.4,-6),0.2,0.014,5)
            s.box("black",0,6.6,-6.04,7.4,1.75,0.05,0,2);s.sign(Plaza.sign("closed",{Marks.banner("ROAD CLOSED","SATURDAY STREET LEAGUE / 7 TO LATE",0xe9b12b,0x17181f,0xd9481c)},[0.03,0.10,0.13]),-3.6,3.6,5.8,7.4,-6)
            // Signals and names
            for x in [Float(-1),1]{s.tube("steel",V3(x*6.6,0.14,-4.2),V3(x*6.6,5.9,-4.2),0.08,0.06,seg:10);s.tube("steel",V3(x*6.6,5.6,-4.2),V3(x*3.4,5.85,-4.2),0.05,0.035,seg:8)
                s.box("yellow",x*4.0,5.35,-4.2,0.34,0.98,0.26,0.03,2,skipBottom:false);for (j,g) in ["redglow","amberglow","greenglow"].enumerated(){let lit=(on && j==2)||(!on && j==1),y=5.66-Float(j)*0.31;s.tube("black",V3(x*4.0,y,-4.07),V3(x*4.0,y,-3.96),0.125,seg:14);s.tube(lit ? g:"rubber",V3(x*4.0,y,-4.08),V3(x*4.0,y,-4.055),0.105,seg:14,cap:true)}
                s.sign(Plaza.sign(on ? "ninthst":"canalst",{Signs.board(on ? "NINTH ST":"CANAL ST","",0x1d5c4c,0xf3ead8,1)},[0,0.07,0.10]),x*5.2-0.62,x*5.2+0.62,5.86,6.17,-4.14)}
            var d=Dice(60+q);let mats=["brick","stone","slab","factory"]
            for k in 0..<5{for x in [Float(-1),1]{let h=d.range(13,40),z = -20-Float(k)*15.5,c=x*17.2;s.box(mats[(k+q+(x>0 ? 1:0))%4],c,h/2,z,14.2,h,14.8,0,3.4);let e=c-x*7.16,g="dglass\(k%4)"
                for y in stride(from:Float(0.6),to:h-2,by:3.4){if x<0{s.quad(V3(e,y,z+6.8),V3(e,y,z-6.8),V3(e,y+2.1,z-6.8),V3(e,y+2.1,z+6.8),g,3)}else{s.quad(V3(e,y,z-6.8),V3(e,y,z+6.8),V3(e,y+2.1,z+6.8),V3(e,y+2.1,z-6.8),g,3)};if k==0{s.quad(V3(c-6.6,y,z+7.46),V3(c+6.6,y,z+7.46),V3(c+6.6,y+2.1,z+7.46),V3(c-6.6,y+2.1,z+7.46),g,2)}}}}
            s.box("bulb",0,5.5,-22,0.2,0.2,0.2,0,3);for z in [Float(-12),-34]{s.lamp(0,6,z,[warm*3,warm*16,warm*22],0.5)}
            s.place("car",4.6,0.01,-17,yaw:0.02);if q%2==0{s.place("car",-4.7,0.01,-27,yaw:3.1)};s.place("manhole",2.2,-0.03,-9)
        }
    }
    static func theatre(_ m:Mesh){m.lot(0,41,0.0){s in let g="dglass2"
        block(s,-13,13,15,"brick",g,7,18,[Plaza.Open(y0:6.4,y1:9.0,w:1.7,cols:2,rows:3),Plaza.Open(y0:10.4,y1:13.2,w:1.7,cols:2,rows:3)])
        for k in 0..<5{let z = -4.4+Float(k)*2.2;Plaza.wall(s,X-0.03,0.16,3.0,z-0.95,z+0.95,g,1.2);for q in [Float(-0.95),0,0.95]{s.box("orange",X-0.06,1.6,z+q,0.05,2.9,0.05,0,1.5)}}
        for z in [Float(-10),-7.8,7.8,10]{Plaza.wall(s,X-0.02,0.7,2.7,z-0.7,z+0.7,Plaza.sign("poster\(Int(abs(z))%3)",{Signs.poster(Int(abs(z))%3)},[0.02,0.12,0.16],kind:0),0.6,uv:true)}
        s.box("cream",X-1.3,3.95,0,2.6,1.05,12.4,0.04,0.8,skipBottom:false);for y in [Float(3.40),4.50]{s.box("orange",X-1.3,y,0,2.66,0.08,12.46,0.01,2,skipBottom:false)}
        Plaza.wall(s,X-2.615,3.5,4.42,-5.6,5.6,Plaza.sign("tonight",{Signs.board("TONIGHT  FOUR WHEELS","A FILM ABOUT FALLING OFF",0xfff3d6,0x23201c,0)},[0.30,1.5,1.9]),1,uv:true)
        s.sign(Plaza.sign("tonight2",{Signs.board("LAST SHOW 23:10","",0xfff3d6,0x23201c,0)},[0.30,1.5,1.9]),X-2.5,X-0.1,3.6,4.3,6.215)
        for a in 0..<5{for b in 0..<20{s.box("bulb",X-2.3+Float(a)*0.5,3.34,-5.8+Float(b)*0.61,0.07,0.05,0.07,0.01,3,skipBottom:false)}};for z in [Float(-4.4),-1.5,1.5,4.4]{s.lamp(X-1.4,3.1,z,[warm*5,warm*12,warm*17],0.6)}
        // Blade sign, tall enough to steer by
        s.box("black",X-0.7,12.0,8.4,0.5,14,2.5,0.04,2);let blade=Plaza.sign("merid",{Signs.blade("MERIDIAN",0x5d1a1a,0xffd98a)},[0.8,3.2,4.0]);Plaza.wall(s,X-0.96,5.2,18.8,7.3,9.5,blade,1,uv:true)
        for f in [Float(-1),1]{let z=8.4+f*1.26;if f>0{s.quad(V3(X-0.95,5.2,z),V3(X-0.45,5.2,z),V3(X-0.45,18.8,z),V3(X-0.95,18.8,z),"redlead",1)}else{s.quad(V3(X-0.45,5.2,z),V3(X-0.95,5.2,z),V3(X-0.95,18.8,z),V3(X-0.45,18.8,z),"redlead",1)}}
        for y in stride(from:Float(5.2),through:18.8,by:0.5){for z in [Float(7.2),9.6]{s.box("bulb",X-0.98,y,z,0.08,0.09,0.09,0,3)}};s.lamp(X-2.2,9,8.4,[lin(0xffb45e)*4,lin(0xffb45e)*13,lin(0xffb45e)*18],0.8);s.lamp(X-2.2,15,8.4,[lin(0xffb45e)*4,lin(0xffb45e)*13,lin(0xffb45e)*18],0.8)
        // Somebody lost a board on the marquee
        s.box("mint",X-1.6,4.56,-4.2,0.2,0.02,0.8,0.008,1);s.prop("trashbag",X-1.2,0.14,-9.0)
    }}
    static func bank(_ m:Mesh){m.lot(90,43,0){s in
        for k in 0..<4{let f=Float(k);s.box("stone",X-0.95+f*0.32,0.14+(f+1)*0.08,0,0.34,(f+1)*0.16,17,0.012,0.6)};s.box("stone",X+1.4,0.45,0,2.6,0.64,17.2,0,0.8)
        for k in 0..<7{let z = -7.2+Float(k)*2.4;s.box("stone",X+0.45,0.92,z,0.95,0.3,0.95,0.02,0.6);s.tube("stone",V3(X+0.45,1.05,z),V3(X+0.45,8.6,z),0.42,0.34,seg:20,cell:0.7);s.tube("stone",V3(X+0.45,8.6,z),V3(X+0.45,8.9,z),0.34,0.52,seg:20);s.box("stone",X+0.45,9.0,z,1.05,0.2,1.05,0.02,1,skipBottom:false)}
        s.box("stone",X+0.7,9.75,0,1.8,1.35,17.8,0.06,0.9,skipBottom:false);Plaza.wall(s,X-0.22,9.25,10.25,-5.4,5.4,Plaza.sign("trust",{Signs.neon("HARBOR TRUST",0x2b2a26,"Didot-Bold",112)},[0,0,0],kind:0),0.8,uv:true)
        let P=Mesh();P.quad(V3(X-0.15,10.4,-8.9),V3(X-0.15,10.4,8.9),V3(X-0.15,13.2,0.02),V3(X-0.15,13.2,-0.02),"stone",1);for q in [Float(-1),1]{let a=V3(X-0.4,10.45,q*9.2),b=V3(X-0.4,13.4,0),c=V3(X+2,13.4,0),d=V3(X+2,10.45,q*9.2);if q>0{P.quad(a,d,c,b,"copper",1.4)}else{P.quad(d,a,b,c,"copper",1.4)}};s.add(P,0,0,0,0)
        Plaza.wall(s,X+2.6,0.75,9.0,-8.6,8.6,"stone",1);for k in 0..<6{let z = -6+Float(k)*2.4,door=k==2||k==3;Plaza.wall(s,X+2.55,door ? 0.78:2.0,7.4,z-0.8,z+0.8,"dglass1",1.2);for q in [Float(-0.8),0,0.8]{s.box("brass",X+2.52,4.1,z+q,0.05,6.6,0.05,0,1.5)}}
        for z in [Float(-4.8),4.8]{s.box("lampglow",X+2.4,3.2,z,0.16,0.4,0.16,0.02,3);s.lamp(X+1.9,3.2,z,[warm*4,warm*9,warm*14],0.4)};s.lamp(X+1.4,8.0,-3,[warm*4,warm*12,warm*18],0.8);s.lamp(X+1.4,8.0,3,[warm*4,warm*12,warm*18],0.8)
        Plaza.wall(s,X-0.02,0.32,1.24,-10.32,-9.40,Graf.gus(0x2b2a26,2),1,uv:true)
        s.box("stone",X+9,17,0,12.6,20,17.4,0,3);for y in stride(from:Float(12),to:26,by:3.3){Plaza.wall(s,X+2.64,y,y+2,-8,8,"dglass1",3)}
        for (a,b) in [(Float(-14),Float(-9.2)),(9.2,14)]{block(s,a,b,11,"stone","dglass3",1,20,[Plaza.Open(y0:0.6,y1:3.8,w:2.4,cols:2,rows:3),Plaza.Open(y0:5.4,y1:8.6,w:2.0,cols:2,rows:3)])}
    }}
    static func plaza(_ m:Mesh){
        // Glass tower, ribbon sculpture, steps
        m.face(180,0){s in
            s.box("dtower",0,29,-66,24,58,22,0,6);for y in stride(from:Float(0.3),to:56,by:3.4){s.quad(V3(-11.8,y,-54.9),V3(11.8,y,-54.9),V3(11.8,y+3.0,-54.9),V3(-11.8,y+3.0,-54.9),"dglass0",3);s.box("inox",0,y+3.2,-54.88,24,0.10,0.14,0,5,skipBottom:false);for q in [Float(-1),1]{let x=q*12.1;if q>0{s.quad(V3(x,y,-55.4),V3(x,y,-76.6),V3(x,y+3,-76.6),V3(x,y+3,-55.4),"dglass0",5)}else{s.quad(V3(x,y,-76.6),V3(x,y,-55.4),V3(x,y+3,-55.4),V3(x,y+3,-76.6),"dglass0",5)}}}
            for k in 0...12{s.box("inox",-12+Float(k)*2,29,-54.84,0.07,58,0.16,0,8)};s.box("mintglow",0,58.3,-55,24,0.5,0.4,0,4)
            s.box("cream",0,4.3,-52.6,13,0.3,5.4,0.04,1.4,skipBottom:false);for x in [Float(-5.8),5.8]{s.tube("inox",V3(x,0.14,-50.4),V3(x,4.2,-50.4),0.09,seg:12)};for x in [Float(-4),0,4]{s.box("lampglow",x,4.13,-51.6,1.2,0.02,0.3,0,3,skipBottom:false);s.lamp(x,3.9,-51.4,[warm*4,warm*12,warm*17],0.5)}
            for k in 0..<3{let f=Float(k);for x in [Float(-9.5),9.5]{s.box("granite",x,0.30+f*0.18,-40-f*0.55,8,0.32+f*0.36,0.56,0.02,0.7)}}
            let c=V3(0,4.4,-43.5);var last=c+V3(0,3.8,0);for k in 1...48{let a=Float(k)/48*12.566,r=3.6-Float(k)*0.05;let p=c+V3(cos(a)*r*0.8,cos(a*0.5)*3.8,sin(a)*r*0.8);s.tube("mint",last,p,0.24,seg:10,cell:2);last=p};s.box("granite",0,0.4,-43.5,4,0.6,4,0.04,0.8);for x in [Float(-2.6),2.6]{s.lamp(x,1.0,-41.0,[cool*3,cool*14,cool*20],0.4)}
        }
        m.lot(163,37){s in // noodle cart
            s.box("orange",7.5,0.85,0,1.1,1.1,2.2,0.05,0.5);s.box("inox",7.45,1.44,0,1.3,0.06,2.4,0.01,0.8);for z in [Float(-0.8),0.8]{s.tube("rubber",V3(6.9,0.42,z),V3(7.0,0.42,z),0.27,seg:18,cap:true);s.tube("rubber",V3(7.0,0.42,z),V3(6.9,0.42,z),0.27,seg:18,cap:true)}
            for (x,z) in [(Float(6.95),Float(-1.05)),(8.05,-1.05),(6.95,1.05),(8.05,1.05)]{s.tube("inox",V3(x,1.4,z),V3(x,2.6,z),0.02,seg:7)};for k in 0..<8{let z = -1.2+Float(k)*0.3;s.quad(V3(6.5,2.55,z),V3(6.5,2.55,z+0.3),V3(7.5,2.95,z+0.3),V3(7.5,2.95,z),k%2==0 ? "cream":"orange",1);s.quad(V3(6.5,2.38,z),V3(6.5,2.38,z+0.3),V3(6.5,2.55,z+0.3),V3(6.5,2.55,z),k%2==0 ? "cream":"orange",1)}
            Plaza.wall(s,6.93,0.75,1.32,-1,1,Plaza.sign("noodle",{Signs.board("NIGHT NOODLES","OPEN WHEN DARK",0x17181f,0xffb36a,4)},[0.05,0.5,0.65]),1,uv:true);s.box("bulb",7.4,2.35,0,0.12,0.14,0.12,0.03,3,skipBottom:false);s.lamp(7.0,2.2,0,[warm*4,warm*9,warm*14],0.3)
            s.place("cafe",6.4,0.14,3.6,yaw:0.4);s.place("cafe",7.6,0.14,-3.8,yaw:1.4);s.prop("standing_chalkboard_01",6.4,0.14,2.0,yaw:-1.4);s.place("bin",8.6,0.14,2.4)}
        for (b,r) in [(Float(150),Float(38)),(172,38),(188,38),(204,37),(212,40)]{m.lot(b,r){Plaza.tree($0,8.7,0,5.2,Int(b)*3+1)}}
        for (a,b) in [(Float(150),Float(172)),(172,188),(188,204)]{let p={(q:Float)->V3 in V3(38*sin(q*rad),4.6,-38*cos(q*rad))};Plaza.string(m,p(a),p(b),0.8)}
    }
    static func tenements(_ m:Mesh){m.lot(270,41){s in
        block(s,-13,-1.5,14.4,"brick","dglass3",4,0.6,[Plaza.Open(y0:0.4,y1:3.2,w:2.1,cols:2,rows:1),Plaza.Open(y0:4.8,y1:6.9,w:1.3,cols:1,rows:2),Plaza.Open(y0:8.1,y1:10.2,w:1.3,cols:1,rows:2),Plaza.Open(y0:11.4,y1:13.4,w:1.3,cols:1,rows:2)])
        block(s,-1.5,6.5,18,"factory","dglass2",2,14,[Plaza.Open(y0:0.4,y1:3.4,w:3.2,cols:3,rows:1),Plaza.Open(y0:5.0,y1:7.6,w:2.8,cols:3,rows:2),Plaza.Open(y0:9.0,y1:11.6,w:2.8,cols:3,rows:2),Plaza.Open(y0:13.0,y1:16.2,w:2.8,cols:3,rows:2)])
        s.place("fireescape",X-0.72,6.9,-10,yaw:-.pi/2,scale:0.72);s.place("fireescape",X-0.72,6.9,-4.8,yaw:-.pi/2,scale:0.72);s.place("aircon",X-0.2,8.4,-7.4,yaw:-.pi/2)
        Plaza.wall(s,X-0.06,3.5,4.5,-11.4,-5.4,Plaza.sign("wash2",{Signs.neon("COIN LAUNDRY",0x8fd8ff,"Futura-Bold",112)},[1.2,3.4,4.2]),1,uv:true);s.lamp(X-1.3,3.8,-8.4,[lin(0x8fd8ff)*3,lin(0x8fd8ff)*10,lin(0x8fd8ff)*14],0.6)
        s.box("navy",X-0.6,3.65,2.5,1.2,0.12,7.6,0.02,1,skipBottom:false);Plaza.wall(s,X-0.05,3.78,4.7,-0.6,5.6,Plaza.sign("halfd",{Signs.board("HALFMOON SKATE CO.","DOWNTOWN",0x101820,0xff7a3c,3)},[0.1,0.7,0.9]),1,uv:true);for z in [Float(-10),-6,0.5,4.5]{s.lamp(X-1.0,2.4,z,[warm*4,warm*8,warm*12],0.6)}
        // Building site on the corner lot, hoarding covered in paint
        s.box("ply",X-0.7,1.35,10.6,0.06,2.4,7.6,0,0.6);s.box("cream",X-0.76,2.55,10.6,0.10,0.14,7.6,0,1);for (z,t,i) in [(Float(9.0),"NO CARS",0),(12.4,"LATE",6)]{Plaza.wall(s,X-0.74,0.35,2.2,z-1.75,z+1.6,Graf.wall(t,i),0.6,uv:true)}
        for k in 0..<4{let z=7.0+Float(k)*2.4;for x in [X,X+1.4]{s.tube("inox",V3(x,0.1,z),V3(x,15,z),0.028,seg:7,cell:3)}};for h in 0..<5{let y=3.0+Float(h)*2.4;s.box("deckwood",X+0.7,y,10.6,1.4,0.06,7.6,0,1.2,skipBottom:false);for q in [Float(0.55),1.05]{s.tube("inox",V3(X,y+q,14.3),V3(X,y+q,7.0),0.02,seg:6,cell:4)};s.box("cast",X+5,y+0.2,10.6,7,0.3,7.6,0,1.8,skipBottom:false);s.tube("yellow",V3(X-0.02,y,7.0),V3(X-0.02,y+2.4,9.4),0.02,seg:5,cell:4)};Plaza.wall(s,X-0.07,5.5,10.2,8.4,13.2,"net",1.2)
        s.prop("trashbag",X-1.0,0.14,-1.3);s.prop("trashbag",X-0.7,0.14,-0.9,yaw:1.4);s.place("bench",X-1.6,0.14,-3.4,yaw:-.pi/2)
    }}
    /// Truss bridge carrying the elevated line past the bank. Its feet stand outside the plaza.
    static func railway(_ m:Mesh){
        let x:Float=28.0,Y:Float=7.0
        for z in [Float(-66),-24.8,24.8,66]{for q in [Float(-2.6),2.6]{m.box("sage",x+q,Y/2,z,0.7,Y,0.7,0.03,0.9);m.box("cast",x+q,0.5,z,1.3,1.0,1.3,0.05);for k in 0..<10{m.tube("inox",V3(x+q-0.36,1.4+Float(k)*0.55,z),V3(x+q-0.375,1.4+Float(k)*0.55,z),0.025,seg:6,cap:true)}};m.box("sage",x,Y-0.5,z,6.6,0.9,0.8,0.02,1,skipBottom:false);m.tube("sage",V3(x-2.6,1.6,z),V3(x+2.6,Y-0.9,z),0.09,seg:7);m.tube("sage",V3(x+2.6,1.6,z),V3(x-2.6,Y-0.9,z),0.09,seg:7)}
        for q in [Float(-3.1),3.1]{ // side trusses
            m.box("sage",x+q,Y+0.25,0,0.34,0.7,132,0.02,1.8,skipBottom:false);m.box("sage",x+q,Y+3.6,0,0.30,0.36,48,0.02,1.8,skipBottom:false)
            for k in 0..<12{let a = -24+Float(k)*4,up=k%2==0;m.tube("sage",V3(x+q,Y+(up ? 0.5:3.5),a),V3(x+q,Y+(up ? 3.5:0.5),a+4),0.11,seg:6,cell:2);if k>0{m.box("sage",x+q,Y+2,a,0.14,3.1,0.16,0,2)};for y in [Y+0.55,Y+3.45]{m.box("sage",x+q-(q<0 ? 0.2:-0.2),y,a,0.04,0.7,0.9,0,2)}}}
        for k in -32...32{m.box("deckwood",x,Y+0.55,Float(k)*2,6.0,0.16,0.7,0,2.4,skipBottom:false)};for q in [Float(-1.9),-0.6,0.6,1.9]{m.box("steel",x+q,Y+0.70,0,0.07,0.12,132,0,5)}
        // The 9 train, stopped for a red signal since 7:40
        for c in 0..<3{let z = -14+Float(c)*15.6;m.box("cream",x-1.25,Y+2.0,z,2.5,2.4,15,0.18,1.6,skipBottom:false);m.box("mint",x-1.25,Y+1.25,z,2.54,0.36,15.03,0.02,3);m.box("black",x-1.25,Y+3.25,z,2.0,0.14,14.4,0.04,3)
            for k in 0..<6{let w=z-6.2+Float(k)*2.48;for q in [Float(-1),1]{let X=x-1.25+q*1.275;if q<0{m.quad(V3(X,Y+1.7,w-0.9),V3(X,Y+1.7,w+0.9),V3(X,Y+2.75,w+0.9),V3(X,Y+2.75,w-0.9),"farglass",1.5)}else{m.quad(V3(X,Y+1.7,w+0.9),V3(X,Y+1.7,w-0.9),V3(X,Y+2.75,w-0.9),V3(X,Y+2.75,w+0.9),"farglass",1.5)}}}}
        let g=Mesh();g.panelArt(Graf.wall("LATE AGAIN",3),0,1.05,0,7.6,1.9);m.add(g,-.pi/2,x-2.54,Y,-13.5)
        for (z,t,b,c) in [(Float(6),"NINTH STREET","ELEVATED  /  UPTOWN",0x1d5c4c),(-12,"CANAL","CHANGE FOR THE FERRY",0x1d5c4c)]{let e=Mesh();e.sign(Plaza.sign("el"+t,{Signs.board(t,b,c,0xf3ead8,5)},[0.05,0.35,0.45]),-2.4,2.4,-0.02,0.62,0);m.add(e,-.pi/2,x-3.30,Y,z)}
        for z in [Float(-18),-6,6,18]{m.box("tubeglow",x,Y-0.12,z,0.12,0.03,1.4,0,3,skipBottom:false);m.lamp(x,Y-0.35,z,[cool*4,cool*14,cool*19],0.6)}
        for z in [Float(-30),-37,30,37]{m.box("tubeglow",x,Y-0.12,z,0.12,0.03,1.2,0,3,skipBottom:false);m.lamp(x,Y-0.35,z,[cool*4,cool*10,cool*14],0.6)}
    }
    static func furniture(_ m:Mesh){
        for b in [Float(-30),-15,15,30,62,118,150,196,212,240,256,284,300] where !(b>50 && b<80){m.streetlamp(b,35.4)}
        for (b,p) in [(Float(-22),"bench"),(22,"bench"),(-8,"bin"),(9,"hydrant"),(247,"bench"),(262,"hydrant"),(293,"utility"),(66,"bin"),(114,"utility")]{m.lot(b,36.4){$0.place(p,8.7,0.14,0,yaw:-.pi/2)}}
        // Subway entrance, newsstand and league sign-up on the quiet corners
        m.face(292,37.5){s in for x in [Float(-2.2),2.2]{for y in [Float(0.6),1.1]{s.tube("sage",V3(x,y,0.6),V3(x,y,-2.6),0.03,seg:8)};for k in 0..<5{s.box("sage",x,0.65,0.6-Float(k)*0.8,0.05,1.0,0.05,0,2)}};s.box("black",0,0.155,-1,4.2,0.03,3.2);for x in [Float(-2.2),2.2]{s.tube("sage",V3(x,0.15,0.8),V3(x,2.7,0.8),0.05,seg:8);s.tube("greenglow",V3(x,2.7,0.8),V3(x,3.05,0.8),0.16,0.16,seg:14,cap:true);s.lamp(x,2.6,1.0,[lin(0x3dff9a)*2.5,lin(0x3dff9a)*4,lin(0x3dff9a)*6],0.3)}
            s.sign(Plaza.sign("sub",{Signs.board("NINTH & CANAL","UPTOWN  /  CROSSTOWN  /  WAY DOWN",0x1d5c4c,0xf3ead8,5)},[0.05,0.35,0.45]),-2.0,2.0,2.35,2.95,0.85)}
        m.face(248,38){s in s.box("navy",0,1.35,-1,2.6,2.4,1.7,0.03,0.7);s.box("orange",0,2.6,-0.8,3.1,0.12,2.3,0.02,1,skipBottom:false);s.sign(Plaza.sign("news",{Signs.board("LATE NEWS","MAPS  /  WAX  /  GUM",0xf2e6cf,0x17323b,5)},[0,0.3,0.4]),-1.2,1.2,1.85,2.45,-0.14);for k in 0..<4{s.sign(Plaza.sign("poster\(k%3)",{Signs.poster(k%3)},[0,0.05,0.07],kind:0),-1.2+Float(k)*0.62,-0.65+Float(k)*0.62,0.5,1.35,-0.14)}}
        m.face(-26,38.5){s in s.box("deckwood",0,0.88,0,2.4,0.05,0.8,0,1,skipBottom:false);for x in [Float(-1.1),1.1]{for z in [Float(-0.3),0.3]{s.tube("inox",V3(x,0.14,z),V3(x,0.88,z),0.02,seg:6)}};s.sign(Plaza.sign("league",{Marks.banner("STREET LEAGUE","SIGN UP HERE / BRING A PEN",0x12242b,0xf3ead8,0x62f5d0)},[0,0.05,0.07]),-1.2,1.2,0.3,0.88,0.42);s.prop("plastic_monobloc_chair_01",0.4,0.14,-0.8);s.prop("cardboard_box_01",-1.7,0.14,0.2,yaw:0.4)}
    }
}
