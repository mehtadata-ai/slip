import Foundation
import simd
// Proves the visible course matches gameplay: Ride.ground, barrier heights and the rail are compared with the triangles on screen.
struct Tri{var a:V3,b:V3,c:V3}
func tris(_ m:Mesh,_ off:V3)->[Tri]{
    var out=[Tri]()
    for g in m.m.values{var k=0;while k<g.i.count{let a=g.p[Int(g.i[k])]+off,b=g.p[Int(g.i[k+1])]+off,c=g.p[Int(g.i[k+2])]+off;out.append(Tri(a:a,b:b,c:c));k+=3}}
    return out
}
/// Highest surface above (x, z), or nil.
func top(_ t:[Tri],_ x:Float,_ z:Float)->Float?{
    var best:Float?
    for q in t{
        if x<min(q.a.x,q.b.x,q.c.x)||x>max(q.a.x,q.b.x,q.c.x)||z<min(q.a.z,q.b.z,q.c.z)||z>max(q.a.z,q.b.z,q.c.z){continue}
        let bz=q.b.z-q.c.z,cb=q.c.x-q.b.x,px=x-q.c.x,pz=z-q.c.z,d:Float=bz*(q.a.x-q.c.x)+cb*(q.a.z-q.c.z);if abs(d)<1e-9{continue}
        let u:Float=(bz*px+cb*pz)/d,v:Float=((q.c.z-q.a.z)*px+(q.a.x-q.c.x)*pz)/d,w:Float=1-u-v
        if u < -1e-4||v < -1e-4||w < -1e-4{continue}
        let y=u*q.a.y+v*q.b.y+w*q.c.y;if best==nil||y>best!{best=y}
    }
    return best
}
var bad=0
func check(_ ok:Bool,_ s:String){if !ok{bad+=1;if bad<40{print("FAIL",s)}}}
for v in Venue.allCases where v.course{
    let course=tris(Course.build(v),.zero),rail=tris(Course.rail(v),V3(0,0,-Float(Park.rail)));var worst:Float=0,n=0
    var a=Ride();a.park=true
    for zi in 0..<720{for xi in 0..<29{
        let z=Double(zi)*0.1+0.033,x = -4.2+Double(xi)*0.3+0.011;a.z=z;a.x=x
        // Skip barrier bodies here. They are checked below.
        if Park.barriers.contains(where:{abs(z-$0.z)<0.2&&abs(x-$0.x)<$0.width/2+0.2}){continue}
        let e=(top(course,Float(x),Float(-z)) ?? 0)-Float(a.ground);n+=1
        if Park.ramps.contains(where:{z>$0.z+$0.length-0.02&&z<$0.z+$0.length+0.02}){continue}
        worst=max(worst,abs(e));check(e > -0.001&&e<0.0075,String(format:"%@ surface x %.2f z %.2f off by %.4f",v.name,x,z,e))
    }}
    for b in Park.barriers{
        for q in [-b.width/2-0.09,-b.width/4,0.0,b.width/2+0.09]{let y=top(course,Float(b.x+q),Float(-b.z)) ?? 0;check(abs(Double(y)-b.height)<0.003,"\(v.name) barrier at \(b.z) height \(y) want \(b.height)")}
        check((top(course,Float(b.x+b.width/2+0.13),Float(-b.z)) ?? 0)<0.01,"\(v.name) barrier too wide")
    }
    for d in [0.02,2.0,5.0,9.98]{let y=top(rail,0,Float(-(Park.rail+d))) ?? 0;check(abs(Double(y)-Balance.top)<0.002,"\(v.name) rail top \(y)")}
    let zs=rail.flatMap{[$0.a.z,$0.b.z,$0.c.z]};check(-zs.max()!>=Float(Park.rail)-0.11 && -zs.min()!<=Float(Park.rail+Balance.length)+0.11,"\(v.name) rail length")
    // Scenery must stay out of the lane up to 3.4 m, sampled across every triangle.
    var tri=0,hits=[String:(Int,V3)]()
    for i in 0..<v.count{let mesh=v.build(i);for (k,g) in mesh.m{let one=Mesh();one.m[k]=g
        for t in tris(one,V3(0,0,-Float(i)*v.chunk)){tri+=1
            if min(t.a.y,t.b.y,t.c.y)>3.4||max(t.a.y,t.b.y,t.c.y)<0.03{continue}
            for p in 0...4{for q in 0...(4-p){let u=Float(p)/4,w=Float(q)/4,o=1-u-w;let s:V3=t.a*u+t.b*w+t.c*o
                if abs(s.x)<4.55&&s.y>0.03&&s.y<3.4{let id="part \(i) "+k;hits[id]=((hits[id]?.0 ?? 0)+1,s)}}}
        }}}
    for (k,h) in hits.sorted(by:{$0.key<$1.key}){check(false,"\(v.name) scenery in lane: \(k) x\(h.0) near \(h.1)")}
    print(String(format:"%@: %d surface samples, worst %.1f mm, scenery %d triangles, obstacles %d",v.name,n,worst*1000,tri,course.count))
}
print(bad==0 ? "PASS course matches gameplay":"FAILED \(bad)");exit(bad==0 ? 0:1)
