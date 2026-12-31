import Cocoa
import SceneKit
/// Ninth & Canal, closed to traffic for a street league. Crossing, bank and building site, elevated railway, corner plaza.
enum Downtown{
    static let X:Float=8.7,warm=lin(0xffc48a),cool=lin(0xdcecff)
    static func pavement(_ m:Mesh,_ z0:Float,_ z1:Float){ // right side
        let c=(z0+z1)/2,l=z1-z0
        m.box("granite",5.2,0.08,c,0.4,0.17,l,0.02,0.4);m.box("paver",7.1,0.07,c,3.4,0.16,l,0,0.45)
    }
    static func lamp(_ m:Mesh,_ x:Float,_ z:Float){
        let s:Float=x>0 ? -1:1
        m.box("cast",x,0.4,z,0.36,0.5,0.36,0.04);m.tube("steel",V3(x,0.6,z),V3(x,5.6,z),0.07,0.05,seg:10);m.tube("steel",V3(x,5.5,z),V3(x+s*0.6,5.85,z),0.035,seg:8)
        m.box("black",x+s*0.95,5.86,z,0.95,0.09,0.30,0.03,2,skipBottom:false);m.box("lampglow",x+s*1.0,5.805,z,0.72,0.016,0.2,0,2,skipBottom:false);m.lamp(x+s*1.0,5.7,z,[warm*4,warm*11,warm*16],0.3)
    }
    static func signal(_ m:Mesh,_ x:Float,_ z:Float,_ go:Bool){
        let s:Float=x>0 ? -1:1
        m.tube("steel",V3(x,0.15,z),V3(x,5.7,z),0.08,0.06,seg:10);m.tube("steel",V3(x,5.5,z),V3(x+s*4.2,5.75,z),0.05,0.035,seg:8)
        for q in [Float(2.6),4.0]{let c=x+s*q;m.box("yellow",c,5.35,z,0.34,0.98,0.26,0.03,2,skipBottom:false);for (j,g) in ["redglow","amberglow","greenglow"].enumerated(){let on=(go && j==2)||(!go && j==1),y=5.66-Float(j)*0.31;m.tube("black",V3(c,y,z+0.13),V3(c,y,z+0.24),0.125,seg:14);m.tube(on ? g:"rubber",V3(c,y,z+0.12),V3(c,y,z+0.145),0.105,seg:14,cap:true)}}
        m.box("cream",x+s*1.4,5.75,z,1.1,0.26,0.03,0,2,skipBottom:false);m.sign(Plaza.sign("canal",{Signs.board("CANAL ST","",0x1d5c4c,0xf3ead8,1)},[0,0.05,0.07]),x+s*1.4-0.53,x+s*1.4+0.53,5.63,5.87,z+0.02)
        m.box("black",x+s*0.14,2.5,z,0.24,0.32,0.2,0.02,2);m.box("amberglow",x+s*0.14,2.5,z+0.105,0.15,0.18,0.01,0,2)
    }
    /// Tower block on the right side with real window reveals low down and simple bands above.
    static func block(_ m:Mesh,_ z0:Float,_ z1:Float,_ base:Float,_ h:Float,_ wall:String,_ g:String,_ bays:Int,_ up:Float,_ rows:[Plaza.Open],depth:Float=12){
        Plaza.facade(m,X,z0,z1,0.14,h,bays,rows,wall,g,depth:0.26);Plaza.shell(m,X,X+depth,0.14,0.14+h,z0,z1,wall)
        m.box("stone",X-0.12,0.14+h,(z0+z1)/2,0.5,0.36,z1-z0,0.05)
        let c=X+depth/2+1.2,w=depth-2.4,H=h+up;m.box(wall,c,(h+H)/2,(z0+z1)/2,w,up,z1-z0-0.6,0,3)
        for y in stride(from:h+1.4,to:H-2.2,by:3.3){Plaza.wall(m,c-w/2-0.06,y,y+2.0,z0+0.8,z1-0.8,g,3);m.quad(V3(c-w/2+0.5,y,z1-0.24),V3(c+w/2-0.5,y,z1-0.24),V3(c+w/2-0.5,y+2,z1-0.24),V3(c-w/2+0.5,y+2,z1-0.24),g,4)}
        m.box("stone",c,H,(z0+z1)/2,w+0.5,0.5,z1-z0-0.2,0.06,3)
    }
    static func build(_ i:Int)->Mesh{
        let m=Mesh();var d=Dice(i*211+5);let g="dglass\(i)"
        switch i{
        case 0: // The crossing
            pavement(m,4.6,9);pavement(m,-9,-4.6);m.flipped{pavement($0,4.6,9);pavement($0,-9,-4.6)}
            for s in [Float(-1),1]{
                m.box("asphalt",s*42,-0.02,0,74,0.04,9.2,0,1.2)
                for z in [Float(-4.7),4.7]{m.box("granite",s*24,0.08,z,31,0.17,0.24,0.02,1.2);m.box("paver",s*24,0.07,z+(z>0 ? 1.5:-1.5),31,0.16,2.8,0,1.4)}
                for k in 0..<6{m.box("yellow",s*(10+Float(k)*6),0.003,0,2.6,0.006,0.11,0,3)}
                for k in 0..<7{m.box("cream",s*5.9+s*0.0,0.004,-3.6+Float(k)*1.2,1.7,0.006,0.55,0,1)}
            }
            for z in [Float(-6.0),6.4]{for k in 0..<9{m.box("cream",-4.3+Float(k)*1.075,0.002,z,0.5,0.004,2.0,0,0.7)}}
            signal(m,5.7,-5.3,true);signal(m,-5.7,5.3,false)
            let R=[Plaza.Open(y0:0.35,y1:3.5,w:2.9,cols:2,rows:1),Plaza.Open(y0:4.9,y1:7.2,w:1.7,cols:2,rows:2),Plaza.Open(y0:8.4,y1:10.7,w:1.7,cols:2,rows:2)]
            block(m,4.7,9,0,12,"stone",g,1,26,R);block(m,-9,-4.7,0,12,"brick",g,1,14,R)
            m.flipped{block($0,4.7,9,0,12,"factory",g,1,20,R);block($0,-9,-4.7,0,12,"slab",g,1,34,R)}
            // Side-street depth
            for s in [Float(-1),1]{for k in 0..<4{for z in [Float(-13),13]{let h=d.range(16,40),x=s*(26+Float(k)*11);m.box(["brick","slab","stone","factory"][k],x,h/2,z,10.4,h,11,0,4);for y in stride(from:Float(2),to:h-2,by:3.4){let q=z<0 ? z+5.56:z-5.56;if z<0{m.quad(V3(x-4.6,y,q),V3(x+4.6,y,q),V3(x+4.6,y+2,q),V3(x-4.6,y+2,q),g,5)}else{m.quad(V3(x+4.6,y,q),V3(x-4.6,y,q),V3(x-4.6,y+2,q),V3(x+4.6,y+2,q),g,5)}}}}
                m.place("barrier",s*8.2,0,1.6,yaw:1.57);m.place("barrier",s*8.2,0,-1.6,yaw:1.57)}
            m.sign(Plaza.sign("closed",{Marks.banner("ROAD CLOSED","SATURDAY STREET LEAGUE / 7 TO LATE",0xe9b12b,0x17181f,0xd9481c)},[0,0.05,0.07]),-3.2,3.2,6.55,8.15,-6.9)
            m.box("black",0,7.35,-6.95,6.5,1.7,0.05,0,2);for s in [Float(-1),1]{m.rope("steel",V3(s*3.2,8.1,-6.95),V3(s*8.7,9.6,-6.95),0.1,0.012,4);m.rope("steel",V3(s*3.2,6.6,-6.95),V3(s*8.7,6.4,-6.95),0.1,0.012,4)}
            Slipway.plate(m,"p-rail","RAIL","10 METRES",1,5.8,-7.9,0.15);m.place("hydrant",5.75,0.15,7.6);m.place("utility",6.0,0.15,-8.2,yaw:-.pi/2)
            m.place("manhole",3.4,-0.045,2.2);m.place("bin",-5.9,0.15,-7.4)
        case 1: // Harbor Trust bank, building site opposite
            pavement(m,-9,9);m.flipped{pavement($0,-9,9)}
            for k in 0..<4{let f=Float(k);m.box("stone",X-0.95+f*0.32,0.14+(f+1)*0.08,0,0.34,(f+1)*0.16,11,0.012,0.5)}
            m.box("stone",X+1.4,0.45,0,2.6,0.64,11.2,0,0.8)
            for k in 0..<5{let z = -4.6+Float(k)*2.3;m.box("stone",X+0.45,0.92,z,0.9,0.3,0.9,0.02,0.6);m.tube("stone",V3(X+0.45,1.05,z),V3(X+0.45,6.6,z),0.36,0.30,seg:20,cell:0.6);m.tube("stone",V3(X+0.45,6.6,z),V3(X+0.45,6.85,z),0.30,0.46,seg:20);m.box("stone",X+0.45,6.95,z,0.95,0.2,0.95,0.02,1,skipBottom:false)}
            m.box("stone",X+0.7,7.65,0,1.7,1.25,11.8,0.06,0.8,skipBottom:false);Plaza.wall(m,X-0.17,7.2,8.1,-4.6,4.6,Plaza.sign("trust",{Signs.neon("HARBOR TRUST",0x2b2a26,"Didot-Bold",112)},[0,0,0],kind:0),0.8,uv:true)
            Plaza.wall(m,X+2.6,0.75,7.0,-5.6,5.6,"stone",0.8);for k in 0..<4{let z = -3.45+Float(k)*2.3;Plaza.wall(m,X+2.55,k==1 || k==2 ? 0.78:2.0,5.6,z-0.75,z+0.75,g,1.2);for q in [Float(-0.75),0,0.75]{m.box("orange",X+2.52,3.2,z+q,0.05,4.8,0.05,0,1.5)}}
            for z in [Float(-3.45),3.45]{m.box("lampglow",X+2.4,2.9,z+1.15,0.14,0.34,0.14,0.02,3);m.lamp(X+1.9,2.9,z+1.15,[warm*3.5,warm*8,warm*12],0.4)}
            m.lamp(X+1.4,6.6,0,[warm*3.5,warm*9,warm*13],0.8)
            for (a,b) in [(Float(-9),Float(-5.7)),(5.7,9)]{block(m,a,b,0,9,"stone",g,1,24,[Plaza.Open(y0:0.6,y1:3.6,w:1.8,cols:2,rows:3),Plaza.Open(y0:4.8,y1:7.6,w:1.5,cols:2,rows:3)])}
            m.box("stone",X+7,18,0,8.6,19,11.2,0,3);for y in stride(from:Float(9.4),to:26,by:3.3){Plaza.wall(m,X+2.64,y,y+2,-5,5,g,3)}
            // Building site
            m.flipped{s in
                s.box("ply",8.0,1.35,0,0.06,2.4,17.4,0,0.6);s.box("cream",7.94,2.5,0,0.10,0.14,17.4,0,1)
                for k in 0..<8{s.box("cream",7.93,1.35,-8.4+Float(k)*2.4,0.05,2.4,0.09,0,1)}
                for k in 0..<7{let z = -8.4+Float(k)*2.8;for x in [Float(8.4),9.8]{s.tube("inox",V3(x,0.1,z),V3(x,15.5,z),0.028,seg:7,cell:3)}}
                for h in 0..<6{let y=3.0+Float(h)*2.4;s.box("deckwood",9.1,y,0,1.4,0.06,17,0,1.2,skipBottom:false);for q in [Float(0.55),1.05]{s.tube("inox",V3(8.4,y+q,8.5),V3(8.4,y+q,-8.5),0.02,seg:6,cell:4)};for k in 0..<3{let z = -8.4+Float(k*2+h%2)*2.8;s.tube("yellow",V3(8.38,y,z),V3(8.38,y+2.4,z+2.8),0.02,seg:5,cell:4)}}
                for (y,z) in [(Float(5.4),Float(-5.6)),(7.8,2.8),(10.2,-2.8),(12.6,4.2)]{Plaza.wall(s,8.33,y+0.05,y+2.35,z-2.7,z+2.7,"net",1)}
                for h in 0..<6{s.box("cast",13.5,2.9+Float(h)*3.2,0,7.4,0.3,17.4,0,1.6,skipBottom:false);for k in 0..<4{s.box("cast",10.6,1.4+Float(h)*3.2,-7.8+Float(k)*5.2,0.5,2.9,0.5,0,1.6)}};s.box("slab",17.4,10,0,0.4,20,17.4,0,3)
                for z in [Float(-6),0,6]{s.box("bulb",8.6,2.85,z,0.14,0.16,0.14,0.03,3,skipBottom:false);s.lamp(7.6,2.7,z,[warm*3.5,warm*5,warm*8],0.3)}
            }
            for k in 0..<5{let z=6.4-Float(k)*3.1;m.leftWall(Plaza.sign("poster\(k%3)",{Signs.poster(k%3)},[0,0.05,0.07],kind:0),-7.955,0.55,2.2,z-0.55,z+0.55)}
            m.leftWall(Plaza.sign("league",{Marks.banner("STREET LEAGUE","NINTH & CANAL / SIGN UP AT THE CART",0x12242b,0xf3ead8,0x62f5d0)},[0,0.05,0.07]),-7.95,0.6,2.1,-8.6,-5.4)
            for k in 0..<3{m.prop("cement_bag",-7.2,0.15+Float(k)*0.13,5.6,yaw:Float(k)*0.4)};m.prop("portable_generator",-6.9,0.15,-3.6,yaw:1.2);m.prop("ladder_sectioned_01",-7.8,0.15,2.8,yaw:1.57)
            lamp(m,5.9,-9+0.1);lamp(m,-5.9,8.9);m.place("bench",6.2,0.15,6.8,yaw:-.pi/2);m.place("bin",6.0,0.15,4.9)
            Slipway.plate(m,"p-k1","KICKER","0.86 M",0,-5.8,6.4,0.15);Slipway.plate(m,"p-k2","KICKER","0.76 M",0,5.8,-0.6,0.15)
        case 2: // Elevated railway over the theatre block
            pavement(m,-9,9);m.flipped{pavement($0,-9,9)}
            for s in [Float(-1),1]{for z in [Float(-3.0),3.0]{m.box("sage",s*5.75,3.0,z,0.42,5.9,0.42,0.03,0.7);m.box("cast",s*5.75,0.4,z,0.8,0.6,0.8,0.04);m.tube("sage",V3(s*5.75,4.6,z),V3(s*4.5,5.75,z),0.07,seg:8);for k in 0..<9{m.tube("inox",V3(s*5.53,0.9+Float(k)*0.55,z+0.216),V3(s*5.53,0.9+Float(k)*0.55,z+0.23),0.02,seg:6,cap:true)}}}
            for z in [Float(-3.0),3.0]{m.box("sage",0,6.1,z,74,0.75,0.26,0.02,1.2,skipBottom:false);for k in -18...18{m.box("sage",Float(k)*2,6.1,z+0.15,0.06,0.72,0.05,0,2)}}
            for k in -24...24{m.box("deckwood",Float(k)*1.5,6.55,0,0.5,0.16,7.2,0,2,skipBottom:false)};for z in [Float(-1.9),-0.6,0.6,1.9]{m.box("steel",0,6.70,z,74,0.12,0.07,0,4)}
            // Stopped train
            m.box("cream",-6,8.05,1.25,46,2.3,2.5,0.18,1.8,skipBottom:false);m.box("mint",-6,7.35,1.25,46.03,0.34,2.54,0.02,3);m.box("black",-6,9.25,1.25,45,0.14,2.0,0.04,3)
            for k in 0..<18{let x = -27.6+Float(k)*2.5;m.sign("farglass",x-0.85,x+0.85,7.75,8.75,2.52)}
            for k in 0..<6{m.box("tubeglow",-5+Float(k)*2,5.70,0,1.1,0.03,0.08,0,3,skipBottom:false)};for x in [Float(-3),3]{m.lamp(x,5.5,0,[cool*4,cool*8,cool*11],0.6)}
            m.sign(Plaza.sign("ninth",{Signs.board("NINTH STREET","ELEVATED  /  UPTOWN",0x1d5c4c,0xf3ead8,5)},[0.05,0.35,0.45]),-2.4,2.4,5.8,6.42,3.16)
            // Theatre
            block(m,-9,9,0,14,"brick",g,5,18,[Plaza.Open(y0:6.4,y1:9.0,w:1.6,cols:2,rows:3),Plaza.Open(y0:10.2,y1:12.8,w:1.6,cols:2,rows:3)])
            for k in 0..<4{let z = -3.3+Float(k)*2.2;Plaza.wall(m,X-0.03,0.16,3.0,z-0.95,z+0.95,g,1.2);for q in [Float(-0.95),0,0.95]{m.box("orange",X-0.06,1.6,z+q,0.05,2.9,0.05,0,1.5)}}
            m.box("cream",X-1.05,3.95,0,2.1,0.95,9.6,0.04,0.8,skipBottom:false);m.box("orange",X-1.05,4.46,0,2.16,0.08,9.66,0.01,2);m.box("orange",X-1.05,3.45,0,2.16,0.08,9.66,0.01,2,skipBottom:false)
            Plaza.wall(m,X-2.115,3.56,4.36,-4.6,4.6,Plaza.sign("tonight",{Signs.board("TONIGHT  FOUR WHEELS","A FILM ABOUT FALLING OFF",0xfff3d6,0x23201c,0)},[0.30,1.5,1.9]),1,uv:true)
            m.sign(Plaza.sign("tonight2",{Signs.board("LAST SHOW 23:10","",0xfff3d6,0x23201c,0)},[0.30,1.5,1.9]),X-2.05,X-0.05,3.62,4.30,4.815)
            for a in 0..<4{for b in 0..<16{m.box("bulb",X-1.8+Float(a)*0.5,3.40,-4.5+Float(b)*0.6,0.07,0.05,0.07,0.01,3,skipBottom:false)}};for z in [Float(-3),0,3]{m.lamp(X-1.1,3.2,z,[warm*4,warm*9,warm*13],0.6)}
            m.box("black",X-0.6,8.4,4.9,1.0,6.6,0.14,0.02,2);m.quad(V3(X-1.08,5.2,4.98),V3(X-0.12,5.2,4.98),V3(X-0.12,11.6,4.98),V3(X-1.08,11.6,4.98),Plaza.sign("merid",{Signs.blade("MERIDIAN",0x5d1a1a,0xffd98a)},[0.7,3.0,3.8]),1,uv:Plaza.unit);m.lamp(X-1.2,7.8,5.6,[lin(0xffb45e)*2.5,lin(0xffb45e)*7,lin(0xffb45e)*10],0.6)
            // Left: offices, subway stair, newsstand
            m.flipped{s in block(s,-9,9,0,13,"slab",g,6,30,[Plaza.Open(y0:0.3,y1:3.6,w:2.6,cols:1,rows:1),Plaza.Open(y0:4.6,y1:7.6,w:2.5,cols:2,rows:1),Plaza.Open(y0:8.6,y1:11.6,w:2.5,cols:2,rows:1)])}
            for x in [Float(-7.9),-6.5]{for y in [Float(0.55),1.05]{m.tube("sage",V3(x,y,7.6),V3(x,y,4.4),0.03,seg:8)};for k in 0..<5{m.box("sage",x,0.6,4.4+Float(k)*0.8,0.05,1.0,0.05,0,2)}};m.box("black",-7.2,0.16,6.0,1.3,0.03,3.1)
            m.tube("sage",V3(-6.5,0.15,7.7),V3(-6.5,2.6,7.7),0.05,seg:8);m.tube("greenglow",V3(-6.5,2.6,7.7),V3(-6.5,2.92,7.7),0.15,0.15,seg:14,cap:true);m.lamp(-6.4,2.5,7.8,[lin(0x3dff9a)*2.5,lin(0x3dff9a)*2.5,lin(0x3dff9a)*4],0.3)
            m.box("navy",-7.1,1.25,-7.2,1.7,2.2,2.4,0.03,0.7);m.box("orange",-6.9,2.45,-7.2,2.3,0.12,2.8,0.02,1,skipBottom:false);m.leftWall(Plaza.sign("news",{Signs.board("LATE NEWS","MAPS  /  WAX  /  GUM",0xf2e6cf,0x17323b,5)},[0,0.3,0.4]),-6.235,1.75,2.25,-8.2,-6.2);for k in 0..<4{m.leftWall(Plaza.sign("poster\(k%3)",{Signs.poster(k%3)},[0,0.05,0.07],kind:0),-6.24,0.55,1.35,-8.3+Float(k)*0.56,-7.85+Float(k)*0.56)}
            m.prop("trashbag",-7.6,0.15,-4.9);m.prop("cardboard_box_01",-7.3,0.15,-4.3,yaw:0.6)
            Slipway.plate(m,"p-b2","BLOCK","0.32 M",2,5.8,-5.0,0.15);Slipway.plate(m,"p-b1","BLOCK","0.29 M",2,-5.8,8.4,0.15)
        default: // Corner plaza, tenement, food cart
            pavement(m,-9,9);m.flipped{pavement($0,-9,9)}
            m.box("paver",13,0.07,0,10,0.16,18,0,0.9)
            for k in 0..<3{m.box("granite",10.2+Float(k)*0.55,0.30+Float(k)*0.18,-4.6,0.56,0.32+Float(k)*0.36,7.4,0.02,0.6)}
            let c=V3(13.2,3.2,2.6);var last=c+V3(0,2.4,0);for k in 1...36{let a=Float(k)/36*12.566,r=2.4-Float(k)*0.045;let p=c+V3(sin(a)*r*0.8,cos(a*0.5)*2.4,cos(a)*r*0.8);m.tube("mint",last,p,0.16,seg:9,cell:2);last=p};m.box("granite",13.2,0.4,2.6,2.6,0.6,2.6,0.04);m.lamp(11.4,1.2,2.6,[cool*3,cool*10,cool*14],0.4)
            // Noodle cart
            m.box("orange",7.5,0.85,5.2,1.1,1.1,2.2,0.05,0.5);m.box("inox",7.45,1.44,5.2,1.3,0.06,2.4,0.01,0.8);for z in [Float(4.4),6.0]{m.tube("rubber",V3(6.9,0.42,z),V3(7.0,0.42,z),0.27,seg:18,cap:true);m.tube("rubber",V3(7.0,0.42,z),V3(6.9,0.42,z),0.27,seg:18,cap:true)}
            for (x,z) in [(Float(6.95),Float(4.15)),(8.05,4.15),(6.95,6.25),(8.05,6.25)]{m.tube("inox",V3(x,1.4,z),V3(x,2.6,z),0.02,seg:7)};for k in 0..<8{let z=4.0+Float(k)*0.3;m.quad(V3(6.5,2.55,z),V3(6.5,2.55,z+0.3),V3(7.5,2.95,z+0.3),V3(7.5,2.95,z),k%2==0 ? "cream":"orange",1);m.quad(V3(6.5,2.38,z),V3(6.5,2.38,z+0.3),V3(6.5,2.55,z+0.3),V3(6.5,2.55,z),k%2==0 ? "cream":"orange",1)}
            Plaza.wall(m,6.93,0.75,1.32,4.2,6.2,Plaza.sign("noodle",{Signs.board("NIGHT NOODLES","OPEN WHEN DARK",0x17181f,0xffb36a,4)},[0.05,0.5,0.65]),1,uv:true);m.box("bulb",7.4,2.35,5.2,0.12,0.14,0.12,0.03,3,skipBottom:false);m.lamp(7.0,2.2,5.2,[warm*3.5,warm*8,warm*12],0.3)
            m.place("cafe",9.6,0.15,5.4,yaw:0.4);m.place("cafe",9.9,0.15,7.6,yaw:1.4);m.prop("standing_chalkboard_01",6.2,0.15,7.0,yaw:-0.4);m.place("bin",6.0,0.15,2.8)
            Plaza.tree(m,7.2,-7.4,5.4,41);Plaza.tree(m,11.6,-8.0,5.0,52);Plaza.string(m,V3(6.0,5.2,-9),V3(16,6.4,1),0.8);Plaza.string(m,V3(6.0,5.2,8.8),V3(16,6.4,1),0.8);m.tube("steel",V3(16,0.1,1),V3(16,6.6,1),0.06,seg:8)
            // Glass tower set back behind the plaza
            m.box("dtower",24,22,0,11,44,16.4,0,5);for y in stride(from:Float(0.3),to:43,by:3.4){Plaza.wall(m,18.42,y,y+3.0,-8,8,g,3);m.box("inox",18.40,y+3.2,0,0.14,0.10,16.4,0,4,skipBottom:false)};for k in 0...8{m.box("inox",18.36,22,-8+Float(k)*2,0.16,44,0.07,0,6)}
            // Tenement
            m.flipped{s in
                block(s,-9,1.5,0,13.4,"brick",g,4,0.6,[Plaza.Open(y0:0.4,y1:3.2,w:1.9,cols:2,rows:1),Plaza.Open(y0:4.6,y1:6.6,w:1.2,cols:1,rows:2),Plaza.Open(y0:7.7,y1:9.7,w:1.2,cols:1,rows:2),Plaza.Open(y0:10.8,y1:12.6,w:1.2,cols:1,rows:2)])
                block(s,1.5,9,0,17,"factory",g,2,16,[Plaza.Open(y0:0.4,y1:3.4,w:3.0,cols:3,rows:1),Plaza.Open(y0:5.0,y1:7.6,w:2.6,cols:3,rows:2),Plaza.Open(y0:9.0,y1:11.6,w:2.6,cols:3,rows:2),Plaza.Open(y0:13.0,y1:15.6,w:2.6,cols:3,rows:2)])
                s.place("fireescape",Downtown.X-0.72,6.7,-4.6,yaw:-.pi/2,scale:0.72);s.place("aircon",Downtown.X-0.2,8.2,-0.6,yaw:-.pi/2)
                s.box("navy",Downtown.X-0.6,3.65,5.2,1.2,0.12,6.6,0.02,1,skipBottom:false)
            }
            m.leftWall(Plaza.sign("wash2",{Signs.neon("COIN LAUNDRY",0x8fd8ff,"Futura-Bold",112)},[1.2,3.4,4.2]),-X+0.06,3.4,4.3,-6.6,-2.6);m.lamp(-7.8,3.6,-4.6,[lin(0x8fd8ff)*2.5,lin(0x8fd8ff)*6,lin(0x8fd8ff)*9],0.6)
            m.leftWall(Plaza.sign("halfd",{Signs.board("HALFMOON SKATE CO.","DOWNTOWN",0x101820,0xff7a3c,3)},[0.1,0.7,0.9]),-X+0.02,3.78,4.6,2.4,8.0)
            for z in [Float(-4.6),5.2]{m.lamp(-7.9,2.4,z,[warm*3.5,warm*6,warm*9],0.6)}
            m.place("car",-7.3,0.15,5.4,yaw:0.02);m.prop("trashbag",-7.9,0.15,-0.4);m.prop("trashbag",-7.5,0.15,-0.1,yaw:1.4);m.place("bench",-6.4,0.15,-7.4,yaw:.pi/2)
            lamp(m,5.9,-0.2);lamp(m,-5.9,-8.9)
            Slipway.plate(m,"p-k3","BIG KICK","1.15 M",0,-5.8,7.6,0.15);Slipway.plate(m,"p-k4","KICKER","0.62 M",0,5.8,-1.6,0.15);Slipway.plate(m,"p-b3","BLOCK","0.25 M",2,-5.8,-6.2,0.15)
        }
        if i != 0{ // skyline behind the frontage on both sides
            for s in [Float(-1),1]{for k in 0..<2{let h=d.range(34,64),x=s*(34+Float(k)*13+d.range(0,4)),z=d.range(-4,4);m.box(["slab","stone","brick"][Int(d.next()*2.99)],x,h/2,z,11,h,11,0,6)
                for y in stride(from:Float(12),to:h-2,by:3.4){let q=x-s*5.56;if s>0{Plaza.wall(m,q,y,y+2,z-4.8,z+4.8,g,6)}else{m.quad(V3(q,y,z+4.8),V3(q,y,z-4.8),V3(q,y+2,z-4.8),V3(q,y+2,z+4.8),g,6)};m.quad(V3(x-4.8,y,z+5.56),V3(x+4.8,y,z+5.56),V3(x+4.8,y+2,z+5.56),V3(x-4.8,y+2,z+5.56),g,6)}}}
        }
        return m
    }
}
