import Cocoa
import SceneKit
// Compares the drawn obstacles with Explore.swift, and checks that scenery stays out of the riding area and the camera's path.
var fails=0
var seen=[String:Int]()
func check(_ ok:Bool,_ s:@autoclosure()->String){if !ok{fails+=1;let t=s(),k=String(t.split(separator:"@")[0]);if seen[k]==nil{print("FAIL",t)};seen[k,default:0]+=1}}
struct Tri{var a:V3,b:V3,c:V3,k:String}
func tris(_ m:Mesh)->[Tri]{var o=[Tri]();for k in m.keys{let g=m.m[k]!;for t in stride(from:0,to:g.i.count,by:3){o.append(Tri(a:g.p[Int(g.i[t])],b:g.p[Int(g.i[t+1])],c:g.p[Int(g.i[t+2])],k:k))}};return o}
func top(_ T:[Tri],_ x:Float,_ z:Float)->Float?{var best:Float?=nil
    for t in T{let d=(t.b.z-t.c.z)*(t.a.x-t.c.x)+(t.c.x-t.b.x)*(t.a.z-t.c.z);guard abs(d)>1e-9 else{continue}
        let u=((t.b.z-t.c.z)*(x-t.c.x)+(t.c.x-t.b.x)*(z-t.c.z))/d,v=((t.c.z-t.a.z)*(x-t.c.x)+(t.a.x-t.c.x)*(z-t.c.z))/d,w=1-u-v
        if u >= -1e-4 && v >= -1e-4 && w >= -1e-4{let y=u*t.a.y+v*t.b.y+w*t.c.y;if best==nil || y>best!{best=y}}};return best}
for v in Venue.allCases{
    let y=Yard(v);var worst=0.0,n=0
    for (i,f) in y.map.features.enumerated(){
        let single=Mesh();switch f.kind{case .ramp:Features.ramp(single,f,v,i);case .rail:Features.rail(single,f,v);case .block:Features.block(single,f,v,i);case .deck:Features.deck(single,f,v,i)}
        let m=Mesh();m.add(single,-Float(f.angle),Float(f.x),0,-Float(f.z));let T=tris(m)
        for p in 0..<13{for q in 0..<41{
            let s=(Double(p)/12-0.5)*(f.width-0.02),d=(Double(q)/40-0.5)*(f.length-0.02),x=f.x+s*cos(f.angle)+d*sin(f.angle),z=f.z-s*sin(f.angle)+d*cos(f.angle)
            guard f.inside(x,z) else{check(false,"frame \(v.name) \(i)");continue}
            let want=f.kind == .rail ? Balance.top:f.level(x,z)
            if let h=top(T,Float(x),Float(-z)){worst=max(worst,abs(Double(h)-want));n+=1;check(abs(Double(h)-want)<0.012,"\(v.name) \(f.kind) \(i) @\(s),\(d): drawn \(h) physics \(want)")}else{check(false,"\(v.name) \(i) hole @ \(s),\(d)")}}}
        // Nothing solid may stick out past the footprint. Rail feet lie flat on the ground.
        for t in T{for c in [t.a,t.b,t.c]{let g=f.local(Double(c.x),Double(-c.z)),ox=abs(g.side)-f.width/2,oz=abs(g.along)-f.length/2
            check((ox<0.008 && oz<0.008) || c.y<0.03 || (f.kind == .rail && ox<0.03),"\(v.name) \(f.kind) \(i) \(t.k) sticks out @\(max(ox,oz)) at height \(c.y)")
            if f.kind != .ramp{check(Double(c.y)<f.height+0.006,"\(v.name) \(i) \(t.k) too tall @\(c.y)")}}}
    }
    var count=0
    for m in y.parts{for t in tris(m){count+=1
        for p in 0...4{for q in 0...(4-p){let u=Float(p)/4,w=Float(q)/4,s:V3=t.a*u+t.b*w+t.c*(1-u-w),r=hypot(s.x,s.z)
            if r<32.6 && s.y>0.012 && s.y<4.4{check(false,"\(v.name) \(t.k) in the riding area @ \(s) r \(r)")}
            else if r<Yard.clear && s.y>0.62 && s.y<2.4{check(false,"\(v.name) \(t.k) in the camera path @ \(s) r \(r)")}}}}}
    for p in y.map.secrets{check(!y.map.features.contains{$0.inside(Double(p.x),Double(p.y))},"\(v.name) wheel inside an obstacle")}
    print("\(v.name): \(y.map.features.count) obstacles, \(n) samples, worst \(String(format:"%.1f",worst*1000)) mm, scenery \(count) triangles, obstacles \(tris(y.obstacles).count), materials \(Set(y.meshes.flatMap{$0.keys}).count), lamps \(y.parts[0].lamps.count), keys \(y.keys.count)")
}
print(fails==0 ? "PASS obstacles match Explore.swift":"FAILURES \(fails)");exit(fails==0 ? 0:1)
