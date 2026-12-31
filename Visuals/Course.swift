import Cocoa
import SceneKit
/// Everything the player can hit, generated from the numbers gameplay uses. Change Park.swift, rebuild the bake, and these follow.
struct Layout{
    struct Bar{var x:Double,z:Double,width:Double,height:Double}
    var ramps:[Park.Ramp],bars:[Bar],rails:[Double]
    static let live=Layout(ramps:Park.ramps,bars:Park.barriers.map{Bar(x:$0.x,z:$0.z,width:$0.width,height:$0.height)},rails:[Park.rail])
    /// Changes whenever a collision number changes, so an old light bake is never shown on new geometry.
    var stamp:UInt32{
        var h:UInt32=2166136261
        func f(_ v:Double){h=(h ^ UInt32(bitPattern:Int32((v*1000).rounded()))) &* 16777619}
        f(Park.period);for r in ramps{f(r.x);f(r.z);f(r.width);f(r.length);f(r.rise)}
        for b in bars{f(b.x);f(b.z);f(b.width);f(b.height)};for r in rails{f(r)};f(Balance.length);f(Balance.top)
        return h
    }
}
extension Mesh{
    /// Mirrors a right-hand build to the left side of the lane.
    func flipped(_ make:(Mesh)->Void){
        let s=Mesh();make(s)
        for (k,b) in s.m{
            var g=m[k] ?? Buf();let o=UInt32(g.p.count)
            g.p += b.p.map{V3(-$0.x,$0.y,$0.z)};g.n += b.n.map{V3(-$0.x,$0.y,$0.z)};g.u += b.u
            for t in stride(from:0,to:b.i.count,by:3){g.i += [b.i[t]+o,b.i[t+2]+o,b.i[t+1]+o]}
            m[k]=g
        }
        lamps += s.lamps.map{Lamp(p:V3(-$0.p.x,$0.p.y,$0.p.z),c:$0.c,r:$0.r)}
    }
    /// Smooth profile (x, y) pulled along z. Used for transitions, banks and curved copings.
    func sweep(_ mat:String,_ pts:[V2],_ z0:Float,_ z1:Float,_ cell:Float=0.6,up:Bool=true){
        guard pts.count>1 else{return}
        var nrm=[V2](),run=[Float](repeating:0,count:pts.count)
        for i in pts.indices{
            let a=pts[max(0,i-1)],b=pts[min(pts.count-1,i+1)],t=normalize(b-a);var n=V2(-t.y,t.x);if (n.y<0) == up && abs(n.y)>1e-4{n = -n}
            nrm.append(n);if i>0{run[i]=run[i-1]+length(pts[i]-pts[i-1])}
        }
        let nz=max(1,Int(ceil((z1-z0)/cell)));var g=m[mat] ?? Buf();let o=UInt32(g.p.count),w=UInt32(pts.count)
        for j in 0...nz{let z=z0+(z1-z0)*Float(j)/Float(nz);for i in pts.indices{g.p.append(V3(pts[i].x,pts[i].y,z));g.n.append(V3(nrm[i].x,nrm[i].y,0));g.u.append(V2(z,run[i]))}}
        for j in 0..<UInt32(nz){for i in 0..<w-1{
            let a=o+j*w+i,b=a+1,c=a+w+1,d=a+w
            let q=cross(g.p[Int(b)]-g.p[Int(a)],g.p[Int(c)]-g.p[Int(a)])
            if dot(q,g.n[Int(a)]+g.n[Int(b)])>0{g.i += [a,b,c,a,c,d]}else{g.i += [a,c,b,a,d,c]}
        }}
        m[mat]=g
    }
    /// Quarter-pipe section on the right side, starting tangent to the floor. Returns the coping point.
    @discardableResult func quarter(_ mat:String,_ x:Float,_ r:Float,_ angle:Float,_ z0:Float,_ z1:Float,_ deck:Float,_ top:String,coping:String="inox")->V2{
        var p=[V2]();for k in 0...11{let t=angle*Float(k)/11;p.append(V2(x+r*sin(t),r*(1-cos(t))))}
        sweep(mat,p,z0,z1);let e=p.last!
        tube(coping,V3(e.x,e.y+0.012,z1),V3(e.x,e.y+0.012,z0),0.03,seg:10,cell:1.2)
        box(top,e.x+deck/2,e.y/2,(z0+z1)/2,deck,e.y,z1-z0,0,0.7)
        // End caps close the curved section where it stops.
        for (z,s) in [(z1,Float(1)),(z0,-1)]{for k in 0..<11{
            let a=V3(p[k].x,0,z),b=V3(p[k+1].x,0,z),c=V3(p[k+1].x,p[k+1].y,z),d=V3(p[k].x,max(0.002,p[k].y),z)
            if s>0{quad(a,b,c,d,mat,9)}else{quad(b,a,d,c,mat,9)}
        }}
        return e
    }
    /// Flat artwork lying on the floor, centred at course distance c, reading toward the rider.
    func mark(_ id:String,_ x:Float,_ c:Float,_ w:Float,_ l:Float,_ y:Float=0.004){
        quad(V3(x-w/2,y,-c+l/2),V3(x+w/2,y,-c+l/2),V3(x+w/2,y,-c-l/2),V3(x-w/2,y,-c-l/2),id,1.2,uv:Plaza.unit)
    }
    func sign(_ id:String,_ x0:Float,_ x1:Float,_ y0:Float,_ y1:Float,_ z:Float){quad(V3(x0,y0,z),V3(x1,y0,z),V3(x1,y1,z),V3(x0,y1,z),id,1.2,uv:Plaza.unit)}
    /// Art on a left-hand wall, facing the lane, reading correctly.
    func leftWall(_ id:String,_ x:Float,_ y0:Float,_ y1:Float,_ z0:Float,_ z1:Float){quad(V3(x,y0,z1),V3(x,y0,z0),V3(x,y1,z0),V3(x,y1,z1),id,0.8,uv:Plaza.unit)}
}
enum Course{
    struct Skin{var face:String,side:String,lip:String,edge:String,bar:String}
    static func skin(_ v:Venue)->Skin{
        switch v{
        case .coldstore:return Skin(face:"skate",side:"ply",lip:"inox",edge:"orange",bar:"ply")
        case .downtown:return Skin(face:"tread",side:"cast",lip:"inox",edge:"orange",bar:"cast")
        default:return Skin(face:"pour",side:"cast",lip:"inox",edge:"orange",bar:"cast")
        }
    }
    static func build(_ v:Venue,_ l:Layout = .live)->Mesh{
        Plaza.materials();Venue.materials()
        let m=Mesh(),s=skin(v)
        for (i,r) in l.ramps.enumerated(){ramp(m,r,s,v,i)}
        for (i,b) in l.bars.enumerated(){bar(m,b,s,v,i)}
        for z in l.rails{
            for d in [Float(1.0),1.75,2.5]{m.mark("chevM",0,Float(z)-d,0.62,0.42)}
            m.mark("wGRIND",0,Float(z)-3.6,1.05,0.95)
            // Runway along the rail: it is thin head-on, so the floor paint carries its length.
            for q in [Float(-1),1]{m.box("mint",q*0.42,0.002,-(Float(z)+5),0.07,0.004,10,0,1);for k in 0...4{m.box("mint",q*0.33,0.002,-(Float(z)+0.05+Float(k)*2.475),0.14,0.004,0.07,0,1)}}
        }
        return m
    }
    /// The top face is the exact plane Ride.ground returns. Paint sits within 3 mm of it.
    static func ramp(_ m:Mesh,_ r:Park.Ramp,_ s:Skin,_ v:Venue,_ i:Int){
        let x0=Float(r.x-r.width/2),x1=Float(r.x+r.width/2),z0=Float(r.z),L=Float(r.length),H=Float(r.rise),k=Float(r.slope),w=x1-x0,mid=Float(r.x)
        func at(_ x:Float,_ d:Float,_ e:Float=0)->V3{V3(x,d*k+e,-(z0+d))}
        func strip(_ mat:String,_ a:Float,_ b:Float,_ d0:Float,_ d1:Float,_ e:Float,_ cell:Float=0.35,art:Bool=false){
            m.quad(at(a,d0,e),at(b,d0,e),at(b,d1,e),at(a,d1,e),mat,cell,uv:art ? Plaza.unit:nil)
        }
        strip(s.face,x0,x1,0,L,0,0.25)
        strip(s.edge,x0,x0+0.095,0,L,0.003);strip(s.edge,x1-0.095,x1,0,L,0.003)
        strip("inox",x0+0.095,x1-0.095,0,0.16,0.002)                 // steel toe plate
        strip(s.lip,x0,x1,L-0.055,L,0.004);strip(s.edge,x0+0.095,x1-0.095,L-0.34,L-0.085,0.003)
        for j in 1..<Int((L/1.05).rounded()){let d=L*Float(j)/Float(Int((L/1.05).rounded()));strip("black",x0+0.095,x1-0.095,d-0.004,d+0.004,0.0015)}
        for d in [L*0.30,L*0.52]{strip("chevW",mid-0.62,mid+0.62,d-0.28,d+0.28,0.003,0.6,art:true)}
        for a in stride(from:Float(0.35),to:w-0.2,by:0.42){for d in [Float(0.08),L-0.21]{m.tube("inox",at(x0+a,d,0.002),at(x0+a,d,0.006),0.012,seg:6,cap:true)}}
        // Vertical cheeks and back, exactly where the rideable width and length end.
        let n=8,inset:Float=v == .coldstore ? 0.027:0   // framing stays inside the collision width
        for q in 0..<n{
            let a=max(0.02,L*Float(q)/Float(n)),b=L*Float(q+1)/Float(n)
            let c0=x0+inset,c1=x1-inset
            m.quad(V3(c0,0,-(z0+b)),V3(c0,0,-(z0+a)),at(c0,a),at(c0,b),s.side,0.3)
            m.quad(V3(c1,0,-(z0+a)),V3(c1,0,-(z0+b)),at(c1,b),at(c1,a),s.side,0.3)
        }
        m.quad(V3(x1,0,-(z0+L)),V3(x0,0,-(z0+L)),V3(x0,H,-(z0+L)),V3(x1,H,-(z0+L)),s.side,0.4)
        if v == .coldstore{ // exposed framing on the cheeks
            for q in 1...5{let d=L*Float(q)/5.2,h=d*k-0.03;if h>0.08{for x in [x0+0.014,x1-0.014]{m.box("deckwood",x,h/2,-(z0+d),0.026,h,0.07,0,1)}}}
        }
        for d in [Float(0.75),1.5,2.25]{m.mark("chevO",mid,z0-d,0.85,0.45)}
        m.mark("wKICK",mid,z0-3.3,1.15,0.95)
        let id="cheek\(i)";_=Plaza.sign(id,{Marks.plate("0\(i+1)",String(format:"%.2f M",r.rise),0)},[0,0.01,0.015])
        let c=L-0.36;m.quad(V3(x0-0.004,0.05,-(z0+c+0.15)),V3(x0-0.004,0.05,-(z0+c-0.15)),V3(x0-0.004,0.42,-(z0+c-0.15)),V3(x0-0.004,0.42,-(z0+c+0.15)),id,1,uv:Plaza.unit)
    }
    /// Solid from the floor to the clearance height. End posts show the extra 0.1 m each side that also collides.
    static func bar(_ m:Mesh,_ b:Layout.Bar,_ s:Skin,_ v:Venue,_ i:Int){
        let x=Float(b.x),z = -Float(b.z),w=Float(b.width),h=Float(b.height),D:Float=0.18
        switch v{
        case .coldstore:
            m.box("ply",x,h/2,z,w,h-0.02,D-0.03,0.004,0.4);for k in 0...4{m.box("deckwood",x-w/2+0.04+(w-0.08)*Float(k)/4,h/2-0.01,z+D/2-0.012,0.07,h-0.03,0.024,0.003)}
        case .downtown:
            let n=max(2,Int((w/0.55).rounded()));for k in 0..<n{m.box(k%2==0 ? "orange":"cream",x-w/2+w*(Float(k)+0.5)/Float(n),h/2-0.01,z,w/Float(n)-0.01,h-0.02,D,0.025,0.4)}
        default:m.box("cast",x,h/2-0.01,z,w,h-0.02,D,0.02,0.3)
        }
        if v != .downtown{let y0=h*0.22,y1=h-0.055;m.sign("hazard",x-w/2+0.03,x+w/2-0.03,y0,y1,z+D/2+0.004)}
        m.box("orange",x,h-0.018,z,w+0.01,0.036,D+0.012,0.006,0.4)
        m.box("inox",x,h-0.0015,z+D/2-0.03,w*0.8,0.003,0.03,0,1)
        for q in [Float(-1),1]{m.box("black",x+q*(w/2+0.05),h/2,z,0.10,h,D+0.03,0.01,0.4);m.box("orange",x+q*(w/2+0.05),h-0.02,z,0.104,0.04,D+0.034,0.004,1)}
        m.mark("wPOP",x,-z-3.0,1.0,0.9);m.box("cream",x,0.002,z+2.1,w,0.004,0.07,0,1)
    }
    /// Local to the rail start: z runs from 0 to -length, top face at Balance.top.
    static func rail(_ v:Venue)->Mesh{
        Plaza.materials();Venue.materials()
        let m=Mesh(),L=Float(Balance.length),T=Float(Balance.top),paint=v == .coldstore ? "yellow":v == .downtown ? "sage":"navy"
        m.box("inox",0,T-0.006,-L/2,0.12,0.012,L,0.003,0.5)                    // worn cap
        m.box(paint,0,T-0.034,-L/2,0.112,0.044,L-0.004,0.004,0.5,skipBottom:false)
        m.tube(paint,V3(0,0.115,-0.06),V3(0,0.115,-L+0.06),0.017,seg:8,cell:1.2)
        for k in 0...4{
            let z = -min(L-0.05,max(0.05,Float(k)*L/4))
            m.box(paint,0,(T-0.05)/2,z,0.06,T-0.05,0.06,0.006,0.3)
            m.box("inox",0,0.006,z,0.24,0.012,0.20,0.003,0.5)
            for a in [Float(-0.09),0.09]{for b in [Float(-0.07),0.07]{m.tube("inox",V3(a,0.012,z+b),V3(a,0.024,z+b),0.011,seg:6,cap:true)}}
            for q in [Float(-1),1]{m.quad(V3(q*0.031,0.012,z+0.004*q),V3(q*0.085,0.012,z+0.004*q),V3(q*0.031,0.10,z+0.004*q),V3(q*0.031,0.10,z+0.004*q),paint,1)}
        }
        for z in [Float(-0.035),-L+0.035]{m.box("mintglow",0,T-0.03,z+0.0365,0.10,0.034,0.004,0,1);m.box("mintglow",0,T/2-0.02,z+0.0345,0.03,T-0.10,0.004,0,1);m.box("mint",0,T-0.03,z,0.124,0.062,0.07,0.004,0.5,skipBottom:false);m.box("mint",0,T/2-0.02,z,0.066,T-0.07,0.066,0.004,0.5)}
        return m
    }
}
