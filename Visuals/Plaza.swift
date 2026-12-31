import Cocoa
import SceneKit
/// Tideworks Quay. Seven 16 m stretches, each with its own landmark, that loop every 112 m.
enum Plaza{
    static let chunk:Float=16,count=7
    static let groundX:Float=5.0
    static func materials(){
        guard Mesh.mats["brick"]==nil else{return}
        let D=Mesh.def
        let warm=lin(0xffc48a),cool=lin(0xcfe6ff)
        _=D(Mat(id:"brick",tex:"red_brick_03",tint:V3(1.05,0.95,0.9),albedo:V3(0.23,0.12,0.08),bump:1.3,scale:0.5))
        _=D(Mat(id:"factory",tex:"factory_brick",tint:V3(1.0,0.98,0.96),albedo:V3(0.27,0.18,0.13),bump:1.3,scale:0.45))
        _=D(Mat(id:"slab",tex:"concrete_slab_wall_02",tint:V3(1.05,1.05,1.07),albedo:V3(0.32,0.32,0.31),bump:1.1,scale:0.36))
        _=D(Mat(id:"cast",tex:"concrete_wall_007",tint:V3(0.95,0.96,0.98),albedo:V3(0.33,0.32,0.29),bump:1.0,scale:0.4,wet:0.8))
        _=D(Mat(id:"granite",tex:"concrete_wall_007",tint:V3(0.72,0.75,0.8),albedo:V3(0.24,0.25,0.26),rough:0.8,bump:0.6,scale:0.8,wet:0.95))
        _=D(Mat(id:"plaster",tex:"painted_plaster_wall",tint:V3(0.92,0.93,0.9),albedo:V3(0.45,0.45,0.42),scale:0.4))
        _=D(Mat(id:"paver",tex:"square_concrete_pavers",tint:V3(0.85,0.87,0.9),albedo:V3(0.22,0.2,0.18),bump:1.2,scale:0.5,wet:0.95))
        _=D(Mat(id:"corr",tex:"corrugated_iron_02",tint:V3(0.85,0.95,1.0),albedo:V3(0.28,0.3,0.31),rough:0.8,metal:0.6,bump:1.0,scale:0.2))
        _=D(Mat(id:"deckwood",tex:"weathered_planks",tint:V3(0.95,0.92,0.88),albedo:V3(0.2,0.14,0.1),bump:1.2,scale:0.5,wet:0.95))
        _=D(Mat(id:"steel",tex:"green_metal_rust",tint:V3(0.9,0.55,0.9)*0.55,albedo:V3(0.05,0.06,0.07),rough:0.9,metal:0.2,bump:0.8,scale:0.9))
        _=D(Mat(id:"black",tint:V3(repeating:0.018),albedo:V3(repeating:0.02),rough:0.38,wet:0.3))
        _=D(Mat(id:"inox",tint:V3(0.62,0.64,0.66),albedo:V3(0.5,0.5,0.5),rough:0.26,metal:1,wet:0))
        _=D(Mat(id:"cream",tint:V3(0.62,0.58,0.49),albedo:V3(0.6,0.56,0.47),rough:0.55))
        _=D(Mat(id:"orange",tint:lin(0xf0531c),albedo:lin(0xf0531c),rough:0.42,wet:0.3))
        _=D(Mat(id:"mint",tint:lin(0x5fd8bb),albedo:lin(0x5fd8bb),rough:0.45,wet:0.3))
        _=D(Mat(id:"navy",tint:lin(0x1c3a4c),albedo:lin(0x1c3a4c),rough:0.5))
        for (n,c) in [("boxA",0x9c3f24),("boxB",0x2c6470),("boxC",0xb98a3a),("boxD",0x5c6b72)]{
            _=D(Mat(id:n,tex:"rusty_painted_metal",tint:lin(c)*2.6,albedo:lin(c),rough:0.85,bump:1.2,scale:0.4))
        }
        _=D(Mat(id:"soil",tint:V3(0.05,0.035,0.025),albedo:V3(0.05,0.035,0.025),wet:0.9))
        _=D(Mat(id:"lampglow",tint:.one,albedo:.one,glow:[warm*1.2,warm*16,warm*26],kind:0))
        _=D(Mat(id:"tubeglow",tint:.one,albedo:.one,glow:[cool*1.4,cool*7,cool*9]))
        _=D(Mat(id:"bulb",tint:.one,albedo:.one,glow:[warm*3,warm*16,warm*20]))
        _=D(Mat(id:"mintglow",tint:.one,albedo:.one,glow:[lin(0x54ffd4)*1.2,lin(0x54ffd4)*4,lin(0x54ffd4)*5]))
        _=D(Mat(id:"redglow",tint:.one,albedo:.one,glow:[lin(0xff3020)*2,lin(0xff3020)*8,lin(0xff3020)*10]))
        _=D(Mat(id:"leaf",image:Signs.leaves,tint:V3(1.1,1.0,0.8),albedo:V3(0.25,0.2,0.05),kind:2))
        _=D(Mat(id:"bark",tex:"weathered_planks",tint:V3(0.7,0.68,0.65),albedo:V3(0.12,0.09,0.07),bump:1.5,scale:1.4))
        for i in 0..<count{_=D(Mat(id:"glass\(i)",tint:.one,albedo:V3(repeating:0.05),rough:0.05,wet:0,glow:[V3(0.55,0,0),V3(1.5,0,0),V3(1.9,0,0)],kind:1))}
        _=D(Mat(id:"farglass",tint:.one,albedo:V3(repeating:0.05),rough:0.05,wet:0,glow:[V3(0.5,0,0),V3(2.2,0,0),V3(3.2,0,0)],kind:1))
    }
    static func farMaterials(){
        guard Mesh.mats["farwall"]==nil else{return}
        let D=Mesh.def
        _=D(Mat(id:"farwall",tint:V3(0.10,0.12,0.15),albedo:V3(repeating:0.1),rough:0.8,wet:0))
        _=D(Mat(id:"farsteel",tint:V3(0.08,0.095,0.11),albedo:V3(repeating:0.1),rough:0.7,wet:0))
        _=D(Mat(id:"farred",tint:.one,wet:0,glow:[lin(0xff3020)*3,lin(0xff3020)*14,lin(0xff3020)*16]))
        _=D(Mat(id:"farlamp",tint:.one,wet:0,glow:[lin(0xffb169)*1.5,lin(0xffb169)*9,lin(0xffb169)*11]))
        _=D(Mat(id:"farwin",image:{art(256,512){r in
            NSColor(white:0,alpha:0).setFill();r.fill();var d=Dice(515)
            for y in 0..<40{for x in 0..<18{let v=d.next();if v<0.10{color(v<0.06 ? 0xffc27a:v<0.085 ? 0xfff0d8:0xa9cfff).setFill();CGRect(x:Double(x)*14+4,y:Double(y)*12.8+3,width:9,height:7).fill()}}}
        }},albedo:V3(repeating:0.1),wet:0,glow:[V3(repeating:0.06),V3(repeating:0.16),V3(repeating:0.34)],kind:3))
    }
    static func sign(_ id:String,_ im:@escaping()->NSImage,_ glow:[Float],kind:Float=3)->String{
        if Mesh.mats[id]==nil{Mesh.mats[id]=Mat(id:id,image:im,albedo:V3(repeating:0.4),rough:0.5,wet:0,glow:glow.map{V3(repeating:$0)},kind:kind)}
        return id
    }
    static let unit=(V2(0,1),V2(1,1),V2(1,0),V2(0,0))
    /// Rectangle facing the street from the building side.
    static func wall(_ m:Mesh,_ x:Float,_ y0:Float,_ y1:Float,_ z0:Float,_ z1:Float,_ mat:String,_ cell:Float=0.7,uv:Bool=false){
        m.quad(V3(x,y0,z0),V3(x,y0,z1),V3(x,y1,z1),V3(x,y1,z0),mat,cell,uv:uv ? unit:nil)
    }
    struct Open{var y0:Float,y1:Float,w:Float,cols:Int,rows:Int}
    /// A wall with real openings: reveals, sills, frames and recessed glass.
    static func facade(_ m:Mesh,_ x:Float,_ z0:Float,_ z1:Float,_ base:Float,_ height:Float,_ bays:Int,_ rows:[Open],_ mat:String,_ glass:String,_ frame:String="black",depth:Float=0.24,sill:String?="granite"){
        let bw=(z1-z0)/Float(bays)
        for b in 0..<bays{
            let c=z0+bw*(Float(b)+0.5);var y=base
            for r in rows{
                let a=c-r.w/2,e=c+r.w/2
                if r.y0>y+0.001{wall(m,x,y,r.y0,c-bw/2,c+bw/2,mat)}
                wall(m,x,r.y0,r.y1,c-bw/2,a,mat);wall(m,x,r.y0,r.y1,e,c+bw/2,mat)
                let g=x+depth
                m.quad(V3(x,r.y0,a),V3(g,r.y0,a),V3(g,r.y1,a),V3(x,r.y1,a),mat,0.5)
                m.quad(V3(g,r.y0,e),V3(x,r.y0,e),V3(x,r.y1,e),V3(g,r.y1,e),mat,0.5)
                m.quad(V3(x,r.y1,a),V3(g,r.y1,a),V3(g,r.y1,e),V3(x,r.y1,e),mat,0.5)
                m.quad(V3(x,r.y0,e),V3(g,r.y0,e),V3(g,r.y0,a),V3(x,r.y0,a),mat,0.5)
                wall(m,g,r.y0,r.y1,a,e,glass,1.2)
                let f:Float=0.055
                for k in 0...r.cols{m.box(frame,g-0.03,(r.y0+r.y1)/2,a+f/2+(r.w-f)*Float(k)/Float(r.cols),0.07,r.y1-r.y0,f,0,2)}
                for k in 0...r.rows{m.box(frame,g-0.03,r.y0+f/2+(r.y1-r.y0-f)*Float(k)/Float(r.rows),c,0.07,f,r.w,0,2,skipBottom:false)}
                if let s=sill,r.y0>0.5{m.box(s,x-0.03,r.y0-0.05,c,0.2,0.1,r.w+0.2,0.015,1.2,skipBottom:false)}
                y=r.y1
            }
            if base+height>y+0.001{wall(m,x,y,base+height,c-bw/2,c+bw/2,mat)}
        }
    }
    static func shell(_ m:Mesh,_ x0:Float,_ x1:Float,_ y0:Float,_ y1:Float,_ z0:Float,_ z1:Float,_ mat:String,roof:String="cast"){
        // Side, rear and roof planes. The street face comes from facade().
        m.quad(V3(x0,y0,z1),V3(x1,y0,z1),V3(x1,y1,z1),V3(x0,y1,z1),mat,1.0)
        m.quad(V3(x1,y0,z0),V3(x0,y0,z0),V3(x0,y1,z0),V3(x1,y1,z0),mat,1.0)
        m.quad(V3(x0,y1,z1),V3(x1,y1,z1),V3(x1,y1,z0),V3(x0,y1,z0),roof,2)
        m.quad(V3(x1,y0,z1),V3(x1,y0,z0),V3(x1,y1,z0),V3(x1,y1,z1),mat,3)
    }
    static func lamp(_ m:Mesh,_ x:Float,_ z:Float,_ dir:Float){
        m.box("granite",x,0.2,z,0.42,0.16,0.42,0.02)
        m.tube("steel",V3(x,0.2,z),V3(x,1.1,z),0.075,0.065,seg:12,cap:true)
        m.tube("steel",V3(x,1.1,z),V3(x,5.3,z),0.048,0.036,seg:10)
        m.box("orange",x,1.12,z,0.15,0.05,0.15,0.01)
        m.tube("steel",V3(x,5.25,z),V3(x+dir*0.5,5.55,z),0.034,seg:8)
        m.box("black",x+dir*1.05,5.58,z,1.25,0.055,0.24,0.015,2,skipBottom:false)
        m.box("lampglow",x+dir*1.12,5.543,z,0.95,0.016,0.15,0,2,skipBottom:false)
        let w=lin(0xffc48a);m.lamp(x+dir*1.12,5.48,z,[w*0.6,w*10,w*15],0.3)
    }
    static func tree(_ m:Mesh,_ x:Float,_ z:Float,_ h:Float,_ seed:Int){
        var d=Dice(seed)
        m.box("granite",x,0.24,z,1.5,0.22,1.5,0.03);m.box("soil",x,0.352,z,1.3,0.02,1.3)
        var tips=[V3]()
        func grow(_ p:V3,_ v:V3,_ len:Float,_ r:Float,_ depth:Int){
            var a=p,dir=v
            for _ in 0..<3{
                dir=normalize(dir+V3(d.range(-0.16,0.16),d.range(-0.02,0.12),d.range(-0.16,0.16)))
                let b=a+dir*len/3;m.tube("bark",a,b,r,r*0.86,seg:depth==0 ? 9:5,cell:1.5);a=b
            }
            if depth>=2{tips.append(a);tips.append(a-dir*len*0.35)}
            if depth>=3{return}
            let n=depth==0 ? 5:3,o=d.next()*6.28
            for k in 0..<n{
                let an=o+Float(k)/Float(n)*6.283
                let s=normalize(dir*0.75+V3(cos(an),d.range(0.05,0.5),sin(an))*0.85)
                grow(a,s,len*d.range(0.55,0.72),r*0.56,depth+1)
            }
        }
        grow(V3(x,0.35,z),V3(0.03,1,0.02),h*0.42,0.085,0)
        for t in tips{for _ in 0..<5{
            let c=t+V3(d.range(-0.3,0.3),d.range(-0.2,0.32),d.range(-0.3,0.3)),s=d.range(0.22,0.4)
            let a=normalize(V3(d.range(-1,1),d.range(-0.4,0.4),d.range(-1,1))),n=normalize(V3(d.range(-1,1),d.range(0.1,1),d.range(-1,1)))
            let b=normalize(cross(n,a))
            m.quad(c-a*s-b*s,c+a*s-b*s,c+a*s+b*s,c-a*s+b*s,"leaf",9,uv:unit)
        }}
    }
    static func container(_ m:Mesh,_ x:Float,_ y:Float,_ z:Float,_ mat:String,_ yaw:Float=0){
        m.box(mat,x,y+1.3,z,2.44,2.55,6.06,0.03,1.2,yaw:yaw)
        for a in [Float(-1.2),1.2]{for b in [Float(-3),3]{
            let r=cos(yaw),q=sin(yaw);m.box("steel",x+a*r+b*q,y+1.3,z-a*q+b*r,0.14,2.62,0.14,0,3,yaw:yaw)
        }}
    }
    static func string(_ m:Mesh,_ a:V3,_ b:V3,_ sag:Float){
        var k=0;let w=lin(0xffa95c)
        m.rope("black",a,b,sag,0.012,16){p in
            m.box("black",p.x,p.y-0.05,p.z,0.035,0.06,0.035,0,3);m.box("bulb",p.x,p.y-0.12,p.z,0.06,0.08,0.06,0.015,3,skipBottom:false)
            k+=1;if k%4==0{m.lamp(p.x,p.y-0.2,p.z,[w*0.15,w*4,w*6.5],0.1)}
        }
    }
    static func build(_ i:Int)->Mesh{
        materials()
        let m=Mesh();var d=Dice(i*97+11);let g="glass\(i)"
        // Quay edge, boardwalk and railing over the water.
        m.box("granite",-5.24,0.17,0,0.48,0.34,16,0.025,0.4);m.box("inox",-5.012,0.325,0,0.03,0.03,16,0,1)
        m.box("deckwood",-6.75,0.1,0,2.54,0.2,16,0,0.4);m.box("granite",-8.15,0.06,0,0.3,0.34,16,0.02,0.6)
        m.box("cast",-8.2,-1.2,0,0.32,2.2,16,0,1)
        for k in 0..<8{
            let z=Float(k)*2-7
            m.box("steel",-8.1,0.78,z,0.05,1.1,0.09,0.01,2);m.box("steel",-8.1,0.24,z,0.16,0.02,0.18,0,2)
            if k%2==0{m.tube("cast",V3(-8.6,-2.4,z),V3(-8.6,0.0,z),0.16,seg:8,cap:true)}
        }
        for y in [Float(0.42),0.62,0.82,1.02]{m.tube("inox",V3(-8.1,y,8),V3(-8.1,y,-8),0.008,seg:5,cell:4)}
        m.box("deckwood",-8.1,1.33,0,0.14,0.05,16,0.012,0.8,skipBottom:false)
        for k in 0..<4{
            let z=Float(k)*4-6
            m.tube("black",V3(-5.75,0.2,z),V3(-5.75,0.86,z),0.07,seg:12,cap:true)
            m.tube("lampglow",V3(-5.75,0.76,z),V3(-5.75,0.80,z),0.072,seg:12)
            let w=lin(0xffb169);if k%2==0{m.lamp(-5.62,0.78,z,[.zero,w*0.8,w*1.3],0.1)}
        }
        lamp(m,-6.0,-4,1);lamp(m,6.0,4,-1)
        // Sidewalk.
        m.box("granite",5.2,0.08,0,0.4,0.17,16,0.02,0.4);m.box("paver",7.05,0.07,0,3.3,0.16,16,0,0.4)
        m.box("steel",4.86,0.006,-2,0.22,0.012,0.9);m.box("steel",4.86,0.006,6,0.22,0.012,0.9)
        let X:Float=8.7
        switch i{
        case 0: // Red brick warehouse
            facade(m,X,-8,8,0.14,12.6,5,[Open(y0:0.5,y1:3.4,w:2.2,cols:3,rows:3),Open(y0:4.8,y1:7.4,w:1.9,cols:3,rows:4),Open(y0:8.6,y1:11.0,w:1.9,cols:3,rows:4)],"brick",g)
            shell(m,X,19,0.14,12.74,-8,8,"brick")
            m.box("cast",X-0.05,4.1,0,0.35,0.3,16,0.03);m.box("cast",X-0.12,12.75,0,0.5,0.35,16,0.05)
            for z in [Float(-8),-4.8,-1.6,1.6,4.8,8]{m.box("brick",X-0.09,6.4,z,0.22,12.4,0.5,0.02)}
            wall(m,X-0.24,11.35,12.35,-5.2,5.2,sign("tideworks",{Signs.board("TIDEWORKS","ROPE & SAIL  /  EST. 1911",0x20323a,0xe9dcc0,1)},[0.02,0.10,0.14]),1,uv:true)
            m.place("fireescape",X-0.72,6.9,-3.2,yaw:-.pi/2,scale:0.72)
            m.place("bench",6.0,0.15,-1.0,yaw:-.pi/2);m.place("bin",6.1,0.15,0.9);m.place("hydrant",5.75,0.15,-6.4,yaw:-1.2)
            tree(m,-6.9,3.5,4.6,3)
        case 1: // Skate shop on the corner, glazed at street level
            facade(m,X,-8,2.5,0.14,8.8,3,[Open(y0:0.32,y1:3.5,w:3.1,cols:2,rows:1),Open(y0:4.9,y1:7.6,w:2.3,cols:2,rows:2)],"plaster",g)
            shell(m,X,17,0.14,8.94,-8,2.5,"plaster")
            m.box("navy",X-0.1,4.1,-2.75,0.34,0.62,10.5,0.02)
            wall(m,X-0.28,3.84,4.36,-7.6,2.1,sign("halfmoon",{Signs.neon("HALFMOON SKATE CO.",0xfff2dc,"Futura-Bold",62)},[1.2,3.4,4.2]),1,uv:true)
            for k in 0..<3{ // striped awnings
                let c=Float(k)*3.5-6.25
                for s in 0..<8{let z0=c-1.55+Float(s)*0.3875;m.quad(V3(X-1.35,3.02,z0),V3(X-1.35,3.02,z0+0.3875),V3(X-0.02,3.62,z0+0.3875),V3(X-0.02,3.62,z0),s%2==0 ? "orange":"cream",1)
                    m.quad(V3(X-1.35,2.84,z0),V3(X-1.35,2.84,z0+0.3875),V3(X-1.35,3.02,z0+0.3875),V3(X-1.35,3.02,z0),s%2==0 ? "orange":"cream",1)}
            }
            m.quad(V3(X-0.9,5.0,2.62),V3(X-0.1,5.0,2.62),V3(X-0.1,8.2,2.62),V3(X-0.9,8.2,2.62),sign("blade",{Signs.blade("SKATE",0x101820,0xff7a3c)},[0.9,4.0,5.0]),1,uv:unit)
            m.box("black",X-0.5,6.6,2.56,0.86,3.28,0.1);m.lamp(X-0.9,6.4,3.2,[.zero,lin(0xff7a3c)*6,lin(0xff7a3c)*9],0.4)
            for z in [Float(-6.2),-2.7,0.8]{m.lamp(X-0.5,2.3,z,[.zero,lin(0xffd2a0)*7,lin(0xffd2a0)*10],0.5)}
            // Alley with a fire-lit back wall and stacked crates.
            wall(m,15.5,0.14,7,2.5,8,"factory");m.box("cast",X+1.9,3.1,5.25,0.3,0.25,5.4)
            m.place("aircon",X+3,2.3,2.8);m.place("utility",X+0.6,0.15,3.0,yaw:-.pi/2);m.place("crate",X+0.4,0.15,4.4,yaw:0.3);m.place("crate",X+0.42,0.4,4.42,yaw:0.7)
            m.box("tubeglow",X+2.2,2.95,5.2,0.06,0.05,2.4,0,3,skipBottom:false);m.lamp(X+2.0,2.8,5.2,[.zero,lin(0xcfe6ff)*5,lin(0xcfe6ff)*7],0.5)
            m.place("cafe",7.2,0.15,-5.4,yaw:0.2);m.place("cafe",7.3,0.15,-0.4,yaw:-0.3);tree(m,6.4,7.0,4.4,8)
        case 2: // Cast concrete hall with the mural, crossed by a footbridge
            wall(m,X,0.14,1.1,-8,8,"slab");wall(m,X,6.6,9.4,-8,8,"slab");wall(m,X,1.1,6.6,-8,-6.4,"slab");wall(m,X,1.1,6.6,6.4,8,"slab")
            wall(m,X-0.02,1.1,6.6,-6.4,6.4,sign("mural",Signs.mural,[0,0,0.004],kind:0),0.6,uv:true)
            shell(m,X,18,0.14,9.54,-8,8,"slab");m.box("cast",X-0.1,9.5,0,0.4,0.3,16,0.04)
            for z in stride(from:Float(-5),through:5,by:5){m.box("black",X-0.4,7.05,z,0.7,0.06,0.3,0.01,2,skipBottom:false);m.box("lampglow",X-0.6,7.01,z,0.2,0.02,0.24,0,3,skipBottom:false);m.lamp(X-0.7,6.85,z,[.zero,lin(0xffd9a8)*8,lin(0xffd9a8)*13],0.2)}
            // Footbridge
            for z in [Float(-6.6),-4.2]{
                m.box("steel",0,5.7,z,19,0.42,0.12,0,1.5,skipBottom:false);m.box("steel",0,7.5,z,19,0.14,0.12,0,2,skipBottom:false)
                for k in 0..<12{let x=Float(k)*1.6-8.8;m.box("steel",x,6.6,z,0.09,1.8,0.09,0,3);m.tube("steel",V3(x,5.9,z),V3(x+1.6,7.45,z),0.025,seg:5,cell:3)}
            }
            m.box("deckwood",0,5.86,-5.4,19,0.1,2.4,0,1,skipBottom:false)
            for x in [Float(-9.2),9.0]{for z in [Float(-6.6),-4.2]{m.box("cast",x,2.8,z,0.5,5.6,0.5,0.04)}}
            m.box("mintglow",0,5.47,-4.13,18.4,0.035,0.02,0,2);m.lamp(-3,5.35,-4,[.zero,lin(0x54ffd4)*3,lin(0x54ffd4)*4],0.5);m.lamp(3,5.35,-4,[.zero,lin(0x54ffd4)*3,lin(0x54ffd4)*4],0.5)
            m.quad(V3(-2.4,6.0,-4.12),V3(2.4,6.0,-4.12),V3(2.4,7.2,-4.12),V3(-2.4,7.2,-4.12),sign("quay",{Signs.board("TIDEWORKS QUAY","PIER 9  /  BOATHOUSE  /  FERRY",0x0f2229,0x73ffdc,4)},[0.25,0.7,0.8]),1,uv:unit)
            m.place("planter",6.0,0.15,6.4,yaw:.pi/2);m.place("shrubB",6.0,0.45,6.4,scale:0.7);m.place("lifebuoy",-7.96,0.85,4.6,yaw:.pi/2)
        case 3: // Open plaza: steps, sculpture, view through to the city
            for k in 0..<6{let f=Float(k);m.box("cast",X+0.6+f*0.9,0.14+(f+1)*0.21,0,0.92,(f+1)*0.42,16,0.02,0.6)}
            m.box("paver",20,2.5,0,11,0.2,16,0,1.5)
            for z in [Float(-3.2),3.2]{for s in [Float(-0.05),0.05]{m.tube("inox",V3(X+0.4,1.05,z+s*8),V3(X+5.6,3.5,z+s*8),0.022,seg:7,cell:3)};for k in 0..<4{m.tube("inox",V3(X+0.6+Float(k)*1.5,0.3+Float(k)*0.7,z),V3(X+0.6+Float(k)*1.5,1.14+Float(k)*0.705,z),0.02,seg:6,cell:3)}}
            // Tidal ring sculpture
            let c=V3(16.5,6.2,0),R:Float=3.4;var last=c+V3(0,R,0)
            for k in 1...40{let a=Float(k)/40*6.2832;let p=c+V3(sin(a)*R*0.35,cos(a)*R,sin(a)*R);m.tube("orange",last,p,0.24+0.1*sin(a*2),seg:10,cell:2);last=p}
            m.lamp(14.2,3.2,0,[.zero,lin(0xffc890)*18,lin(0xffc890)*24],0.3)
            tree(m,6.6,-5.6,5.2,21);tree(m,6.6,5.8,5.0,34);m.place("bench",6.4,0.15,0.4,yaw:-.pi/2)
            string(m,V3(-6.0,5.0,-4),V3(6.0,5.0,4),0.7);string(m,V3(-6.0,5.0,-4),V3(6.6,4.4,-5.6),0.6)
        case 4: // Pier 9 boathouse
            facade(m,X,-8,8,0.14,4.4,2,[Open(y0:0.14,y1:3.9,w:5.4,cols:6,rows:4)],"corr",g,"orange",depth:0.35,sill:nil)
            for k in 0..<2{ // saw-tooth roof
                let z=Float(k)*8-8
                m.quad(V3(X,4.54,z),V3(X,4.54,z+8),V3(X,7.6,z+0.6),V3(X,7.6,z+0.55),"corr",0.8)
                m.quad(V3(X,4.54,z+8),V3(19,4.54,z+8),V3(19,7.6,z+0.6),V3(X,7.6,z+0.6),"corr",1.5)
                m.quad(V3(19,4.54,z),V3(X,4.54,z),V3(X,7.6,z+0.55),V3(19,7.6,z+0.55),g,1.5)
                m.box("orange",X-0.05,7.62,z+0.6,0.2,0.16,0.2)
            }
            wall(m,X-0.06,4.7,6.3,-7.6,-3.0,sign("pier9",{Signs.neon("PIER 9",0xff6a2b,"Futura-CondensedExtraBold",220)},[1.5,4.5,5.5]),1,uv:true)
            m.lamp(X-1.2,5.4,-5.2,[.zero,lin(0xff6a2b)*8,lin(0xff6a2b)*12],0.5)
            for z in [Float(-4),4]{m.lamp(X-0.6,2.2,z,[.zero,lin(0xffc890)*9,lin(0xffc890)*13],0.7)}
            shell(m,X,19,0.14,4.54,-8,8,"corr")
            m.place("barrel",6.4,0.15,-6.9,tint:V3(0.5,0.9,0.95));m.place("barrel",7.05,0.15,-6.6,yaw:1,tint:V3(0.5,0.9,0.95));m.place("barrier",6.6,0.15,2.4,yaw:.pi/2)
            // Quay crane, standing over the water
            for x in [Float(-13),-9.6]{for z in [Float(-3),3]{m.box("orange",x,3.6,z,0.4,10.6,0.4,0.03,2);m.tube("orange",V3(x,1,z),V3(x,8.5,-z),0.08,seg:6,cell:3)}}
            m.box("orange",-11.3,9.2,0,4.4,0.7,7,0.05,2,skipBottom:false);m.box("cream",-11.3,11,0.5,2.6,2.6,3.2,0.08,1.5);m.box("farglass",-11.3,11.3,2.13,2.0,1.1,0.03,0,3)
            m.tube("orange",V3(-11.3,12.2,-0.5),V3(-14.5,23,-15),0.34,0.16,seg:4,cell:3);m.tube("orange",V3(-11.3,15.8,2.4),V3(-14.5,23,-15),0.05,seg:5,cell:6);m.tube("orange",V3(-11.3,12,0.6),V3(-11.3,15.8,2.4),0.14,seg:5,cell:3)
            m.tube("black",V3(-14.5,22.8,-15),V3(-14.5,7,-15),0.03,seg:4,cell:9);m.box("redglow",-14.5,23.3,-15,0.25,0.25,0.25,0,3)
        case 5: // Modern studio block with timber fins
            facade(m,X,-8,8,0.14,14.2,4,[Open(y0:0.3,y1:3.9,w:3.6,cols:2,rows:1),Open(y0:4.6,y1:7.6,w:3.6,cols:3,rows:1),Open(y0:8.1,y1:11.0,w:3.6,cols:3,rows:1),Open(y0:11.5,y1:14.0,w:3.6,cols:3,rows:1)],"cast",g,depth:0.4,sill:nil)
            shell(m,X,20,0.14,14.34,-8,8,"cast")
            for k in 0..<33{let z=Float(k)*0.5-8;if (k/4)%2==0{m.box("deckwood",X-0.28,9.3,z,0.34,9.6,0.07,0,1.4)}}
            m.box("cast",X-0.75,4.25,0,1.7,0.24,16,0.03,0.8,skipBottom:false)
            for k in 0..<5{let z=Float(k)*3.4-6.8;m.box("lampglow",X-0.9,4.12,z,0.7,0.02,0.09,0,3,skipBottom:false);m.lamp(X-0.9,4.0,z,[.zero,lin(0xffc890)*5,lin(0xffc890)*8],0.3)}
            for k in 0..<3{wall(m,X-0.03,0.9,2.7,Float(k)*4-2.6,Float(k)*4-1.4,sign("poster\(k)",{Signs.poster(k)},[0,0.05,0.07],kind:0),0.5,uv:true)}
            m.place("planter",6.3,0.15,-5,yaw:.pi/2);m.place("shrubA",6.3,0.4,-5,scale:0.62);m.place("planter",6.3,0.15,-1.6,yaw:.pi/2);m.place("shrubB",6.3,0.4,-1.6,scale:0.7);m.place("bin",6.0,0.15,1.2,yaw:2)
            // Container barge
            m.box("navy",-15.5,-1.1,0,6.4,1.6,15.6,0.25,1.5);m.box("steel",-15.5,-0.25,0,6.0,0.1,15.2)
            for (x,y,z,c) in [(Float(-16.8),Float(-0.2),Float(-4),"boxA"),(-16.8,-0.2,2.6,"boxB"),(-14.1,-0.2,-4,"boxD"),(-14.1,-0.2,2.6,"boxC"),(-16.8,2.4,-3.6,"boxC"),(-16.8,2.4,2.8,"boxA"),(-14.1,2.4,-3.9,"boxB")]{container(m,x,y,z,c)}
        default: // Factory brick with the painted ferry advert and a water tower
            facade(m,X,-8,3,0.14,10.2,3,[Open(y0:1.0,y1:3.3,w:2.4,cols:4,rows:3),Open(y0:4.9,y1:7.9,w:2.4,cols:4,rows:4)],"factory",g)
            wall(m,X,0.14,10.34,3,8,"factory");wall(m,X-0.015,2.6,7.4,3.1,7.9,sign("ghost",Signs.ghost,[0,0.004,0.006],kind:0),0.5,uv:true)
            shell(m,X,18,0.14,10.34,-8,8,"factory");m.box("cast",X-0.08,10.4,0,0.4,0.28,16,0.04)
            for s in [Float(-1),1]{for t in [Float(-1),1]{m.tube("steel",V3(12.6+s*1.1,10.4,-3+t*1.1),V3(12.6+s*0.9,14,-3+t*0.9),0.08,seg:6,cell:3)}}
            m.tube("deckwood",V3(12.6,14,-3),V3(12.6,17,-3),1.6,1.55,seg:20,cell:1.5);m.tube("steel",V3(12.6,17,-3),V3(12.6,18.1,-3),1.7,0.05,seg:20)
            m.place("car",7.35,0.15,-3.6,yaw:0.03);m.place("aircon",X-0.2,4.2,1.2,yaw:-.pi/2);m.place("utility",X-0.35,0.15,2.6,yaw:-.pi/2)
            m.place("bench",-7.2,0.2,2,yaw:.pi/2);m.place("bench",-7.2,0.2,5,yaw:.pi/2);m.place("lifebuoy",-7.96,0.85,-1.4,yaw:.pi/2)
            string(m,V3(-6.0,5.2,-4),V3(X,6.0,2),0.8);string(m,V3(X,6.0,2),V3(-6.0,5.2,-20+16),1.1)
            // Moored workboat
            m.box("cream",-13,-0.9,0,3.0,1.3,8,0.35,1.5);m.box("mint",-13,-0.35,0,3.08,0.16,8.08,0.05,2);m.box("cream",-13,0.9,0.8,2.0,2.0,2.6,0.12,1.2);m.box("farglass",-13,1.3,2.13,1.7,0.6,0.02,0,3);m.box("farglass",-11.98,1.3,0.8,0.02,0.6,2.1,0,3);m.tube("inox",V3(-13,1.9,0.8),V3(-13,5,0.8),0.04,seg:6);m.box("redglow",-13,5.05,0.8,0.1,0.1,0.1,0,3)
        }
        // City depth behind the street frontage.
        let n=i==3 ? 5:3
        for k in 0..<n{
            let w=d.range(6,11),h=d.range(14,34)*(i==3 && k<2 ? 0.7:1),x=24+Float(k)*9+d.range(0,6),z=d.range(-5,5)
            let mat=["slab","brick","cast"][Int(d.next()*2.99)]
            m.box(mat,x,h/2,z,w,h,w,0,4)
            for y in stride(from:Float(1.5),to:h-1.8,by:3.2){wall(m,x-w/2-0.05,y,y+1.9,z-w/2+0.5,z+w/2-0.5,g,6);m.quad(V3(x-w/2+0.5,y,z+w/2+0.05),V3(x+w/2-0.5,y,z+w/2+0.05),V3(x+w/2-0.5,y+1.9,z+w/2+0.05),V3(x-w/2+0.5,y+1.9,z+w/2+0.05),g,6)}
        }
        return m
    }
    /// Distant skyline and the harbour bridge. Travels with the camera, so it reads as kilometres away.
    static func horizon()->Mesh{
        materials();farMaterials();let m=Mesh();var d=Dice(4242)
        for k in 0..<46{
            let t=Float(k)/45,a = -1.45+t*1.75
            let r=d.range(330,520),w=d.range(14,30),h=d.range(14,46)*(1+1.6*exp(-pow((a+0.62)*4.2,2)))
            m.box("farwall",sin(a)*r,h/2-2,-cos(a)*r,w,h,w,0,60,yaw:-a);
            let c=V3(sin(a)*r,0,-cos(a)*r),f=V3(-sin(a),0,cos(a)),s=V3(cos(a),0,sin(a))
            let o=c+f*(w/2+0.3)
            m.quad(o-s*(w*0.46)+V3(0,1,0),o+s*(w*0.46)+V3(0,1,0),o+s*(w*0.46)+V3(0,h-4,0),o-s*(w*0.46)+V3(0,h-4,0),"farwin",60,uv:unit)
        }
        // Cable-stayed bridge across the harbour mouth
        let z:Float = -300
        m.box("farsteel",-150,11,z,560,1.6,7,0,80,skipBottom:false)
        for x in [Float(-120),-10]{
            m.box("farsteel",x,30,z,3.2,64,4,0,60)
            for k in 1...11{let f=Float(k);for s in [Float(-1),1]{m.tube("farsteel",V3(x,61-f*1.6,z),V3(x+s*f*5.0,12,z),0.16,seg:4,cell:200)}}
            m.box("farred",x,63,z,1.4,1.4,1.4,0,9)
        }
        for k in 0..<56{m.box("farlamp",Float(k)*10-430,13.6,z+3.6,0.7,0.5,0.4,0,9)}
        return m
    }
    static func ground(_ i:Int)->Mesh{
        let m=Mesh();m.quad(V3(-5,0,8),V3(5,0,8),V3(5,0,-8),V3(-5,0,-8),"ground",2);return m
    }
}
