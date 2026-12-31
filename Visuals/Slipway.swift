import Cocoa
import SceneKit
/// Outdoor skatepark on a retired ship slipway. Four 18 m stretches centred at course distances 0, 18, 36 and 54.
enum Slipway{
    static let warm=lin(0xffc48a)
    static func mast(_ m:Mesh,_ x:Float,_ z:Float,_ dir:Float){
        m.box("granite",x,1.05,z,0.7,0.5,0.7,0.03);m.tube("steel",V3(x,1.0,z),V3(x,7.0,z),0.10,0.06,seg:10)
        m.box("steel",x+dir*0.5,6.9,z,1.5,0.10,0.12,0.01,2,skipBottom:false)
        for k in [Float(-0.15),0.55,1.15]{m.box("black",x+dir*k,6.72,z,0.5,0.26,0.32,0.03,2,skipBottom:false);m.box("lampglow",x+dir*k,6.585,z,0.42,0.014,0.24,0,2,skipBottom:false)}
        m.lamp(x+dir*0.9,6.5,z,[warm*0.6,warm*15,warm*22],0.3)
    }
    static func plate(_ m:Mesh,_ id:String,_ t:String,_ sub:String,_ kind:Int,_ x:Float,_ z:Float,_ base:Float){
        _=Plaza.sign(id,{Marks.plate(t,sub,kind)},[0,0.03,0.04])
        m.tube("steel",V3(x,base,z),V3(x,base+1.75,z),0.03,seg:8);m.box("black",x,base+1.36,z-0.02,0.76,0.95,0.03,0.008,2)
        m.sign(id,x-0.36,x+0.36,base+0.91,base+1.81,z+0.004)
    }
    /// Transition, coping, deck and safety rail along the water side.
    static func leftBank(_ m:Mesh,_ z0:Float,_ z1:Float){
        m.flipped{s in
            let e=s.quarter("pour",5.08,1.55,1.05,z0,z1,2.0,"pour")
            for k in stride(from:z0+1,through:z1-1,by:2){s.box("steel",e.x+1.9,e.y+0.5,k,0.05,1.0,0.07,0.01,2)}
            s.tube("inox",V3(e.x+1.9,e.y+1.02,z1),V3(e.x+1.9,e.y+1.02,z0),0.024,seg:8,cell:3)
            for h in [Float(0.35),0.68]{s.tube("inox",V3(e.x+1.9,e.y+h,z1),V3(e.x+1.9,e.y+h,z0),0.009,seg:5,cell:4)}
            s.box("cast",e.x+2.1,-0.7,(z0+z1)/2,0.25,3.0,z1-z0,0,1.2)
        }
    }
    /// Flat bank with a grind ledge on top, on the land side.
    static func rightBank(_ m:Mesh,_ z0:Float,_ z1:Float,_ face:String="pour"){
        m.sweep(face,[V2(5.08,0),V2(5.25,0.02),V2(5.45,0.09),V2(6.55,0.72),V2(6.75,0.82),V2(6.95,0.86)],z0,z1)
        m.box("cast",7.2,0.55,(z0+z1)/2,0.5,1.1,z1-z0,0.02,0.4);m.box("orange",6.965,1.085,(z0+z1)/2,0.035,0.035,z1-z0,0,1)
        m.box("paver",10.0,0.42,(z0+z1)/2,5.1,0.88,z1-z0,0,0.9)
    }
    static func build(_ i:Int)->Mesh{
        let m=Mesh();var d=Dice(i*131+7);let g="glass\(i)"
        switch i{
        case 0: // Entrance gantry, grandstand
            leftBank(m,-9,9);rightBank(m,-9,9)
            for s in [Float(-1),1]{m.box("cast",s*5.35,0.35,-4,0.7,0.7,0.7,0.04);for a in [Float(-0.22),0.22]{m.box("orange",s*5.35+a,3.0,-4,0.09,4.8,0.09,0.01,2)};for k in 0..<6{let y=0.8+Float(k)*0.8;m.tube("orange",V3(s*5.35-0.22,y,-4),V3(s*5.35+0.22,y+0.8,-4),0.02,seg:5,cell:3)}}
            for y in [Float(4.5),5.4]{m.box("orange",0,y,-4,11.2,0.10,0.12,0.01,2,skipBottom:false)}
            m.box("black",0,4.95,-4.02,8.4,0.86,0.06,0,2);m.sign(Plaza.sign("slipgate",{Marks.banner("THE SLIPWAY","TIDEWORKS SKATEPARK",0x12242b,0xf3ead8,0xff6420)},[0.10,0.45,0.55]),-1.72*2.0,1.72*2.0,4.55,5.36,-3.985)
            for k in 0..<5{let x=Float(k)*2-4;m.box("lampglow",x,4.42,-4,0.5,0.03,0.10,0,2,skipBottom:false)};m.lamp(0,4.3,-4,[.zero,warm*7,warm*10],0.6)
            for k in 0..<5{let f=Float(k);m.box("cast",8.4+f*0.8,0.86+(f+1)*0.19,-1,0.82,(f+1)*0.38,14,0.02,0.7);m.box("deckwood",8.35+f*0.8,0.88+(f+1)*0.38,-1,0.5,0.05,13.6,0.01,0.8)}
            m.box("steel",12.6,2.6,-1,0.08,3.4,14.6);_=Plaza.sign("jam",{Marks.banner("LOW TIDE JAM","SATURDAY / HIGH WATER 7:40",0xd9481c,0xf3ead8,0x62f5d0)},[0,0.04,0.05]);Plaza.wall(m,12.54,2.9,4.2,-6.6,-1.4,"jam",1,uv:true)
            _=Plaza.sign("four",{Marks.banner("FOUR WHEELS","ONE MORE GO",0x1c6f6c,0xf3ead8,0xffb36a)},[0,0.04,0.05]);Plaza.wall(m,12.54,2.9,4.2,-0.6,4.6,"four",1,uv:true)
            m.prop("trashbag",8.0,0.86,6.6);m.place("bin",7.8,0.86,7.4);m.prop("cardboard_box_01",9.0,1.45,2.2,yaw:0.4,scale:0.7)
            mast(m,-7.8,0,1);plate(m,"p-rail","RAIL","10 METRES",1,5.9,-7.6,0.35)
            Plaza.tree(m,10.6,8.1,4.6,71)
        case 1: // Clubhouse in stacked containers, ship alongside
            leftBank(m,-9,9);rightBank(m,-9,9)
            // Painted swell across the bank
            m.quad(V3(5.52,0.135,6.4),V3(5.52,0.135,-6.4),V3(6.5,0.698,-6.4),V3(6.5,0.698,6.4),"mint",0.5)
            for (z,c) in [(Float(-4.4),"boxB"),(1.8,"boxA")]{Plaza.container(m,10.4,0.86,z,c)}
            m.box("boxD",10.4,4.75,-1.3,2.44,2.55,9.2,0.03,0.9);m.box("steel",10.4,3.46,-1.3,2.6,0.12,9.4)
            Plaza.wall(m,9.165,3.85,5.75,-5.4,2.8,g,1.4);for k in 0...6{m.box("black",9.15,4.8,-5.4+8.2*Float(k)/6,0.06,1.95,0.06,0,2)}
            m.box("deckwood",8.55,3.46,-1.3,1.25,0.08,9.2,0,0.8,skipBottom:false);for k in 0...4{m.box("steel",7.98,4.0,-5.8+Float(k)*2.25,0.04,1.05,0.04,0,2);m.box("steel",7.98,2.1,-5.8+Float(k)*2.25,0.07,2.6,0.07,0,2)};m.tube("inox",V3(7.98,4.52,3.2),V3(7.98,4.52,-5.8),0.022,seg:7,cell:2)
            Plaza.wall(m,9.10,5.85,6.5,-4.6,2.0,Plaza.sign("lowtide",{Signs.neon("LOW TIDE CLUB",0x73ffdc,"Futura-Bold",104)},[1.0,3.6,4.4]),1,uv:true);m.lamp(8.3,6.1,-1.3,[.zero,lin(0x73ffdc)*5,lin(0x73ffdc)*7],0.6)
            for z in [Float(-4.4),1.8]{m.box("lampglow",8.9,3.36,z,0.12,0.03,1.4,0,3,skipBottom:false);m.lamp(8.7,3.2,z,[.zero,warm*6,warm*9],0.4)}
            m.sign(Plaza.sign("wash",{Signs.board("BOARD WASH","BUCKET + BRUSH  /  FREE",0xf2e6cf,0x17323b,8)},[0,0.02,0.03]),9.25,11.4,1.6,2.14,5.0)
            m.place("cafe",8.3,0.86,-1.6,yaw:0.3);m.prop("standing_chalkboard_01",7.9,0.86,3.6,yaw:-1.1);m.place("crate",9.0,0.86,5.4,yaw:0.4);m.place("crate",9.02,1.115,5.42,yaw:0.9)
            for k in 0..<6{let z = -7.2-Float(k)*0.29;m.quad(V3(7.44,1.14,z-0.12),V3(7.44,1.14,z+0.12),V3(7.62,1.98,z+0.12),V3(7.62,1.98,z-0.12),Plaza.sign("deck\(k)",{Marks.deck(k)},[0,0.02,0.02]),1,uv:Plaza.unit)}
            ship(m,-17.5,-2);mast(m,8.3,-8.2,-1);plate(m,"p-k1","KICKER","0.86 M",0,-5.75,6.5,0.12)
            plate(m,"p-k2","KICKER","0.76 M",0,5.75,-0.6,0.2)
        case 2: // The harbour viaduct crosses above the rail
            leftBank(m,-9,-4.6);leftBank(m,4.6,9);rightBank(m,-9,-4.6);rightBank(m,4.6,9)
            for s in [Float(-1),1]{m.box("cast",s*6.6,0.21,0,3.2,0.42,9.2,0.03,0.4);m.box("orange",s*5.02,0.41,0,0.035,0.03,9.2,0,1)
                m.box("slab",s*7.6,4.4,0,1.7,8.0,2.6,0.12,0.5);m.box("slab",s*7.6,8.1,0,3.0,0.9,4.4,0.1,0.8,skipBottom:false);m.box("slab",s*21,4.0,0,1.8,9.4,2.6,0.1,1.2)}
            m.box("slab",0,9.2,0,96,1.3,11,0.1,1.6,skipBottom:false);for z in [Float(-5.6),5.6]{m.box("cast",0,10.2,z,96,0.9,0.3,0.03,2);m.box("slab",0,8.45,z*0.62,96,0.4,0.7,0,2,skipBottom:false)}
            for k in -2...2{let x=Float(k)*2.0;m.box("black",x,8.36,0,0.34,0.14,1.5,0.02,2,skipBottom:false);m.box("tubeglow",x,8.28,0,0.2,0.02,1.3,0,2,skipBottom:false)}
            let c=lin(0xdcecff);for x in [Float(-2.4),2.4]{m.lamp(x,8.1,0,[c*7,c*13,c*18],0.5)}
            // Murals on the pier faces, one looking back at the rider on each side
            m.sign(Plaza.sign("pierL",{Signs.poster(0)},[0,0.01,0.015],kind:0),-8.35,-6.85,1.2,3.45,1.315);m.sign(Plaza.sign("pierR",{Signs.poster(1)},[0,0.01,0.015],kind:0),6.85,8.35,1.2,3.45,1.315)
            m.sign(Plaza.sign("height",{Signs.board("8.0 M","HARBOUR VIADUCT  /  SPAN 14",0xe9b12b,0x17181f,2)},[0,0.05,0.07]),-1.6,1.6,8.72,9.52,5.53)
            m.leftWall(Plaza.sign("tag1",{Marks.banner("STILL HERE","",0x2b3a40,0x62f5d0,0xff6420)},[0,0.01,0.015],kind:0),-6.74,1.1,2.0,-1.2,1.2)
            m.rope("black",V3(-6.7,7.2,1.6),V3(6.7,7.2,1.6),0.5,0.008,14)  // shoes over the wire
            for (x,q) in [(Float(-1.4),Float(0)),(-1.2,0.12),(2.1,0.05)]{m.tube("black",V3(x,6.72,1.6),V3(x,6.35-q,1.6),0.004,seg:3);m.box("cream",x,6.28-q,1.6,0.09,0.09,0.24,0.02,1,skipBottom:false);m.box("rubber",x,6.23-q,1.6,0.095,0.02,0.25,0.004,1,skipBottom:false)}
            m.place("barrier",-6.4,0.42,3.4,yaw:0.2);m.prop("old_tyre",6.3,0.42,3.6,yaw:0.4);m.place("shrubB",6.6,0.86,-7.6,scale:0.7)
            plate(m,"p-b2","BLOCK","0.32 M",2,5.85,-2.6,0.42);plate(m,"p-b1","BLOCK","0.29 M",2,-5.8,8.1,0.15)
        default: // Volunteer build corner
            leftBank(m,-9,9);rightBank(m,-9,-2.2);rightBank(m,5.4,9)
            // A half-finished transition: formwork, mesh and bags still on site
            m.sweep("cast",[V2(5.08,0),V2(5.4,0.05),V2(5.8,0.2),V2(6.2,0.46)],-2.2,5.4);m.box("sand",7.3,0.2,1.6,2.3,0.42,7.6,0.06,0.5)
            for k in 0..<7{let z = -1.9+Float(k)*1.18;m.box("ply",6.55,0.62,z,0.04,1.2,1.1,0,0.6);m.box("deckwood",6.95,0.5,z,0.8,0.06,0.06,0,1);m.box("deckwood",6.63,0.62,z+0.5,0.06,1.25,0.06,0,1)}
            for k in 0..<9{m.tube("rubber",V3(5.5+Float(k)*0.12,0.10+Float(k)*0.05,5.3),V3(5.5+Float(k)*0.12,0.10+Float(k)*0.05,3.2),0.006,seg:4,cell:3)}
            m.tube("sand",V3(9.2,0.05,3.8),V3(9.2,1.1,3.8),1.5,0.12,seg:18,cell:0.4,cap:true)
            m.box("paver",10.0,0.02,1.6,5.2,0.10,7.6,0,0.9)
            // Mixer
            m.box("steel",8.3,0.5,-0.6,0.9,0.08,0.7);for a in [Float(-0.4),0.4]{for b in [Float(-0.3),0.3]{m.box("steel",8.3+a,0.27,-0.6+b,0.05,0.46,0.05)}};m.tube("orange",V3(8.2,0.75,-0.6),V3(8.55,1.45,-0.3),0.40,0.24,seg:16,cap:true);m.tube("orange",V3(8.1,0.55,-0.7),V3(8.2,0.75,-0.6),0.22,0.40,seg:16)
            for (k,p) in [(0,V3(7.7,0.41,3.0)),(1,V3(7.75,0.41,2.5)),(2,V3(7.7,0.56,2.75)),(3,V3(9.9,0.07,-1.2))]{m.prop("cement_bag",p.x,p.y,p.z,yaw:Float(k)*0.8)}
            m.prop("ladder_sectioned_01",11.4,0.07,-1.4,yaw:-1.57);m.prop("portable_generator",10.6,0.07,0.6,yaw:0.5);m.prop("hand_truck",10.2,0.07,5.0,yaw:2.2);m.prop("metal_tool_chest",11.6,0.07,2.6,yaw:-1.57)
            m.box("ply",12.6,1.7,1.4,0.06,3.2,8.4,0,0.7);Plaza.wall(m,12.56,1.3,3.0,-2.0,0.3,Plaza.sign("handmade",Marks.handmade,[0,0.02,0.025],kind:0),0.6,uv:true)
            for k in 0..<6{let z=1.0+Float(k)*0.62;Plaza.wall(m,12.55,1.35,2.75,z,z+0.4,Plaza.sign("deck\(k)",{Marks.deck(k)},[0,0.02,0.02]),1,uv:true)}
            for (x,z) in [(Float(8.0),Float(5.0)),(12.4,5.0),(8.0,-2.0),(12.4,-2.0)]{m.tube("steel",V3(x,0.05,z),V3(x,3.6,z),0.04,seg:8)}
            m.quad(V3(8.0,3.55,5.0),V3(12.4,3.95,5.0),V3(12.4,3.55,-2.0),V3(8.0,3.25,-2.0),"orange",0.8);m.quad(V3(8.0,3.54,-2.0+7),V3(8.0,3.24,-2.0),V3(12.4,3.54,-2.0),V3(12.4,3.94,5.0),"orange",0.8)
            m.box("bulb",10.2,3.2,1.5,0.12,0.12,0.12,0.03,3,skipBottom:false);m.lamp(10.2,3.0,1.5,[.zero,warm*9,warm*13],0.3)
            m.prop("wooden_picnic_table",10.0,0.86,-6.6,yaw:0.1);m.prop("plastic_monobloc_chair_01",8.5,0.86,-5.0,yaw:2.0);m.place("bin",7.9,0.86,7.4)
            for k in 0..<5{m.prop("old_tyre",9.6+d.range(-0.05,0.05),0.86+Float(k)*0.19,7.4,yaw:d.range(0,3))}
            mast(m,-7.8,0,1);mast(m,8.3,-8.4,-1);Plaza.tree(m,11.2,-7.9,5.0,93)
            plate(m,"p-k3","BIG KICK","1.15 M",0,-5.75,7.3,0.12);plate(m,"p-k4","KICKER","0.62 M",0,5.75,-2.6,0.2);plate(m,"p-b3","BLOCK","0.25 M",2,-5.75,-6.6,0.12)
        }
        // Land-side backdrop: retaining wall, sheds, then city.
        m.box("slab",13.4,1.6,0,0.5,3.2,18,0.03,0.8);m.box("cast",13.4,3.25,0,0.62,0.14,18,0.02,1)
        for k in 0..<3{
            let z = -6+Float(k)*6,h=d.range(8,13),w=d.range(7,10),mt=["corr","brick","factory","boxD"][Int(d.next()*3.99)]
            m.box(mt,13.9+w/2,h/2,z,w,h,5.8,0,1.2)
            for y in stride(from:Float(3.9),to:h-1.4,by:2.8){Plaza.wall(m,13.85,y,y+1.5,z-2.3,z+2.3,g,2)}
            let H=d.range(18,38),x=34+d.range(0,14);m.box(["slab","brick","cast"][k],x,H/2,z,9,H,5.6,0,5)
            for y in stride(from:Float(3),to:H-2,by:3.2){Plaza.wall(m,x-4.55,y,y+1.9,z-2.5,z+2.5,g,6)}
        }
        return m
    }
    /// 34 m coaster tied up beside the park. Lofted hull with a painted waterline.
    static func ship(_ m:Mesh,_ x:Float,_ z:Float){
        let n=16
        func beam(_ s:Float)->Float{4.3*pow(max(0,1-pow(abs(s),s<0 ? 2.2:3.4)),0.62)}
        func pt(_ s:Float,_ h:Float)->V3{ // h: 0 keel .. 1 deck
            let top=3.9+1.7*s*s,y = -2.2+(top+2.2)*h,f=0.62+0.38*pow(h,0.55)
            return V3(x+beam(s)*f,y,z+s*(17+0.9*h))
        }
        let bands:[(Float,Float,String)]=[(0.05,0.34,"redlead"),(0.34,0.38,"cream"),(0.38,0.90,"hullblue"),(0.90,1.0,"cream")]
        for k in 0..<n{
            let a=Float(k)/Float(n)*2-1,b=Float(k+1)/Float(n)*2-1
            for (h0,h1,c) in bands{m.quad(pt(b,h0),pt(a,h0),pt(a,h1),pt(b,h1),c,1.1)}
            let A=pt(a,1),B=pt(b,1),A2=V3(2*x-A.x,A.y,A.z),B2=V3(2*x-B.x,B.y,B.z)
            m.quad(V3(A2.x,A2.y-0.5,A2.z),V3(A2.x+0.001+(A.x-A2.x),A.y-0.5,A.z),V3(B.x,B.y-0.5,B.z),V3(B2.x,B2.y-0.5,B2.z),"deckwood",2)
            m.quad(V3(A2.x,A2.y-2,A2.z),V3(B2.x,B2.y-2,B2.z),B2,A2,"hullblue",3)
        }
        for k in 0..<9{let s=Float(k)/8*1.3-0.65,p=pt(s,0.72);m.tube("inox",V3(p.x-0.06,p.y,p.z),V3(p.x+0.035,p.y,p.z),0.20,seg:12);m.tube(k%3==1 ? "farwinlit":"black",V3(p.x-0.06,p.y,p.z),V3(p.x+0.02,p.y,p.z),0.155,seg:12,cap:true)}
        // Name and draught marks sit on the flat midbody.
        let q=pt(0,0.86).x+0.05;m.leftWall(Plaza.sign("ship",{Signs.neon("MARGUERITE",0xf3ead8,"DINCondensed-Bold",200)},[0,0.03,0.05]),q,2.55,3.35,z+3.2,z+7.6)
        // Wheelhouse, funnel, mast and derrick
        m.box("cream",x,5.0,z+9.5,5.6,2.6,6,0.12,1.2);m.box("cream",x,7.4,z+9.0,4.4,2.2,3.6,0.12,1.2);m.leftWall("farglass",x+2.82,4.9,5.7,z+7.2,z+12);m.sign("farglass",x-2,x+2,7.4,8.2,z+10.83);m.leftWall("farglass",x+2.22,7.4,8.2,z+7.4,z+10.6)
        m.tube("orange",V3(x,6.2,z+13.2),V3(x,9.4,z+13.5),0.8,0.7,seg:18,cap:true);m.tube("black",V3(x,8.7,z+13.43),V3(x,9.5,z+13.51),0.815,0.72,seg:18,cap:true)
        m.tube("cream",V3(x,3.6,z-5),V3(x,12.5,z-5),0.2,0.1,seg:8);m.tube("cream",V3(x,4.6,z-5),V3(x+3.6,9.8,z-11),0.12,0.07,seg:6);m.tube("black",V3(x,12,z-5),V3(x+3.6,9.8,z-11),0.02,seg:4,cell:9)
        m.box("redglow",x,12.6,z-5,0.18,0.18,0.18,0,3);m.lamp(x+3.2,6.2,z+5.6,[.zero,warm*10,warm*14],0.4);m.box("lampglow",x+2.9,6.25,z+6.4,0.3,0.12,0.12,0,3,skipBottom:false)
        for s in [Float(-0.5),0.45]{let p=pt(s,0.95);m.rope("sand",p,V3(-8.5,0.85,p.z+(s<0 ? -3:3)),0.5,0.03,8)}
        for z2 in [z-6,z+1,z+8]{m.tube("rubber",V3(-9.0,-0.6,z2),V3(-9.0,0.5,z2),0.42,seg:14,cap:true)}
    }
}
