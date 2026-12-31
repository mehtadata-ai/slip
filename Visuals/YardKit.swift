import Cocoa
import SceneKit
/// Pieces shared by the free-roam locations.
extension Mesh{
    /// Street kit coordinates from the first maps, where a frontage stands at x = 8.7, moved to a bearing and distance.
    func lot(_ bearing:Float,_ r:Float,_ y:Float=0,_ make:(Mesh)->Void){
        front(bearing,r,y){let t=Mesh();make(t);$0.add(t,0,-8.7,0,0)}
    }
    /// A block of city seen from the centre, with lit windows on the front and both sides.
    func tower(_ bearing:Float,_ r:Float,_ w:Float,_ h:Float,_ d:Float,_ mat:String,_ glass:String,_ y0:Float=2,floor:Float=3.3,cell:Float=4){
        face(bearing,r){m in
            m.box(mat,0,h/2,-d/2,w,h,d,0,cell);m.box("cast",0,h+0.15,-d/2,w+0.4,0.4,d+0.4,0,cell+2)
            for y in stride(from:y0,to:h-2.2,by:floor){
                m.quad(V3(-w/2+0.5,y,0.06),V3(w/2-0.5,y,0.06),V3(w/2-0.5,y+floor*0.6,0.06),V3(-w/2+0.5,y+floor*0.6,0.06),glass,cell+1)
                if r<75{for s in [Float(-1),1]{let x=s*(w/2+0.06);if s>0{m.quad(V3(x,y,-0.5),V3(x,y,-d+0.5),V3(x,y+floor*0.6,-d+0.5),V3(x,y+floor*0.6,-0.5),glass,cell+1)}else{m.quad(V3(x,y,-d+0.5),V3(x,y,-0.5),V3(x,y+floor*0.6,-0.5),V3(x,y+floor*0.6,-d+0.5),glass,cell+1)}}}
            }
            // Piers and floor lines break the glass into bays on whatever stands near the park
            if r<75{let n=max(2,Int((w/3.1).rounded()));for k in 0...n{m.box(mat,-w/2+0.25+(w-0.5)*Float(k)/Float(n),h/2,0.10,0.5,h-0.2,0.34,0,cell+1)}}
            if h>26{m.tube("steel",V3(w*0.2,h,-d*0.4),V3(w*0.2,h+4,-d*0.4),0.06,seg:5,cell:9);if Int(h)%3==0{m.box("redglow",w*0.2,h+4,-d*0.4,0.22,0.22,0.22,0,9)}}
        }
    }
    func city(_ a0:Float,_ a1:Float,_ r0:Float,_ rows:Int,_ lo:Float,_ hi:Float,_ seed:Int,_ mats:[String],_ glass:[String]){
        var d=Dice(seed)
        for k in 0..<rows{let r=r0+Float(k)*19;var a=a0+d.range(0,3)
            while a<a1{let w=d.range(10,17),s=w/r/rad;tower(a+s/2,r+d.range(0,5),w,d.range(lo,hi)*(1+Float(k)*0.35),13,d.pick(mats),d.pick(glass),r<48 ? 4.2:2,cell:k==0 ? 3:6);a+=s+d.range(0.4,2.6)}}
    }
    /// Curved transition around the centre with coping, deck and safety rail. Scenery: it starts where the rider turns back.
    func bank(_ mat:String,_ deck:String,_ a0:Float,_ a1:Float,_ R:Float=2.6,_ angle:Float=62,depth:Float=2.4,rail:Bool=true,coping:String="inox"){
        let t=angle*rad;var p=[V2]();for k in 0...10{let q=t*Float(k)/10;p.append(V2(Yard.edge+R*sin(q),R*(1-cos(q))))}
        ring(mat,p,a0,a1,hard:false,step:0.7);let e=p.last!
        ringTube(coping,e.x,e.y+0.012,a0,a1,0.03,seg:9)
        ring(deck,[V2(e.x,e.y),V2(e.x+depth,e.y),V2(e.x+depth,0)],a0,a1)
        ringCap(mat,p+[V2(e.x+depth,e.y)],a0,true);ringCap(mat,p+[V2(e.x+depth,e.y)],a1,false)
        guard rail else{return}
        let r=e.x+depth-0.12;around(r,a0,a1,2.1,e.y){m,_ in m.box("steel",0,0.52,0,0.05,1.04,0.05,0,2)}
        for (y,w) in [(Float(1.05),Float(0.024)),(0.70,0.010),(0.36,0.010)]{ringTube("inox",r,e.y+y,a0,a1,w,seg:6)}
    }
    static func deckTop(_ R:Float=2.6,_ angle:Float=62)->V2{V2(Yard.edge+R*sin(angle*rad),R*(1-cos(angle*rad)))}
    func floodmast(_ bearing:Float,_ r:Float,_ base:Float,_ h:Float,_ c:[V3]){
        face(bearing,r,base){m in
            m.box("granite",0,0.2,0,0.7,0.4,0.7,0.03);m.tube("steel",V3(0,0.3,0),V3(0,h,0),0.11,0.06,seg:10)
            m.box("steel",0,h-0.1,0.25,1.9,0.10,0.12,0.01,2,skipBottom:false)
            for x in [Float(-0.65),0,0.65]{m.box("black",x,h-0.3,0.4,0.5,0.26,0.32,0.03,2,skipBottom:false);m.box("lampglow",x,h-0.435,0.4,0.42,0.014,0.24,0,2,skipBottom:false)}
            m.lamp(0,h-0.55,0.8,c,0.3)}
    }
    /// Cables strung from tall poles to a ring over the centre, with pendant lights. Everything hangs above 6 m.
    func canopy(_ first:Float,_ n:Int,_ pole:Float,_ paint:String,_ rows:[Float],_ c:[V3],_ hub:[V3],bulbs:Bool=true){
        let H:Float=9.2,C:Float=8.2;func at(_ a:Float,_ r:Float,_ y:Float)->V3{V3(r*sin(a*rad),y,-r*cos(a*rad))}
        for k in 0...24{let a=Float(k)*15;if k<24{tube(paint,at(a,1.7,C),at(a+15,1.7,C),0.05,seg:7,cell:2)}}
        for a in [Float(0),60,120]{tube(paint,at(a,1.7,C),at(a+180,1.7,C),0.02,seg:5,cell:2)}
        for k in 0..<12{let p=at(Float(k)*30,1.7,C-0.09);box("lampglow",p.x,p.y,p.z,0.24,0.06,0.24,0.02,2,skipBottom:false)};lamp(0,C-0.35,0,hub,1.2)
        for k in 0..<n{let a=first+360*Float(k)/Float(n)
            tube(paint,at(a,pole,0),at(a,pole+0.5,H),0.13,0.08,seg:10,cap:true);tube("cast",at(a,pole,0),at(a,pole,0.5),0.26,0.24,seg:12,cap:true)
            let p0=at(a,1.7,C),p1=at(a,pole+0.45,H-0.1);rope("black",p0,p1,1.0,0.016,18){q in if bulbs{self.box("bulb",q.x,q.y-0.10,q.z,0.07,0.09,0.07,0.015,3,skipBottom:false)}}
            for r in rows{let t=(r-1.7)/(pole-1.25),y=C+(H-0.1-C)*t-4*t*(1-t),q=at(a,r,y);tube("black",q,q-V3(0,0.35,0),0.008,seg:4);tube(paint,q-V3(0,0.35,0),q-V3(0,0.62,0),0.07,0.34,seg:16);tube("lampglow",q-V3(0,0.585,0),q-V3(0,0.595,0),0.26,seg:14,cap:true);lamp(q.x,q.y-0.8,q.z,c,0.4)}}
    }
    func streetlamp(_ bearing:Float,_ r:Float,_ y:Float=0){lot(bearing,r,y){Plaza.lamp($0,8.7,0,-1)}}
    /// Same shape as the collectible in gameplay, stencilled small on something nearby as a hint.
    func panelArt(_ id:String,_ x:Float,_ y:Float,_ z:Float,_ w:Float,_ h:Float){sign(id,x-w/2,x+w/2,y,y+h,z)}
}
enum Horizon{
    /// Distant city on every side, with the harbour and its bridge where there is water.
    static func ring(_ v:Venue)->Mesh{
        let m=Mesh();var d=Dice(4242+v.rawValue)
        guard !v.indoor else{return m}
        let bay=v.water
        for k in 0..<104{
            let a=Float(k)/104*360,w=d.range(14,30),r=d.range(330,520)*(bay && a>205 && a<348 ? 1.25:1)
            let c:Float=v == .downtown ? 60:v == .quay ? 100:75,q=abs(remainder(a-c,360))
            let h=d.range(14,42)*(1+1.8*exp(-pow(q/34,2)))*(bay && a>205 && a<348 ? 0.6:1)
            m.face(a,r){s in s.box("farwall",0,h/2-2,0,w,h,w,0,60);let x=w*0.46,z=w/2+0.3;s.quad(V3(-x,1,z),V3(x,1,z),V3(x,h-4,z),V3(-x,h-4,z),"farwin",60,uv:Plaza.unit)}
        }
        // Low hills close the gaps between towers.
        for k in 0..<40{let a=Float(k)*9+d.range(-3,3);m.face(a,680){s in let w=d.range(90,170),h=d.range(14,46);for i in 0..<6{let t0=Float(i)/6*2-1,t1=Float(i+1)/6*2-1;func y(_ t:Float)->Float{h*(1-t*t)-6};s.quad(V3(t0*w,-6,0),V3(t1*w,-6,0),V3(t1*w,y(t1),0),V3(t0*w,y(t0),0),"farwall",200)}}}
        if bay{m.face(290,0){s in
            let z:Float = -330;s.box("farsteel",0,11,z,620,1.6,7,0,80,skipBottom:false)
            for x in [Float(-70),70]{s.box("farsteel",x,30,z,3.2,64,4,0,60);for k in 1...11{let f=Float(k);for q in [Float(-1),1]{s.tube("farsteel",V3(x,61-f*1.6,z),V3(x+q*f*5.8,12,z),0.16,seg:4,cell:200)}};s.box("farred",x,63,z,1.4,1.4,1.4,0,9)}
            for k in 0..<60{s.box("farlamp",Float(k)*10-295,13.6,z+3.6,0.7,0.5,0.4,0,9)}}}
        return m
    }
}
