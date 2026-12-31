import Cocoa
import SceneKit
/// Indoor park in a 1934 cold-storage hall. Loading bay, main hall, freezer room, workshop.
enum ColdStore{
    static let W:Float=9.6,EAVE:Float=7.2,RIDGE:Float=8.9
    static let bay=lin(0xffdcae),ice=lin(0xbfe4ff)
    static func amount(_ k:Float)->[V3]{[bay*9*k,bay*3.4*k,bay*2.8*k]}
    /// Wall with open clerestory windows, so daylight crosses the floor.
    static func side(_ m:Mesh,_ low:String,_ high:String){
        Plaza.wall(m,W,0,2.4,-9,9,low,0.6);Plaza.wall(m,W,2.4,4.3,-9,9,high,0.7);Plaza.wall(m,W,6.3,EAVE,-9,9,high,0.8)
        m.box("cast",W-0.05,2.4,0,0.14,0.16,18,0.02,0.6)
        for k in 0..<6{
            let c = -7.5+Float(k)*3,a=c-1.1,b=c+1.1
            Plaza.wall(m,W,4.3,6.3,c-1.5,a,high,0.8);Plaza.wall(m,W,4.3,6.3,b,c+1.5,high,0.8)
            let g=W+0.35
            m.quad(V3(W,4.3,a),V3(g,4.3,a),V3(g,6.3,a),V3(W,6.3,a),high,0.8);m.quad(V3(g,4.3,b),V3(W,4.3,b),V3(W,6.3,b),V3(g,6.3,b),high,0.8);m.quad(V3(W,4.3,b),V3(g,4.3,b),V3(g,4.3,a),V3(W,4.3,a),"cast",0.8)
            for j in 0...4{m.box("steel",g-0.05,5.3,a+2.2*Float(j)/4,0.04,2.0,0.035,0,2)};for y in [Float(4.32),4.97,5.63,6.28]{m.box("steel",g-0.05,y,c,0.04,0.035,2.2,0,2,skipBottom:false)}
        }
    }
    static func roof(_ m:Mesh){
        for k in 0..<3{
            let z = -9+Float(k)*6
            // Saw-tooth: the vertical light faces forward, the slope falls back toward the rider.
            m.quad(V3(-W,RIDGE,z),V3(W,RIDGE,z),V3(W,EAVE,z+6),V3(-W,EAVE,z+6),"rooftin",1.0)
            m.quad(V3(-W-0.4,RIDGE+0.12,z+0.01),V3(-W-0.4,EAVE+0.12,z+6),V3(W+0.4,EAVE+0.12,z+6),V3(W+0.4,RIDGE+0.12,z+0.01),"corr",3)
            for j in 0..<4{let a=z+6*Float(j)/4,b=z+6*Float(j+1)/4,ha=RIDGE-(RIDGE-EAVE)*Float(j)/4,hb=RIDGE-(RIDGE-EAVE)*Float(j+1)/4
                m.quad(V3(W,EAVE,a),V3(W,EAVE,b),V3(W,max(EAVE+0.01,hb),b),V3(W,ha,a),"brick",0.9);m.quad(V3(-W,EAVE,b),V3(-W,EAVE,a),V3(-W,ha,a),V3(-W,max(EAVE+0.01,hb),b),"brick",0.9)}
            for j in 0...12{m.box("steel",-W+2*W*Float(j)/12,(EAVE+RIDGE)/2,z+0.03,0.05,RIDGE-EAVE,0.05,0,2)}
            // Truss
            m.box("steel",0,EAVE-0.35,z+0.1,2*W,0.14,0.14,0,1.5,skipBottom:false);m.box("steel",0,EAVE+0.02,z+0.1,2*W,0.12,0.16,0,1.5,skipBottom:false)
            for j in 0..<12{let x = -W+2*W*Float(j)/12;m.tube("steel",V3(x,EAVE-0.35,z+0.1),V3(x+0.8,EAVE,z+0.1),0.022,seg:5,cell:2);m.tube("steel",V3(x+0.8,EAVE,z+0.1),V3(x+1.6,EAVE-0.35,z+0.1),0.022,seg:5,cell:2)}
            for s in [Float(-1),1]{m.tube("cream",V3(s*7.0,1.4,z+0.1),V3(s*7.0,EAVE-0.4,z+0.1),0.11,seg:14);m.tube("sage",V3(s*7.0,0,z+0.1),V3(s*7.0,1.4,z+0.1),0.115,seg:14);m.box("cream",s*7.0,EAVE-0.5,z+0.1,0.5,0.14,0.5,0.03,1,skipBottom:false);m.box("rubber",s*7.0,0.35,z+0.1,0.42,0.7,0.42,0.06,0.6)}
        }
    }
    static func pendants(_ m:Mesh,_ glow:String,_ c:[V3]){
        for k in 0..<3{let z = -6+Float(k)*6;for x in [Float(-2.9),2.9]{
            m.tube("black",V3(x,EAVE-0.4,z),V3(x,5.98,z),0.008,seg:4,cell:4);m.tube("sage",V3(x,5.98,z),V3(x,5.70,z),0.07,0.30,seg:18);m.tube(glow,V3(x,5.735,z),V3(x,5.725,z),0.24,seg:16,cap:true)
            m.lamp(x,5.6,z,c,0.35)
        }}
    }
    /// Fire wall between rooms. The opening clears the full lane.
    static func partition(_ m:Mesh,_ z:Float,_ mat:String,_ art:String?=nil){
        for s in [Float(-1),1]{m.box(mat,s*7.7,EAVE/2,z,3.8,EAVE,0.42,0.02,0.7);m.box("yellow",s*5.82,1.1,z+0.215,0.10,2.2,0.02,0,1)}
        m.box(mat,0,6.45,z,11.6,1.5,0.42,0.02,0.7,skipBottom:false);m.box("steel",0,5.66,z,11.8,0.16,0.5,0.01,1.2,skipBottom:false)
        m.box(mat,0,8.0,z,19.2,1.7,0.3,0,1.2)
        if let a=art{m.sign(a,-3.0,3.0,5.8,6.95,z+0.225)}
    }
    static func build(_ i:Int)->Mesh{
        if Mesh.mats["rooftin"]==nil{
            _=Mesh.def(Mat(id:"rooftin",tex:"corrugated_iron_02",tint:V3(1.5,1.45,1.32),albedo:V3(0.5,0.48,0.43),rough:0.9,scale:0.2,wet:0))
            _=Mesh.def(Mat(id:"tile",tex:"painted_plaster_wall",tint:lin(0x4f8076)*2.2,albedo:lin(0x4f8076),rough:0.45,scale:0.5,wet:0))
            _=Mesh.def(Mat(id:"hallfloor",tex:"concrete_floor_worn_001",tint:V3(1.9,1.82,1.7),albedo:V3(0.25,0.24,0.22),rough:0.8,scale:0.3,wet:0.3))
        }
        let m=Mesh();var d=Dice(i*57+3)
        let white=i==2
        side(m,white ? "panel":"tile",white ? "panel":"brick");m.flipped{side($0,white ? "panel":"tile",white ? "panel":"brick")}
        roof(m)
        for s in [Float(-1),1]{m.box("hallfloor",s*7.35,0.004,0,4.7,0.03,18,0,0.5)}
        pendants(m,white ? "iceglow":"bayglow",white ? [ice*7,ice*2.7,ice*2.3]:amount(0.72))
        // Services running the length of the hall
        for (y,r,c) in [(Float(6.55),Float(0.10),"inox"),(6.32,0.05,"redlead"),(6.18,0.035,"yellow")]{m.tube(c,V3(-9.3,y,9),V3(-9.3,y,-9),r,seg:10,cell:1.5)}
        m.tube("rooftin",V3(8.6,6.3,9),V3(8.6,6.3,-9),0.32,seg:18,cell:1.5);for k in 0..<6{m.tube("steel",V3(8.6,6.3,-7.5+Float(k)*3),V3(8.6,6.3,-7.42+Float(k)*3),0.335,seg:18)}
        func ply(_ s:Mesh,_ z0:Float,_ z1:Float){
            let e=s.quarter("skate",5.1,1.7,1.12,z0,z1,1.35,"ply");for k in stride(from:z0+0.05,through:z1-0.03,by:1.2){s.box("deckwood",e.x+1.36,e.y/2,k,0.05,e.y,0.09,0,1);s.box("steel",e.x+1.3,e.y+0.5,k,0.04,1.0,0.04,0,2)}
            s.tube("steel",V3(e.x+1.3,e.y+1.0,z1),V3(e.x+1.3,e.y+1.0,z0),0.022,seg:7,cell:2);s.tube("steel",V3(e.x+1.3,e.y+0.55,z1),V3(e.x+1.3,e.y+0.55,z0),0.014,seg:6,cell:2)
        }
        switch i{
        case 0: // Loading bay
            m.flipped{ply($0,-8.6,8.6)}
            for (k,z) in [(0,Float(-5.2)),(1,0.6),(2,6.0)]{
                Plaza.wall(m,W-0.04,0,3.7,z-1.7,z+1.7,"corr",0.6);for q in [Float(-1),1]{m.box("yellow",W-0.12,1.85,z+q*1.78,0.2,3.7,0.16,0.02,1);m.box("rubber",W-0.2,0.7,z+q*1.5,0.3,0.5,0.25,0.03,1)}
                Plaza.wall(m,W-0.1,3.05,3.62,z-0.9,z+0.9,Plaza.sign("bay\(k)",{Signs.board("BAY \(k+1)","",0xe9b12b,0x17181f,k+3)},[0.05,0.03,0.03]),1,uv:true)
                m.box("amberglow",W-0.2,3.95,z,0.16,0.16,0.16,0.03,3)
            }
            for (x,y,z,a) in [(Float(8.4),Float(0.02),Float(-2.4),Float(0.2)),(8.0,0.02,-1.8,0.9),(8.35,0.37,-2.3,0.5),(8.6,0.02,3.2,1.1)]{m.prop("cardboard_box_01",x,y,z,yaw:a)}
            for k in 0..<4{m.box("deckwood",7.6,0.08+Float(k)*0.145,4.0,1.1,0.025,1.0,0,0.5);for q in [Float(-0.45),0,0.45]{m.box("deckwood",7.6,0.14+Float(k)*0.145,4.0+q,1.1,0.09,0.08,0,1)}}
            m.prop("hand_truck",6.4,0.02,2.0,yaw:-0.6);m.place("crate",6.2,0.02,-3.4,yaw:0.3);m.place("crate",6.22,0.275,-3.38,yaw:0.8);m.prop("WetFloorSign_01",5.6,0.02,6.8,yaw:0.5);m.prop("korean_fire_extinguisher_01",6.75,0.02,-2.6)
            Slipway.plate(m,"p-rail","RAIL","10 METRES",1,5.7,-7.8,0.02)
            m.sign(Plaza.sign("dropin",{Marks.banner("COLD STORE","INDOOR SKATEPARK / DROP IN 5",0x1a3b44,0xf3ead8,0x62f5d0)},[0.35,0.16,0.14]),-3.4,3.4,4.7,6.35,-3.0);m.box("black",0,5.52,-3.05,6.9,1.75,0.04,0,2);for x in [Float(-3),3]{m.tube("black",V3(x,6.4,-3.05),V3(x,6.9,-3.05),0.01,seg:4)}
        case 1: // Main hall
            partition(m,9,"brick",Plaza.sign("mainhall",{Signs.board("MAIN HALL","ONE RIDER ON THE RAIL",0x20323a,0xf0e2c6,6)},[0.20,0.09,0.08]))
            ply(m,-8.4,8.4);m.flipped{ply($0,-8.4,8.4)}
            Plaza.wall(m,W-0.02,2.55,4.25,-4.6,0.0,Plaza.sign("frozen",Marks.frozen,[0,0,0],kind:0),0.5,uv:true)
            m.leftWall(Plaza.sign("frozen",Marks.frozen,[0,0,0],kind:0),-W+0.02,2.55,4.25,0.5,5.1)
            for (k,z) in [(0,Float(-7)),(1,2.5),(2,5.8)]{m.sign(Plaza.sign("fl\(k)",{Marks.banner(["LOW TIDE","HALFMOON","PIER 9"][k],"",[0xd9481c,0x1c6f6c,0x2b2f45][k],0xf3ead8,0xffb36a)},[0.05,0.02,0.02]),-8.9,-7.0,4.6,5.08,z)}
            m.prop("plastic_monobloc_chair_01",8.7,0.84,3.0,yaw:-1.6);m.prop("plastic_monobloc_chair_01",8.7,0.84,3.9,yaw:-1.3);m.prop("trashbag",-8.6,0.84,-3.0)
            Slipway.plate(m,"p-k1","KICKER","0.86 M",0,-5.75,6.5,0.12);Slipway.plate(m,"p-k2","KICKER","0.76 M",0,5.75,-0.6,0.2)
        case 2: // Freezer room
            partition(m,9,"panel",Plaza.sign("freezer",{Signs.board("FREEZER  -18°","HEATING OFF SINCE 1998",0xdfeaee,0x1f5f78,7)},[0.25,0.10,0.09]))
            for k in 0..<18{let x = -5.4+Float(k)*0.635;m.box("strip",x,5.08+d.range(-0.05,0.05),8.7,0.56,1.05+d.range(0,0.22),0.012,0,1,skipBottom:false)}
            for s in [Float(-1),1]{for k in 0..<12{m.box("steel",s*(W-0.03),1.2,-8.25+Float(k)*1.5,0.03,2.4,0.03,0,2)};for y in [Float(0.25),1.0]{m.tube("inox",V3(s*9.2,y,8.4),V3(s*9.2,y,-8.4),0.045,seg:9,cell:1.4)}}
            for s in [Float(-1),1]{for k in 0..<2{let z:Float=k==0 ? -4.5:3.5
                m.box("panel",s*8.3,5.2,z,1.5,0.9,2.2,0.06,0.8,skipBottom:false);for q in [Float(-0.55),0.55]{m.tube("black",V3(s*7.54,5.2,z+q),V3(s*7.50,5.2,z+q),0.34,seg:18,cap:true);m.tube("inox",V3(s*7.55,5.2,z+q),V3(s*7.49,5.2,z+q),0.37,seg:18)}
                m.tube("tubeglow",V3(s*8.9,4.1,z-1.0),V3(s*8.9,4.1,z+1.0),0.025,seg:8);m.lamp(s*8.6,4.0,z,[ice*2.4,ice*0.95,ice*0.8],0.4)}}
            // Meat rails overhead and a stack of old ice moulds
            for x in [Float(-5.4),5.4]{m.box("steel",x,5.0,0,0.06,0.12,17.4,0,1.5,skipBottom:false);for k in 0..<7{m.tube("inox",V3(x,4.95,-7+Float(k)*2.2),V3(x,4.62,-7+Float(k)*2.2),0.012,seg:5)}}
            for k in 0..<9{m.box("rooftin",-7.8+Float(k%3)*0.52,0.33+Float(k/3)*0.0,-1.6+Float(k/3)*0.62,0.46,0.66,0.56,0.02,0.5)}
            m.place("crate",7.4,0.02,1.0,yaw:0.2);m.place("crate",7.4,0.275,1.0,yaw:0.5);m.place("crate",7.9,0.02,1.2,yaw:1.2);m.prop("cardboard_box_01",-6.4,0.02,5.2,yaw:0.4)
            Slipway.plate(m,"p-b2","BLOCK","0.32 M",2,5.85,-2.6,0.02);Slipway.plate(m,"p-b1","BLOCK","0.29 M",2,-5.8,8.1,0.02)
        default: // Workshop and pro shop
            partition(m,9,"brick",Plaza.sign("wshop",{Signs.board("WORKSHOP","DECKS  /  BEARINGS  /  TEA",0x7a2f1c,0xf0e2c6,8)},[0.20,0.09,0.08]))
            m.flipped{ply($0,-8.6,8.6)}
            // Mezzanine
            m.box("steel",8.0,3.05,-1,3.3,0.22,14,0.02,0.8,skipBottom:false);m.box("ply",8.0,3.19,-1,3.3,0.05,14,0,0.8);for k in 0...5{let z = -8+Float(k)*2.8;m.box("steel",6.45,1.5,z,0.12,3.0,0.12,0,1.2);m.box("steel",6.42,3.75,z,0.04,1.1,0.04,0,2)};for y in [Float(3.7),4.28]{m.tube("inox",V3(6.42,y,6),V3(6.42,y,-8),0.02,seg:7,cell:2)}
            m.leftWall("black",6.40,3.24,3.27,-8,6)
            // Counter, tool wall, lockers
            m.box("ply",7.2,0.52,-3.4,0.7,1.02,4.2,0.01,0.5);m.box("deckwood",7.2,1.06,-3.4,0.84,0.06,4.4,0.01,0.5)
            for k in 0..<8{let z = -7.4+Float(k)*0.62;Plaza.wall(m,W-0.05,1.15,2.45,z,z+0.38,Plaza.sign("deck\(k%6)",{Marks.deck(k%6)},[0,0.02,0.02]),1,uv:true)}
            for k in 0..<7{let z=0.4+Float(k)*0.52;m.box(["sage","orange","navy","cream"][k%4],9.2,1.0,z,0.55,1.95,0.5,0.015,0.6);m.box("black",8.915,1.25,z+0.16,0.012,0.12,0.03,0,1)}
            Plaza.wall(m,6.36,3.30,3.95,-5.6,-1.2,Plaza.sign("openlate",{Signs.neon("OPEN TIL LATE",0xff7a3c,"Futura-Bold",108)},[3.0,1.7,1.5]),1,uv:true);m.lamp(5.7,3.6,-3.4,[lin(0xff7a3c)*3,lin(0xff7a3c)*1.5,lin(0xff7a3c)*1.3],0.5)
            for z in [Float(-6),-3,0.4,3.4]{m.box("bayglow",7.9,2.9,z,0.10,0.03,1.2,0,3,skipBottom:false);m.lamp(7.7,2.75,z,[bay*3,bay*1.2,bay*1.0],0.4)}
            m.prop("metal_tool_chest",8.7,0.02,5.2,yaw:-1.57);m.prop("standing_chalkboard_01",6.1,0.02,5.6,yaw:-0.5);m.prop("plastic_monobloc_chair_01",7.4,3.21,2.4,yaw:-1.2);m.prop("plastic_monobloc_chair_01",7.6,3.21,3.3,yaw:-1.8);m.prop("ladder_sectioned_01",9.2,0.02,6.9,yaw:-1.57);m.place("bin",6.0,0.02,-7.6);m.prop("korean_fire_extinguisher_01",6.75,0.02,-2.6)
            Slipway.plate(m,"p-k3","BIG KICK","1.15 M",0,-5.75,7.3,0.12);Slipway.plate(m,"p-k4","KICKER","0.62 M",0,5.7,-2.2,0.02);Slipway.plate(m,"p-b3","BLOCK","0.25 M",2,-5.75,-6.6,0.12)
        }
        return m
    }
}
