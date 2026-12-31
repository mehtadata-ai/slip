import Cocoa
import SceneKit
/// The Slipway. A retired shipyard ramp under the harbour highway, poured into a park by volunteers.
/// Landmarks: ship to the north, club to the east, gate to the south, crane and open water to the west, highway overhead.
enum YardSlipway{
    static let warm=lin(0xffc48a),cool=lin(0xdcecff)
    static let plan=Yard.Plan(a:("concrete_floor_worn_001",V3(2.75,2.68,2.60),0.3125),b:("square_concrete_pavers",V3(0.80,0.78,0.74),0.34),kind:0,slab:V2(4,4),puddle:0.030,damp:-0.03,bump:1,albedo:V3(0.22,0.21,0.2))
    static func zones(){
        // The old stone launching ways run north to south under the new concrete.
        Floor.zone(1,0.56,0.62);CGRect(x:-6.2,y:-34,width:3.4,height:68).fill();CGRect(x:2.8,y:-34,width:3.4,height:68).fill()
        Floor.zone(1,0.5,0.55);CGRect(x:-34,y:28.8,width:68,height:6).fill()
        // Shelter of the highway keeps a strip dry.
        Floor.at(0,0,66){Floor.zone(0,0.30,0.36);CGRect(x:-11,y:-34,width:22,height:22).fill();CGRect(x:-11,y:16,width:22,height:18).fill()}
    }
    static func floor(_ a:Arena){
        for x in [-5.3,-3.7,3.7,5.3]{Floor.rect(0x3a2c24,x,0,0.16,68,0.92);Floor.rect(0x9a8f84,x,0,0.05,68,0.8)}   // rails left in the ways
        // Tide marks: every ring is a high-water date.
        for (r,c) in [(20.5,0x2f8f86),(21.0,0x2f8f86),(25.2,0xd8551f)]{Floor.arc(c,r,205,345,0.22,0.75)}
        for (b,r,t) in [(262.0,22.0,"HIGH WATER 1953"),(300,26.1,"HIGH WATER 2007")]{Floor.at(0,0,b){Floor.text(t,0.62,0xe6ddca,0,r)}}
        Floor.at(0,-25.5,0){Floor.text("LOW TIDE",3.6,0x2f8f86,0,0);Floor.text("POURED BY HAND SINCE 2019",0.72,0xe6ddca,0,-2.0)}
        Floor.rose(2.2,0xe6ddca,0xe85a1e,[(0,"SHIP"),(90,"CLUB"),(180,"GATE"),(270,"WATER")])
        Floor.arc(0xe6ddca,31.4,15,200,0.12,0.8)
        // Volunteer handprints in the last pour, and a tiny arrow for people who look down.
        var d=Dice(8);for k in 0..<14{let x = -13.0+Double(k%7)*0.62+Double(d.range(-0.1,0.1)),y = -26.0+Double(k/7)*0.7;Floor.disc(0x4a4642,x,y,0.10,0.7);for f in 0..<4{Floor.at(x,y,Double(f)*22-33){Floor.rect(0x4a4642,0,0.17,0.04,0.13,0.7)}}}
        for p in a.secrets{let b=atan2(p.x,p.y) * 180 / .pi;Floor.at(0,0,b+7){Floor.arc(0x4fbfa4,0.16,0,360,0.07,0.9,0,24);Floor.poly(0x4fbfa4,[(0.35,23.9),(0.6,24.05),(0.35,24.2)],0.9)}}
    }
    static func build(_ m:Mesh){
        let top=Mesh.deckTop()
        // Boundary: poured transitions on land, a quay wall and rail over the water.
        m.bank("pour","pour",22,78);m.bank("pour","pour",78,112,depth:9);m.bank("pour","pour",112,166,depth:4.2)
        for (a0,a1,c) in [(Float(30),Float(44),"mint"),(118,131,"orange"),(150,158,"mint")]{let p=(3...7).map{k->V2 in let q=62*rad*Float(k)/10;return V2(Yard.edge+2.6*sin(q)-0.004,2.6*(1-cos(q))+0.004)};m.ring(c,p,a0,a1,hard:false,step:0.7)}
        let water:(Float,Float)=(214,346)
        m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.36),V2(33.25,0.36),V2(33.25,0.12)],water.0,water.1)
        m.ring("oldstone",[V2(33.25,0.12),V2(35.0,0.12),V2(35.0,-2.6)],water.0,water.1)
        m.around(34.75,water.0,water.1,2.3){s,k in s.box("steel",0,0.68,0,0.07,1.14,0.07,0.01,2);if k%3==1{s.tube("rubber",V3(0,-1.3,-0.4),V3(0,-0.3,-0.4),0.3,seg:12,cap:true)}}
        for (y,w) in [(Float(1.22),Float(0.03)),(0.85,0.012),(0.5,0.012)]{m.ringTube("steel",34.75,y,water.0,water.1,w)}
        m.around(33.75,220,342,8.5,0.12){s,_ in s.tube("black",V3(0,0,0),V3(0,0.36,0),0.16,0.13,seg:14);s.tube("black",V3(0,0.36,0),V3(0,0.44,0),0.21,0.19,seg:14,cap:true)}
        for b in [Float(236),318]{m.face(b,34.6){$0.place("lifebuoy",0,0.95,0.12)}}
        ways(m);highway(m);club(m,top);gate(m);site(m);murals(m,top)
        crane(m,300,45)
        for (b,r,y) in [(Float(26),Float(37.6),top.y),(140,39.4,top.y),(222,35.6,-1.0),(334,35.6,-1.0)]{m.floodmast(b,r,y,8.6,[warm*0.6,warm*22,warm*34])}
        // Ground beyond the park, sheds and city on the land side
        m.ring("gravel",[V2(33.0,-0.03),V2(42,-0.03),V2(60,-0.03)],-14,214,step:3,cell:3);m.ring("asphalt",[V2(60,-0.05),V2(130,-0.05)],-14,214,step:8,cell:12);m.ring("farwall",[V2(130,-0.08),V2(900,-0.08)],-14,214,step:80,cell:300)
        m.city(24,84,50,1,8,12,5,["corr","brick","factory"],["glass0","glass3"]);m.city(20,205,72,2,16,34,6,["slab","brick","cast","factory"],["glass1","glass2","glass5"]);m.city(112,164,52,1,9,14,9,["brick","factory","corr"],["glass4","glass6"])
        // Barge with containers out on the water
        m.face(262,58){s in s.box("navy",0,-1.1,0,22,1.8,7,0.25,1.8);s.box("steel",0,-0.18,0,21.4,0.1,6.6);for (x,y,c) in [(Float(-7),Float(-0.1),"boxA"),(0,-0.1,"boxB"),(7,-0.1,"boxC"),(-7,2.5,"boxD"),(1,2.5,"boxA")]{for z in [Float(-1.5),1.4]{Plaza.container(s,x,y,z,z<0 ? c:"boxB",.pi/2)}}}
    }
    /// The coaster still on her cradle, bow over the park.
    static func ways(_ m:Mesh){
        m.ring("oldstone",[V2(Yard.edge,0),V2(Yard.edge,0.34),V2(33.6,0.34),V2(33.6,0.05)],-14,22)
        m.face(4,0){s in
            for x in [Float(-4.5),4.5]{s.box("oldstone",x,0.30,-60.5,3.0,0.9,52,0.05,1.4);s.box("inox",x,0.78,-60,0.16,0.10,52,0,3)}
            for k in 0..<8{let z = -40-Float(k)*4.6;for x in [Float(-1),1]{s.box("deckwood",x*2.9,1.25,z,3.4,0.8,0.8,0.02,0.9);s.tube("deckwood",V3(x*4.4,1.4,z),V3(x*3.4,4.6,z-0.4),0.16,seg:7)};s.box("orange",0,1.0,z,1.3,1.0,1.0,0.03,1)}
            let h=Mesh();hull(h);s.add(h,0,0,0,-59)
            // Chains, anchor, and the paint gang's cradle still hanging off the bow
            for x in [Float(-1),1]{s.rope("steel",V3(x*1.3,9.4,-42.4),V3(x*8.5,0.5,-36.6),0.5,0.05,9)}
            s.box("deckwood",-3.6,5.0,-47.6,2.6,0.06,0.7,0,1,skipBottom:false);for x in [Float(-4.8),-2.4]{s.tube("black",V3(x,5.0,-47.6),V3(x,9.0,-48.4),0.012,seg:4,cell:5)};s.tube("inox",V3(-3.4,5.03,-47.5),V3(-3.4,5.25,-47.5),0.11,seg:10,cap:true)
            for x in [Float(-6.8),6.8]{s.box("cream",x,1.5,-36.2,0.06,2.4,0.06,0,2)};s.panelArt(Plaza.sign("launch",{Signs.board("SLIP No 2","LAST LAUNCH  14 MAY 1986",0x1c3a4c,0xf3ead8,3)},[0,0.05,0.07]),6.8,2.0,-36.15,2.6,0.66)
        }
        for b in [Float(-9),17]{m.face(b,36.5){s in s.place("barrel",0,0,0,tint:V3(1.0,0.55,0.4));s.place("barrel",0.7,0,-0.3,yaw:1,tint:V3(1.0,0.55,0.4))}}
    }
    /// Complete hull, bow toward the park, finished on both sides.
    static func hull(_ m:Mesh){
        func p(_ q:Float,_ s:Float,_ h:Float)->V3{
            let full:Float=5.2,fine=s>0 ? pow(max(0,1-pow(s,2.0+2.2*h)),0.75):pow(max(0,1-pow(-s,5)),0.5)
            let flare:Float=0.30+0.70*pow(h,s>0.3 ? 0.75:0.32),top:Float=9.6+2.2*max(0,s)*max(0,s)+0.8*s*s
            return V3(q*full*fine*flare,1.75+(top-1.75)*h,s*17+(s>0 ? 2.4*h*s*s:-0.8*h*s*s))}
        let n=26,bands:[(Float,Float,String,Int)]=[(0,0.42,"redlead",4),(0.42,0.46,"cream",1),(0.46,0.90,"hullblue",4),(0.90,1.0,"cream",1)]
        for k in 0..<n{let a=Float(k)/Float(n)*2-1,b=Float(k+1)/Float(n)*2-1
            for (h0,h1,c,r) in bands{for j in 0..<r{let u=h0+(h1-h0)*Float(j)/Float(r),v=h0+(h1-h0)*Float(j+1)/Float(r)
                m.quad(p(1,b,u),p(1,a,u),p(1,a,v),p(1,b,v),c,1.1);m.quad(p(-1,a,u),p(-1,b,u),p(-1,b,v),p(-1,a,v),c,1.1)}}
            let l=p(-1,a,0.94),r=p(1,a,0.94),l2=p(-1,b,0.94),r2=p(1,b,0.94);m.quad(l2,r2,r,l,"deckwood",2)
            m.quad(p(-1,a,0),p(1,a,0),p(1,b,0),p(-1,b,0),"redlead",2)}
        m.quad(p(-1,-0.995,0.2),p(1,-0.995,0.2),p(1,-0.995,1),p(-1,-0.995,1),"hullblue",1.4)
        m.tube("cream",p(0,1,0)+V3(0,0,0.05),p(0,1,1)+V3(0,0,0.05),0.10,0.16,seg:9)
        for q in [Float(-1),1]{ // name, anchor, ports
            let a=p(q,0.50,0.76),b=p(q,0.80,0.76),c=p(q,0.80,0.90),d=p(q,0.50,0.90),o=V3(q*0.16,0,0.06),id=Plaza.sign("ship",{Signs.neon("MARGUERITE",0xf3ead8,"DINCondensed-Bold",200)},[0,0.03,0.05])
            if q>0{m.quad(b+o,a+o,d+o,c+o,id,0.8,uv:Plaza.unit)}else{m.quad(a+o,b+o,c+o,d+o,id,0.8,uv:Plaza.unit)}
            let h=p(q,0.86,0.68)+V3(q*0.12,0,0.05);m.tube("black",h,h+V3(q*0.16,-1.3,0.05),0.07,seg:7);m.box("black",h.x+q*0.18,h.y-1.3,h.z+0.05,0.12,0.2,1.0,0.04,1,skipBottom:false);m.tube("inox",h-V3(q*0.1,0,0),h+V3(q*0.06,0,0),0.22,seg:14)
            for k in 0..<8{let t=p(q,-0.75+Float(k)*0.16,0.80);m.tube("inox",t-V3(q*0.1,0,0),t+V3(q*0.05,0,0),0.24,seg:14);m.tube(k%3==1 ? "farwinlit":"black",t-V3(q*0.1,0,0),t+V3(q*0.03,0,0),0.19,seg:14,cap:true)}
            // Seven years of paint at arm's reach from the scaffold
            let e=p(q,0.40,0.16),f=p(q,0.74,0.16),g=p(q,0.74,0.38),i=p(q,0.40,0.38),w=Graf.wall(q>0 ? "SALT":"DRY LAND",q>0 ? 6:0);if q>0{m.quad(f+o,e+o,i+o,g+o,w,0.8,uv:Plaza.unit)}else{m.quad(e+o,f+o,g+o,i+o,w,0.8,uv:Plaza.unit)}
            for k in 0..<9{let t=p(q,0.93-Float(k)*0.05,1.0);m.box("cream",t.x,t.y+0.45,t.z,0.05,0.9,0.05,0,2)}}
        m.box("cream",0,12.0,-10,7.4,3.4,8,0.15,1.2);m.box("cream",0,14.8,-9.4,6.0,2.4,4.6,0.15,1.2);m.sign("farglass",-2.7,2.7,14.8,15.7,-7.07);m.sign("farglass",-3.2,3.2,12.2,13.1,-5.97)
        m.tube("orange",V3(0,13,-13),V3(0,18.6,-13.4),1.1,0.95,seg:20,cap:true);m.tube("black",V3(0,17.6,-13.33),V3(0,18.7,-13.41),1.12,0.97,seg:20,cap:true)
        m.tube("cream",V3(0,10,3),V3(0,21,3),0.24,0.11,seg:8);m.tube("cream",V3(0,11.4,3),V3(4.4,17,9),0.15,0.08,seg:6);m.tube("black",V3(0,20.4,3),V3(4.4,17,9),0.02,seg:4,cell:9);m.box("redglow",0,21.1,3,0.22,0.22,0.22,0,3)
        m.rope("black",V3(0,20.8,3),V3(0,12.6,18.4),0.6,0.015,14){q in m.box("bulb",q.x,q.y-0.12,q.z,0.10,0.12,0.10,0.02,3,skipBottom:false)}
        for x in [Float(-3),3]{m.lamp(x,3.4,20.5,[.zero,warm*10,warm*15],0.5)}
    }
    static func highway(_ m:Mesh){
        let s=Mesh(),U:Float=8.8
        for c in [Float(-6.6),6.6]{ // two carriageways with a slot of sky between them
            s.box("slab",0,U+2.35,c,200,0.45,10.4,0,2.2,skipBottom:false)
            for q in [Float(-5.15),5.15]{s.box("cast",0,U+2.95,c+q,200,0.8,0.28,0,3)}
            for g in [Float(-3.4),0,3.4]{ // haunched plate girders
                for k in 0..<50{let x0 = -100+Float(k)*4,x1=x0+4;func b(_ x:Float)->Float{let p=min(abs(abs(x)-38),abs(abs(x)-74));return U+(p<14 ? 1.3-0.0935*p:0)*(-1)}
                    for f in [Float(-1),1]{let z=c+g+f*0.14,a=V3(x0,b(x0),z),e=V3(x1,b(x1),z),t0=V3(x0,U+2.12,z),t1=V3(x1,U+2.12,z);if f>0{s.quad(a,e,t1,t0,"steelblue",1.6)}else{s.quad(e,a,t0,t1,"steelblue",1.6)}}
                    s.quad(V3(x0,b(x0),c+g-0.34),V3(x1,b(x1),c+g-0.34),V3(x1,b(x1),c+g+0.34),V3(x0,b(x0),c+g+0.34),"steelblue",2)
                    s.box("steelblue",x0,(b(x0)+U+2.1)/2,c+g,0.05,U+2.1-b(x0),0.6,0,3)}
            }
            for k in 0..<17{let x = -64+Float(k)*8;s.box("steelblue",x,U+0.9,c,0.22,0.7,6.6,0,2,skipBottom:false)}
            for k in 0..<9{let x = -32+Float(k)*8;s.box("black",x,U-0.02,c+1.7,1.6,0.16,0.4,0.02,2,skipBottom:false);s.box("tubeglow",x,U-0.115,c+1.7,1.4,0.02,0.22,0,2,skipBottom:false)}
            for x in [Float(-24),-8,8,24]{s.lamp(x,U-0.35,c+1.7,[cool*5,cool*17,cool*24],0.6)}
        }
        for x in [Float(-74),-38,38,74]{s.box("slab",x,U/2-1.8,0,2.6,U+1.2,4.2,0.2,0.9);s.box("slab",x,U-2.0,0,3.2,1.5,20.4,0.12,1.2,skipBottom:false);for z in [Float(-7.8),7.8]{s.box("slab",x,U/2-1.8,z,2.4,U+1.2,2.2,0.15,0.9)}}
        // Lettering painted on the outer girders by someone brave. Reads from both sides.
        let z:Float=6.6+3.4+0.15
        s.sign(Graf.wall("STILL HERE",1),-9,9,U+0.02,U+2.05,z+0.01);s.quad(V3(8,U+0.02,-z-0.01),V3(-8,U+0.02,-z-0.01),V3(-8,U+2.05,-z-0.01),V3(8,U+2.05,-z-0.01),Graf.wall("ROLL ON",3),0.8,uv:Plaza.unit)
        for (x,t,b) in [(Float(-20),"8.8 M","HARBOUR HIGHWAY  /  SPAN 14"),(22,"HARBOUR 1","KEEP LEFT")]{s.sign(Plaza.sign("hw"+t,{Signs.board(t,b,t=="8.8 M" ? 0xe9b12b:0x1d5c4c,t=="8.8 M" ? 0x17181f:0xf3ead8,2)},[0.05,0.3,0.4]),x-2.4,x+2.4,U+2.7,U+3.9,12.1)}
        // Shoes on the wire between the decks, and a board nobody has managed to get down.
        s.rope("black",V3(-9,U+0.4,-1.2),V3(9,U+0.4,1.2),1.0,0.01,14)
        for (x,q) in [(Float(-2.4),Float(0)),(-2.2,0.14),(1.6,0.05)]{let y=U-0.62-q;s.tube("black",V3(x,U-0.5,x*0.13),V3(x,y,x*0.13),0.005,seg:3);s.box("cream",x,y-0.05,x*0.13,0.10,0.10,0.27,0.02,1,skipBottom:false);s.box("coral",x,y-0.11,x*0.13,0.105,0.025,0.28,0.004,1,skipBottom:false)}
        s.box("deckwood",12.0,U-1.33,3.2,0.8,0.02,0.2,0.008,1,skipBottom:false)
        // Pier art faces the park.
        for (x,i) in [(Float(38),0),(-38,1)]{let f:Float=x>0 ? -1:1,X=x+f*1.31
            let id=Plaza.sign("pierart\(i)",{Signs.poster(i)},[0,0.01,0.015],kind:0)
            if f<0{s.quad(V3(X,1.4,-1.7),V3(X,1.4,1.7),V3(X,6.4,1.7),V3(X,6.4,-1.7),id,0.6,uv:Plaza.unit)}else{s.quad(V3(X,1.4,1.7),V3(X,1.4,-1.7),V3(X,6.4,-1.7),V3(X,6.4,1.7),id,0.6,uv:Plaza.unit)}}
        m.add(s,24*rad,0,0,0)
    }
    static func club(_ m:Mesh,_ top:V2){
        m.lot(95,39.2,top.y){s in let X:Float=8.7
            for (z,c) in [(Float(-3.6),"boxB"),(3.2,"boxA")]{Plaza.container(s,X+1.4,0,z,c)}
            s.box("boxD",X+1.4,3.9,-0.2,2.44,2.55,10.4,0.03,0.9);s.box("steel",X+1.4,2.61,-0.2,2.6,0.12,10.6);s.box("boxC",X+1.4,6.5,1.4,2.44,2.55,6.06,0.03,0.9)
            Plaza.wall(s,X+0.165,3.0,4.9,-5.0,4.6,"glass1",1.4);for k in 0...6{s.box("black",X+0.15,3.95,-5.0+9.6*Float(k)/6,0.06,1.95,0.06,0,2)}
            s.box("deckwood",X-0.55,2.61,-0.2,1.5,0.08,10.4,0,0.8,skipBottom:false);for k in 0...4{let z = -5.2+Float(k)*2.5;s.box("steel",X-1.25,3.15,z,0.04,1.05,0.04,0,2);s.box("steel",X-1.25,1.3,z,0.07,2.6,0.07,0,2)};s.tube("inox",V3(X-1.25,3.68,4.8),V3(X-1.25,3.68,-5.2),0.022,seg:7,cell:2)
            Plaza.wall(s,X+0.10,7.0,7.9,-1.4,4.2,Plaza.sign("lowtide",{Signs.neon("LOW TIDE CLUB",0x73ffdc,"Futura-Bold",104)},[1.0,3.6,4.4]),1,uv:true);s.lamp(X-0.9,7.2,1.4,[.zero,lin(0x73ffdc)*9,lin(0x73ffdc)*12],0.6)
            for z in [Float(-3.6),3.2]{s.box("lampglow",X-0.1,2.5,z,0.12,0.03,1.6,0,3,skipBottom:false);s.lamp(X-0.5,2.3,z,[.zero,warm*8,warm*12],0.4)}
            s.place("cafe",X-2.2,0,1.4,yaw:0.3);s.prop("standing_chalkboard_01",X-2.4,0,4.2,yaw:-1.1);s.prop("wooden_picnic_table",X-2.4,0,-4.4,yaw:1.5);s.place("crate",X-0.4,0,6.6,yaw:0.4);s.place("crate",X-0.42,0.255,6.62,yaw:0.9)
            // A tiny park on the picnic table. Someone is practising.
            s.box("cast",X-2.4,0.775,-4.6,0.30,0.02,0.5,0,1);s.quad(V3(X-2.52,0.786,-4.45),V3(X-2.28,0.786,-4.45),V3(X-2.28,0.84,-4.60),V3(X-2.52,0.84,-4.60),"orange",1);s.box("deckwood",X-2.4,0.792,-4.30,0.028,0.006,0.096,0.002,1)
            for k in 0..<6{let z=6.9+Float(k)*0.31;Plaza.wall(s,X+1.0,0.4,1.55,z,z+0.27,Plaza.sign("deck\(k)",{Marks.deck(k)},[0,0.02,0.02]),1,uv:true)};s.box("ply",X+1.05,1.0,7.9,0.05,2.0,2.3,0,0.8)
            s.sign(Plaza.sign("wash",{Signs.board("BOARD WASH","BUCKET + BRUSH  /  FREE",0xf2e6cf,0x17323b,8)},[0,0.02,0.03]),X+0.3,X+2.5,0.9,1.45,6.26)
        }
        for b in [Float(84),107]{m.lot(b,38.5,top.y){Plaza.tree($0,8.7,0,4.8,Int(b))}}
    }
    static func gate(_ m:Mesh){
        m.ring("granite",[V2(Yard.edge,0),V2(Yard.edge,0.30),V2(33.2,0.30),V2(33.2,0.0)],166,196)
        m.face(180,36){s in
            for x in [Float(-1),1]{s.box("cast",x*7.4,0.35,0,0.9,0.7,0.9,0.04);for a in [Float(-0.26),0.26]{for b in [Float(-0.26),0.26]{s.box("orange",x*7.4+a,3.7,b,0.09,6.2,0.09,0.01,2)}};for k in 0..<7{let y=0.8+Float(k)*0.85;s.tube("orange",V3(x*7.4-0.26,y,0.26),V3(x*7.4+0.26,y+0.85,0.26),0.022,seg:5,cell:3)}}
            for y in [Float(5.5),6.8]{s.box("orange",0,y,0,15.3,0.12,0.5,0.01,2,skipBottom:false)}
            s.box("black",0,6.15,0.0,11.6,1.2,0.06,0,2);let id=Plaza.sign("slipgate",{Marks.banner("THE SLIPWAY","TIDEWORKS SKATEPARK",0x12242b,0xf3ead8,0xff6420)},[0.10,0.45,0.55]);s.sign(id,-2.35,2.35,5.57,6.73,0.05)
            for x in [Float(-4.2),4.2]{s.sign(Plaza.sign("poster\(x<0 ? 1:2)",{Signs.poster(x<0 ? 1:2)},[0,0.05,0.07],kind:0),x-0.38,x+0.38,5.6,6.7,0.045)}
            for k in 0..<7{s.box("lampglow",Float(k)*2.1-6.3,5.40,0.1,0.5,0.03,0.12,0,2,skipBottom:false)};s.lamp(-3,5.2,0.6,[.zero,warm*10,warm*15],0.6);s.lamp(3,5.2,0.6,[.zero,warm*10,warm*15],0.6)
            for x in [Float(-3),0,3]{s.place("barrier",x,0,-3.4)};s.prop("WetFloorSign_01",5.4,0,0.6,yaw:0.5);s.place("bin",-5.6,0,-0.4)
            s.box("asphalt",0,-0.01,-30,11,0.04,54,0,2);for k in 0..<9{s.box("cream",0,0.015,-8-Float(k)*5,0.14,0.006,2.4,0,3)}
            s.place("car",7.0,0,-9.5,yaw:0.1);s.panelArt(Plaza.sign("rules",{Signs.board("RULES: 1. WAX IT","2. WAIT YOUR TURN   3. NO 3",0xf2e6cf,0x17323b,8)},[0,0.03,0.04]),7.4,1.9,0.34,1.9,0.48)
        }
    }
    /// The next section, still in its formwork.
    static func site(_ m:Mesh){
        m.ring("cast",[V2(Yard.edge,0),V2(33.0,0.05),V2(33.5,0.21),V2(34.0,0.48)],196,214,hard:false,step:0.7);m.ring("sand",[V2(34.0,0.10),V2(36.4,0.14),V2(38,-0.02)],196,214)
        m.around(34.45,197,213,1.25){s,_ in s.box("ply",0,0.62,0,1.16,1.2,0.04,0,0.6);s.box("deckwood",0,0.5,-0.42,0.06,0.06,0.8,0,1);s.box("deckwood",0.5,0.62,-0.08,0.06,1.25,0.06,0,1)}
        for k in 0..<5{m.ringTube("rubber",33.2+Float(k)*0.18,0.11+Float(k)*0.075,206,213,0.007,seg:4)}
        m.face(205,37.6){s in
            s.box("steel",-2,0.45,0,0.9,0.08,0.7);for a in [Float(-0.4),0.4]{for b in [Float(-0.3),0.3]{s.box("steel",-2+a,0.22,b,0.05,0.46,0.05)}};s.tube("orange",V3(-2.1,0.7,0),V3(-1.75,1.4,0.3),0.40,0.24,seg:16,cap:true);s.tube("orange",V3(-2.2,0.5,-0.1),V3(-2.1,0.7,0),0.22,0.40,seg:16)
            for (k,p) in [V3(0,0,0.6),V3(0.1,0,1.2),V3(0,0.13,0.9),V3(0.1,0.26,0.8)].enumerated(){s.prop("cement_bag",p.x,p.y,p.z,yaw:Float(k)*0.8)}
            s.prop("ladder_sectioned_01",3.0,0,-0.8);s.prop("portable_generator",1.8,0,0.2,yaw:0.5);s.prop("hand_truck",-3.6,0,0.8,yaw:2.2);s.prop("metal_tool_chest",4.6,0,-0.2);for k in 0..<5{s.prop("old_tyre",-5.0,Float(k)*0.19,0,yaw:Float(k))}
            s.box("ply",0,1.7,-2.4,9.4,3.2,0.06,0,0.7);s.sign(Plaza.sign("handmade",Marks.handmade,[0,0.02,0.025],kind:0),-3.4,-0.8,0.9,2.8,-2.36);s.panelArt(Graf.gus(0x12303a,0),1.6,0.6,-2.36,0.95,0.95);s.panelArt(Graf.scrawl("gus says cure 7 days",0xd9481c,1),3.2,1.7,-2.36,2.0,0.66)
            for x in [Float(-4.5),4.5]{s.tube("steel",V3(x,0,1.8),V3(x,3.4,1.8),0.04,seg:8);s.tube("steel",V3(x,0,-2.2),V3(x,3.9,-2.2),0.04,seg:8)}
            s.quad(V3(-4.7,3.35,2.0),V3(4.7,3.35,2.0),V3(4.7,3.9,-2.4),V3(-4.7,3.9,-2.4),"orange",0.8);s.quad(V3(4.7,3.34,2.0),V3(-4.7,3.34,2.0),V3(-4.7,3.89,-2.4),V3(4.7,3.89,-2.4),"orange",0.8)
            s.box("bulb",0,3.2,0,0.12,0.12,0.12,0.03,3,skipBottom:false);s.lamp(0,3.0,0.4,[.zero,warm*10,warm*15],0.3)
        }
    }
    static func murals(_ m:Mesh,_ top:V2){
        // Long legal wall behind the south-east bank
        let R:Float=39.4;m.ring("slab",[V2(R,0),V2(R,6.0),V2(R+0.6,6.0)],113,166,cell:0.9);m.ring("cast",[V2(R-0.08,6.0),V2(R-0.08,6.2),V2(R+0.7,6.2)],113,166)
        for (k,w) in ["HIGH TIDE","ROLL ON","WET MIX","ONE MORE GO","SALT"].enumerated(){let b=118.5+Float(k)*10.4,h:Float=[2.9,2.3,2.6,2.2,3.0][k];m.face(b,R-0.09-pow(3.4,2)/(2*R)){s in s.panelArt(Graf.wall(w,k+(k>2 ? 2:0)),0,top.y+0.35,0,h*2.6,h)}}
        for (b,t,c,s) in [(Float(123.8),"since 19",0x62f5d0,0),(134.6,"mind the gull",0xf3ead8,1),(145,"M + J",0xff8a3c,2),(155.4,"wax thief",0xf3c14a,1)]{m.face(b,R-0.09){q in q.panelArt(Graf.scrawl(t,c,s),0,top.y+0.3,0,1.5,0.5)}}
        for b in [Float(119),129.5,140,150.5,161]{m.face(b,R-0.7){s in s.box("black",0,5.9,0.2,0.4,0.06,0.9,0.01,2,skipBottom:false);s.box("lampglow",0,5.86,0.45,0.3,0.02,0.24,0,3,skipBottom:false);s.lamp(0,5.6,0.6,[.zero,warm*10,warm*16],0.3)}}
        // Bleachers made of pallets and scaffold on the north-east deck
        m.face(36,38.6,top.y-1.38){s in for k in 0..<4{let f=Float(k);s.box("cast",0,0.7+f*0.2,-f*0.85,13,1.4+f*0.4,0.86,0.02,0.7);s.box("boards",0,1.43+f*0.4,-f*0.85+0.1,12.6,0.05,0.5,0.01,0.8)}
            s.box("steel",0,3.4,-3.6,13.4,3.6,0.08);s.sign(Plaza.sign("jam",{Marks.banner("LOW TIDE JAM","SATURDAY / HIGH WATER 7:40",0xd9481c,0xf3ead8,0x62f5d0)},[0,0.04,0.05]),-6,-0.4,3.4,4.8,-3.55);s.sign(Plaza.sign("four",{Marks.banner("FOUR WHEELS","ONE MORE GO",0x1c6f6c,0xf3ead8,0xffb36a)},[0,0.04,0.05]),0.4,6,3.4,4.8,-3.55)
            s.prop("trashbag",5.6,1.45,0.1,scale:0.7);s.box("orange",-4.2,1.75,-0.8,0.34,0.24,0.24,0.02,1)}
    }
    static func crane(_ m:Mesh,_ b:Float,_ r:Float){m.face(b,r){s in
        for x in [Float(-2.6),2.6]{for z in [Float(-2.6),2.6]{s.box("orange",x,3.4,z,0.45,12.2,0.45,0.03,2);s.tube("orange",V3(x,-0.5,z),V3(x,9.0,-z),0.09,seg:6,cell:3)}}
        s.box("cast",0,-1.4,0,7.6,1.4,7.6,0.05,1.5)
        s.box("orange",0,9.6,0,7,0.8,7,0.05,2,skipBottom:false);s.box("cream",0.6,11.5,0.4,3.0,2.8,3.4,0.08,1.5);s.box("farglass",0.6,11.8,2.13,2.4,1.2,0.03,0,3)
        s.tube("orange",V3(0.6,12.6,-0.6),V3(-13,27,7),0.42,0.18,seg:4,cell:3);s.tube("orange",V3(1.6,17,-2),V3(-13,27,7),0.06,seg:5,cell:6);s.tube("orange",V3(1.2,12,-1),V3(1.6,17,-2),0.16,seg:5,cell:3)
        s.tube("black",V3(-13,26.8,7),V3(-13,8.4,7),0.035,seg:4,cell:9);s.box("orange",-13,8.0,7,0.5,0.8,0.5,0.05,1,skipBottom:false);s.box("redglow",-13,27.4,7,0.3,0.3,0.3,0,3)
        // The hook holds a skateboard the size of a car.
        s.box("coral",-13,6.4,7,4.6,0.14,1.15,0.06,0.8,skipBottom:false);for x in [Float(-14.5),-11.5]{for z in [Float(6.55),7.45]{s.tube("cream",V3(x-0.0,6.08,z-0.14),V3(x,6.08,z+0.14),0.26,seg:16,cap:true);s.tube("cream",V3(x,6.08,z+0.14),V3(x,6.08,z-0.14),0.26,seg:16,cap:true)}};for x in [Float(-14.8),-11.2]{s.tube("black",V3(-13,7.6,7),V3(x,6.47,7),0.02,seg:4)}
        s.panelArt(Plaza.sign("cranesign",{Signs.board("SWL 30 T","OR 9,000 SKATEBOARDS",0xe9b12b,0x17181f,2)},[0,0.05,0.07]),0,9.25,3.52,3.4,0.75)
    }}
}
