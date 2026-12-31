import Cocoa
import SceneKit
import Metal
/// Free-roam locations. A yard is one complete place seen from every side, built around the obstacles in Explore.swift.
/// Bearings follow gameplay: 0 is north (+z in the simulation, -z on screen), 90 is east.
final class Yard{
    static let span:Float=68          // ground textures cover this square
    static let edge:Float=32.65       // first scenery. The rider turns back at Arena.radius
    static let clear:Float=34.15      // nothing between 0.55 m and 2.4 m high closer than this, so the chase camera never clips
    static let lightSize=1024
    let venue:Venue,map:Arena,parts:[Mesh],obstacles:Mesh,plan:Plan
    let root=Node();var nodes=[Node](),ground:SCNMaterial!,lit:Mood?,wheels=[Node](),light:MTLTexture?
    /// Lamps that can light the board: x, height, z in render space.
    let keys:[V3]
    struct Plan{
        var a:(scan:String,tint:V3,scale:Float),b:(scan:String,tint:V3,scale:Float)
        var kind:Float               // 0 poured slabs, 1 panels, 2 pavers
        var slab:V2,puddle:Float=0,damp:Float=0,bump:Float=1
        var albedo:V3
    }
    init(_ v:Venue){
        venue=v;map=Arena(v.rawValue)
        Plaza.materials();Plaza.farMaterials();Venue.materials();Yard.materials()
        let m=Mesh()
        switch v{
        case .slipway:YardSlipway.build(m);plan=YardSlipway.plan
        case .coldstore:YardCold.build(m);plan=YardCold.plan
        case .downtown:YardCanal.build(m);plan=YardCanal.plan
        case .quay:YardQuay.build(m);plan=YardQuay.plan
        }
        parts=m.sectors(8)
        obstacles=Features.build(v,map)
        keys=m.lamps.filter{max($0.c[0].max(),$0.c[2].max())>5 && $0.p.y>2 && $0.p.y<9 && hypot($0.p.x,$0.p.z)<46}.map{$0.p}
        parts[0].lamps=m.lamps
    }
    var meshes:[Mesh]{parts+[obstacles]}
    var paint:NSImage{
        switch venue{
        case .slipway:return Floor.paint(map){YardSlipway.floor($0)}
        case .coldstore:return Floor.paint(map){YardCold.floor($0)}
        case .downtown:return Floor.paint(map){YardCanal.floor($0)}
        case .quay:return Floor.paint(map){YardQuay.floor($0)}
        }
    }
    var zones:NSImage{
        switch venue{
        case .slipway:return Floor.zones{YardSlipway.zones()}
        case .coldstore:return Floor.zones{YardCold.zones()}
        case .downtown:return Floor.zones{YardCanal.zones()}
        case .quay:return Floor.zones{YardQuay.zones()}
        }
    }
    /// Changes whenever gameplay moves or resizes an obstacle, so stale light is never shown.
    static func stamp(_ a:Arena)->UInt32{
        var h:UInt32=2166136261
        func f(_ v:Double){h=(h ^ UInt32(bitPattern:Int32((v*1000).rounded()))) &* 16777619}
        f(Arena.radius);f(Balance.top)
        for q in a.features{f([.ramp:1,.rail:2,.block:3,.deck:4][q.kind]!);for v in [q.x,q.z,q.angle,q.length,q.width,q.height]{f(v)}}
        return h
    }
    static func texel(_ i:Int)->V2{V2((Float(i%lightSize)+0.5)/Float(lightSize)*span-span/2,(Float(i/lightSize)+0.5)/Float(lightSize)*span-span/2)}
    struct Lit{var verts:[[String:[SIMD4<Float>]]],ground:[Float16]}
    static func file(_ v:Venue,_ m:Mood)->String{"bake/yard-\(v.name)-\(m.name).bin"}
    func load(_ mood:Mood)->Lit?{
        guard let z=Assets.data(Yard.file(venue,mood)),let d=try? (z as NSData).decompressed(using:.lzfse) as Data else{NSLog("SLIP no light bake for \(venue.name). Run Tools/yardbake.");return nil}
        let total=meshes.reduce(0){$0+$1.m.values.reduce(0){$0+$1.p.count}},n=Yard.lightSize*Yard.lightSize
        guard d.count==4+(total+n)*8,d.withUnsafeBytes({$0.loadUnaligned(as:UInt32.self)})==UInt32(total) &+ Yard.stamp(map) else{
            NSLog("SLIP light bake for \(venue.name) does not match Explore.swift. Run Tools/yardbake.");return nil}
        return d.withUnsafeBytes{raw in
            var o=4,out=[[String:[SIMD4<Float>]]]()
            for mesh in meshes{var g=[String:[SIMD4<Float>]]()
                for k in mesh.keys{let c=mesh.m[k]!.p.count
                    g[k]=(0..<c).map{SIMD4<Float>(raw.loadUnaligned(fromByteOffset:o+$0*8,as:SIMD4<Float16>.self))};o+=c*8}
                out.append(g)}
            return Lit(verts:out,ground:Array(UnsafeRawBufferPointer(rebasing:raw[o...]).bindMemory(to:Float16.self)))
        }
    }
    static func materials(){
        guard Mesh.mats["gravel"]==nil else{return}
        let D=Mesh.def
        func g(_ c:Int,_ a:Float,_ b:Float,_ e:Float)->[V3]{[lin(c)*a,lin(c)*b,lin(c)*e]}
        _=D(Mat(id:"gravel",tex:"concrete_floor_worn_001",tint:V3(1.25,1.16,1.0),albedo:V3(0.2,0.18,0.15),bump:1.4,scale:0.6,wet:0.7))
        _=D(Mat(id:"grass",tex:"concrete_floor_worn_001",tint:V3(0.62,0.85,0.34),albedo:V3(0.08,0.1,0.04),bump:2,scale:1.1,wet:0.4))
        _=D(Mat(id:"steelblue",tex:"rusty_painted_metal",tint:lin(0x3f5a5c)*2.4,albedo:lin(0x3f5a5c),rough:0.7,scale:0.35,wet:0))
        _=D(Mat(id:"boards",tex:"weathered_planks",tint:V3(1.35,1.18,0.98),albedo:V3(0.3,0.22,0.15),bump:1.0,scale:0.5,wet:0.7))
        _=D(Mat(id:"oldstone",tex:"concrete_wall_007",tint:V3(0.86,0.80,0.70),albedo:V3(0.3,0.27,0.22),bump:1.6,scale:0.32,wet:0.9))
        _=D(Mat(id:"white",tint:V3(0.82,0.81,0.76),albedo:V3(0.78,0.77,0.72),rough:0.6,wet:0.3))
        _=D(Mat(id:"coral",tint:lin(0xc8402a),albedo:lin(0xc8402a),rough:0.5,wet:0.3))
        _=D(Mat(id:"teal",tint:lin(0x1f6f70),albedo:lin(0x1f6f70),rough:0.5,wet:0.3))
        _=D(Mat(id:"copper",tex:"rusty_painted_metal",tint:lin(0x5fa08c)*2.4,albedo:lin(0x5fa08c),rough:0.8,scale:0.4))
        _=D(Mat(id:"brass",tint:lin(0xb98a3a),albedo:lin(0xb98a3a),rough:0.3,metal:1,wet:0))
        _=D(Mat(id:"flagstone",tex:"square_concrete_pavers",tint:V3(1.0,0.94,0.84),albedo:V3(0.27,0.24,0.2),bump:1.2,scale:0.4,wet:0.95))
        _=D(Mat(id:"clockglow",tint:.one,albedo:.one,wet:0,glow:g(0xffe2b0,1.0,2.6,2.8)))
        _=D(Mat(id:"beam",tint:.one,albedo:.one,wet:0,glow:g(0xfff0c8,5,22,30)))
        _=Plaza.sign("creamstripe",{art(1024,96){r in color(0x1c2c33).setFill();r.fill();color(0xf3ead8).setFill();for k in 0..<16{CGRect(x:Double(k)*64+12,y:0,width:36,height:96).fill()};Signs.grime(r,300,17,0.2)}},[0,0.01,0.015])
        _=D(Mat(id:"holeglow",tint:.one,albedo:.one,wet:0,glow:g(0x54ffd4,1.0,1.8,2.2)))
    }
}
let rad:Float = .pi/180
extension Mesh{
    /// Copies another mesh in, turned by yaw then moved.
    func add(_ s:Mesh,_ yaw:Float,_ x:Float,_ y:Float,_ z:Float){
        let r=cos(yaw),q=sin(yaw)
        for k in s.keys{
            let b=s.m[k]!;var g=m[k] ?? Buf();let o=UInt32(g.p.count)
            g.p += b.p.map{V3($0.x*r+$0.z*q+x,$0.y+y,-$0.x*q+$0.z*r+z)};g.n += b.n.map{V3($0.x*r+$0.z*q,$0.y,-$0.x*q+$0.z*r)};g.u += b.u;g.i += b.i.map{$0+o};m[k]=g
        }
        lamps += s.lamps.map{Lamp(p:V3($0.p.x*r+$0.p.z*q+x,$0.p.y+y,-$0.p.x*q+$0.p.z*r+z),c:$0.c,r:$0.r)}
    }
    /// Local frame at a bearing: +z looks at the centre, +x is to the right as the rider sees it, z = 0 is `r` metres out.
    func face(_ bearing:Float,_ r:Float,_ y:Float=0,_ make:(Mesh)->Void){
        let s=Mesh();make(s);let a=bearing*rad;add(s,-a,r*sin(a),y,-r*cos(a))
    }
    /// Local frame for the street kit: +x points away from the centre, facades sit at x = 0 and run along z.
    func front(_ bearing:Float,_ r:Float,_ y:Float=0,_ make:(Mesh)->Void){
        let s=Mesh();make(s);let a=bearing*rad;add(s,.pi/2-a,r*sin(a),y,-r*cos(a))
    }
    /// Pulls a profile of (radius, height) around the centre. List it from the inside out. Hard profiles keep flat faces.
    func ring(_ mat:String,_ pts:[V2],_ a0:Float,_ a1:Float,hard:Bool=true,step:Float=0.9,cell:Float=0.8){
        func strip(_ p:[V2],_ nrm:[V2]){
            let R=pts.map{$0.x}.max()!,n=max(2,Int(ceil((a1-a0)*rad*R/step)));var run=[Float](repeating:0,count:p.count)
            for i in 1..<p.count{run[i]=run[i-1]+length(p[i]-p[i-1])}
            var g=m[mat] ?? Buf();let o=UInt32(g.p.count),w=UInt32(p.count)
            for j in 0...n{let a=(a0+(a1-a0)*Float(j)/Float(n))*rad,s=sin(a),c = -cos(a)
                for i in p.indices{g.p.append(V3(p[i].x*s,p[i].y,p[i].x*c));g.n.append(V3(nrm[i].x*s,nrm[i].y,nrm[i].x*c));g.u.append(V2(a*R,p[0].x+run[i]))}}
            for j in 0..<UInt32(n){for i in 0..<w-1{
                let a=o+j*w+i,b=a+1,c=a+w+1,d=a+w,q=cross(g.p[Int(b)]-g.p[Int(a)],g.p[Int(c)]-g.p[Int(a)])
                if dot(q,g.n[Int(a)]+g.n[Int(b)])>0{g.i += [a,b,c,a,c,d]}else{g.i += [a,c,b,a,d,c]}}}
            m[mat]=g
        }
        func normal(_ a:V2,_ b:V2)->V2{let t=normalize(b-a);return V2(-t.y,t.x)}
        if hard{for i in 1..<pts.count{let a=pts[i-1],b=pts[i],k=max(1,Int(ceil(length(b-a)/cell))),n=normal(a,b);strip((0...k).map{a+(b-a)*Float($0)/Float(k)},[V2](repeating:n,count:k+1))}}
        else{strip(pts,pts.indices.map{normal(pts[max(0,$0-1)],pts[min(pts.count-1,$0+1)])})}
    }
    /// Closes the end of a ring where it stops.
    func ringCap(_ mat:String,_ pts:[V2],_ a:Float,_ start:Bool){
        let s=sin(a*rad),c = -cos(a*rad);func p(_ v:V2)->V3{V3(v.x*s,v.y,v.x*c)}
        for i in 1..<pts.count{let a=pts[i-1],b=pts[i];guard b.x-a.x>0.001 else{continue}
            let q=[p(V2(a.x,-0.02)),p(V2(b.x,-0.02)),p(V2(b.x,max(b.y,-0.015))),p(V2(a.x,max(a.y,-0.015)))]
            if start{quad(q[1],q[0],q[3],q[2],mat,0.8)}else{quad(q[0],q[1],q[2],q[3],mat,0.8)}}
    }
    func ringTube(_ mat:String,_ r:Float,_ y:Float,_ a0:Float,_ a1:Float,_ w:Float,seg:Int=7){
        let n=max(1,Int(ceil((a1-a0)*rad*r/2.2)));func p(_ k:Int)->V3{let a=(a0+(a1-a0)*Float(k)/Float(n))*rad;return V3(r*sin(a),y,-r*cos(a))}
        for k in 0..<n{tube(mat,p(k),p(k+1),w,seg:seg,cell:2)}
    }
    /// Repeats something around the ring, evenly spaced and facing the centre.
    func around(_ r:Float,_ a0:Float,_ a1:Float,_ gap:Float,_ y:Float=0,_ make:(Mesh,Int)->Void){
        let n=max(1,Int(((a1-a0)*rad*r/gap).rounded()));for k in 0...n{face(a0+(a1-a0)*Float(k)/Float(n),r,y){make($0,k)}}
    }
    /// Splits by direction from the centre so whatever is off screen is skipped.
    func sectors(_ n:Int)->[Mesh]{
        let out=(0...n).map{_ in Mesh()}
        for k in keys{
            let g=m[k]!;var bins=[Buf](repeating:Buf(),count:n+1),remap=[[UInt32:UInt32]](repeating:[:],count:n+1)
            for t in stride(from:0,to:g.i.count,by:3){
                let c=(g.p[Int(g.i[t])]+g.p[Int(g.i[t+1])]+g.p[Int(g.i[t+2])])/3
                let s=hypot(c.x,c.z)<22 ? n:min(n-1,Int((atan2(c.x,-c.z)/(2 * .pi)+0.5)*Float(n)))
                for j in 0..<3{let v=g.i[t+j]
                    if let q=remap[s][v]{bins[s].i.append(q)}else{let q=UInt32(bins[s].p.count);remap[s][v]=q;bins[s].p.append(g.p[Int(v)]);bins[s].n.append(g.n[Int(v)]);bins[s].u.append(g.u[Int(v)]);bins[s].i.append(q)}}
            }
            for s in 0...n where !bins[s].i.isEmpty{out[s].m[k]=bins[s]}
        }
        return out
    }
}
/// Artwork laid into the ground. Drawn like a map in simulation metres: x east, y north.
enum Floor{
    static let size=2560
    private static func canvas(_ n:Int,_ f:()->Void)->NSImage{art(n,n){r in
        NSColor(white:0,alpha:0).setFill();r.fill(using:.copy)
        let t=NSAffineTransform();t.scale(by:Double(n)/Double(Yard.span));t.translateX(by:Double(Yard.span)/2,yBy:Double(Yard.span)/2);t.concat();f()}}
    static func paint(_ a:Arena,_ own:(Arena)->Void)->NSImage{canvas(size){own(a);cues(a)}}
    /// Red: second material. Green: puddle bias around 0.5. Blue: damp bias. Alpha stays 1.
    static func zones(_ own:()->Void)->NSImage{art(512,512){r in
        NSColor(deviceRed:0,green:0.5,blue:0.5,alpha:1).setFill();r.fill()
        let t=NSAffineTransform();t.scale(by:512/Double(Yard.span));t.translateX(by:Double(Yard.span)/2,yBy:Double(Yard.span)/2);t.concat();own()}}
    static func zone(_ b:Double,_ puddle:Double=0.5,_ damp:Double=0.5){NSColor(deviceRed:b,green:puddle,blue:damp,alpha:1).set()}
    static func at(_ x:Double,_ z:Double,_ deg:Double,_ f:()->Void){
        NSGraphicsContext.saveGraphicsState();let t=NSAffineTransform();t.translateX(by:x,yBy:z);t.rotate(byDegrees:-deg);t.concat();f();NSGraphicsContext.restoreGraphicsState()}
    static func rect(_ c:Int,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ a:Double=1){color(c).withAlphaComponent(a).setFill();CGRect(x:x-w/2,y:y-h/2,width:w,height:h).fill()}
    static func text(_ t:String,_ s:Double,_ c:Int,_ x:Double=0,_ y:Double=0,_ font:String="DINCondensed-Bold",kern:Double=0.03,_ a:Double=1){
        // Type is set large and scaled down, because glyph spacing rounds at small sizes.
        NSGraphicsContext.saveGraphicsState();let q=NSAffineTransform();q.translateX(by:x,yBy:y);q.scale(by:s/100);q.concat();Signs.text(t,Signs.font(font,100),color(c).withAlphaComponent(a),0,-42,kern:100*kern);NSGraphicsContext.restoreGraphicsState()}
    static func arc(_ c:Int,_ r:Double,_ a0:Double,_ a1:Double,_ w:Double,_ a:Double=1,_ x:Double=0,_ y:Double=0){
        let p=NSBezierPath();p.appendArc(withCenter:.init(x:x,y:y),radius:r,startAngle:90-a0,endAngle:90-a1,clockwise:true);p.lineWidth=w;color(c).withAlphaComponent(a).setStroke();p.stroke()}
    static func disc(_ c:Int,_ x:Double,_ y:Double,_ r:Double,_ a:Double=1){color(c).withAlphaComponent(a).setFill();NSBezierPath(ovalIn:.init(x:x-r,y:y-r,width:r*2,height:r*2)).fill()}
    static func poly(_ c:Int,_ p:[(Double,Double)],_ a:Double=1){let b=NSBezierPath();b.move(to:.init(x:p[0].0,y:p[0].1));for q in p.dropFirst(){b.line(to:.init(x:q.0,y:q.1))};b.close();color(c).withAlphaComponent(a).setFill();b.fill()}
    static func chevron(_ c:Int,_ y:Double,_ w:Double,_ h:Double){poly(c,[(-w/2,y),(0,y+h*0.55),(w/2,y),(w/2,y+h*0.42),(0,y+h),(-w/2,y+h*0.42)])}
    /// The course language, readable from any direction. Orange is a take-off, mint is a grind, cream is something to clear or hop onto.
    static func cues(_ a:Arena){
        for f in a.features{at(f.x,f.z,f.angle * 180 / .pi){
            let L=f.length/2,W=f.width/2
            switch f.kind{
            case .ramp:
                for k in 0..<3{chevron(0xe85a1e,-L-1.35-Double(k)*0.95,1.5,0.72)}
                for s in [-1.0,1]{rect(0xe85a1e,s*(W-0.05),-L-1.6,0.10,2.9)}
                // Landing box, seen on the way down and warning riders who approach from behind.
                for s in [-1.0,1]{rect(0xf3ead8,s*(W-0.05),L+2.4,0.09,4.4,0.9);for k in 0..<4{rect(0xf3ead8,s*(W-0.28),L+0.7+Double(k)*1.2,0.36,0.09,0.9)}}
                for k in 0..<9{let x = -W+0.2+Double(k)*(2*W-0.4)/8;poly(0xe85a1e,[(x-0.13,L+0.12),(x+0.05,L+0.12),(x+0.17,L+0.42),(x-0.01,L+0.42)])}
            case .rail:
                for s in [-1.0,1]{rect(0x4fbfa4,s*0.44,0,0.07,2*L);for k in 0...Int(L){let y = -L+2*L*Double(k)/Double(Int(L));rect(0x4fbfa4,s*0.34,y,0.16,0.07)}}
                for e in [0.0,180]{at(0,0,e){for k in 0..<3{chevron(0x55cdb0,-L-1.2-Double(k)*0.8,0.72,0.5)}}}
            case .block:
                for e in [0.0,180]{at(0,0,e){rect(0xf3ead8,0,-L-1.15,2*W,0.08);for k in 0..<Int(2*W/0.5){rect(0xf3ead8,-W+0.25+Double(k)*0.5,-L-0.95,0.07,0.34)}}}
            case .deck:
                for e in [0.0,180]{at(0,0,e){rect(0xf3ead8,0,-L-0.55,2*W,0.10);for s in [-1.0,1]{rect(0xf3ead8,s*(W-0.05),-L-0.95,0.10,0.8)}}}
            }
        }}
    }
    /// Compass in the middle of each place: what stands in each direction.
    static func rose(_ r:Double,_ c:Int,_ ac:Int,_ names:[(Double,String)]){
        arc(c,r,0,360,0.10);arc(c,r*0.62,0,360,0.05)
        for k in 0..<16{let q=Double(k)*22.5;at(0,0,q){rect(c,0,r*0.93,k%4==0 ? 0.12:0.05,r*0.14)}}
        for k in 0..<4{at(0,0,Double(k)*90){poly(k==0 ? ac:c,[(0,r*0.60),(r*0.11,r*0.11),(0,0)]);poly(c,[(0,r*0.60),(-r*0.11,r*0.11),(0,0)],0.45)}}
        for (b,t) in names{at(0,0,b){let s=0.62;poly(ac,[(-0.22,r+0.25),(0.22,r+0.25),(0,r+0.62)]);text(t,s,c,0,r+1.05)}}
    }
}
extension Shaders{
    /// The free-roam floor: two scanned materials blended by a zone map, painted artwork, joints, cracks, puddles and baked light.
    /// pG span slabW slabH kind, pF second tint + scale, pB puddle damp bump
    static let yard=args.replacingOccurrences(of:"texture2d<float> tEnv;",with:"texture2d<float> tEnv;\ntexture2d<float> tL;\ntexture2d<float> tP;\ntexture2d<float> tK;\ntexture2d<float> tZ;\ntexture2d<float> tQ;\ntexture2d<float> tR;\ntexture2d<float> tO;\nfloat4 pF;\nfloat4 pG;")+"#pragma declaration\n"+common+"\n"+"""
    #pragma body
    constexpr sampler sm(filter::linear,mip_filter::linear,address::repeat,max_anisotropy(8));
    constexpr sampler sl(filter::linear,address::clamp_to_edge);
    constexpr sampler sk(filter::linear,mip_filter::linear,address::clamp_to_zero,max_anisotropy(8));
    float2 q=in.lpos.xz,L=q/pG.x+0.5;
    float3 cam=scn_frame.inverseViewTransform[3].xyz;float3 V=normalize(cam-in.wpos);
    float dist=length(cam-in.wpos);
    float4 lm=tL.sample(sl,L),zn=tZ.sample(sl,L),p=tP.sample(sm,q/16.0);
    float broad=tP.sample(sm,q.yx/61.0+0.31).r;
    float mixB=smoothstep(0.38,0.62,zn.r+(p.g-0.5)*0.16);
    float2 ua=q*pA.w,ub=q*pF.w,u2=float2(q.x*0.809-q.y*0.588,q.x*0.588+q.y*0.809)*pA.w*0.371+0.37;
    float3 a1=tD.sample(sm,ua).rgb,b1=tQ.sample(sm,ub).rgb,a2=tD.sample(sm,u2).rgb;
    float3 mean=tD.sample(sm,ua,level(8)).rgb;
    float3 alb=mix(a1*pA.rgb*clamp(0.55+0.45*dot(a2,float3(1))/max(dot(mean,float3(1)),0.05),0.6,1.5),b1*pF.rgb,mixB);
    float rough=clamp(mix(tM.sample(sm,ua).g,tO.sample(sm,ub).g,mixB)*1.05,0.3,1.0);
    float3 n1=mix(tN.sample(sm,ua).rgb,tR.sample(sm,ub).rgb,mixB)*2-1,n2=tN.sample(sm,q*1.25).rgb*2-1;
    float2 nn=(n1.xy*0.8+n2.xy*0.45*saturate(1.6-dist*0.16))*pB.z;
    alb*=(0.72+0.56*p.g)*(0.86+0.28*broad);
    // Joints: saw cuts in poured slabs, butt joints between sheets. Pavers carry their own.
    float2 sz=pG.yz,g=q/sz;if(pG.w>0.5&&pG.w<1.5) g.x+=0.5*fmod(abs(floor(g.y)),2.0);
    float2 gi=floor(g),gf=abs(fract(g)-0.5),aw=max(fwidth(q),1e-4);
    alb*=mix(1.0,0.86+0.28*h21(gi+3.7),1-0.7*mixB);
    float2 e2=(0.5-gf)*sz;
    float joint=max((1-smoothstep(0.007,0.013+aw.x,e2.x))*saturate(0.02/aw.x),(1-smoothstep(0.007,0.013+aw.y,e2.y))*saturate(0.02/aw.y));
    joint*=(1-mixB)*(pG.w>1.5?0.0:1.0);
    float ck=abs(p.a-0.5);float crack=(1-smoothstep(0.0,0.012+0.02*dist*0.05,ck))*smoothstep(0.52,0.7,p.g)*saturate(1.2-dist*0.06)*(pG.w<0.5?1.0:0.0);
    // Wheel scuffs in every direction.
    float rub=smoothstep(0.64,0.82,vn(float2(q.x*21+q.y*4,q.y*0.8)))*smoothstep(0.45,0.7,p.b)+smoothstep(0.66,0.84,vn(float2(q.y*23-q.x*5,q.x*0.7+9)))*smoothstep(0.5,0.75,broad);
    alb*=1-0.75*joint-0.5*crack-0.30*saturate(rub);
    float worn=smoothstep(0.14,0.46,p.g*0.55+a1.r*0.4+p.a*0.25);
    float4 k=tK.sample(sk,L);float ka=worn*0.94;
    alb=alb*(1-k.a*ka)+k.rgb*ka*(0.75+0.25*p.g);
    rough=mix(rough,0.55,k.a*ka*0.6);
    float dip=p.r+joint*0.05+(zn.g-0.5)*0.5;
    float pud=smoothstep(pB.x,pB.x+0.035,dip);
    float damp=saturate(smoothstep(pB.x-0.30,pB.x+0.02,dip)*0.85+pB.y+(zn.b-0.5)*0.8+0.10*(p.a-0.5));
    float wet=max(pud,damp*0.66);
    alb*=mix(1.0,0.42,saturate(damp*0.75+pud*0.4));
    nn*=mix(1.0,0.0,pud)*mix(1.0,0.55,damp);
    rough=mix(rough,0.34,damp);rough=mix(rough,0.05,pud);
    float3 N=normalize(float3(nn.x,1,-nn.y));
    float3 E=lm.rgb;
    float nv=saturate(dot(N,V))+1e-4;
    float3 F=float3(0.02+(max(1-rough,0.02)-0.02)*pow(1-nv,5.0));
    float occ=saturate(dot(E,float3(0.33))/max(pC.z,1e-4));
    float3 env=envAt(tEnv,reflect(-V,N),pC.w,1.0+rough*7.0);
    float3 em=alb*E+env*F*occ*0.5*(1-wet);
    _surface.diffuse=float4(alb,1);
    _surface.normal=normalize((scn_frame.viewTransform*float4(N,0)).xyz);
    _surface.specular=float4(float3(0.028),1);
    _surface.shininess=max(rough,0.12);
    _surface.emission=float4(em,1);
    _surface.ambient=float4(normalize((scn_frame.viewTransform*float4(pS.xyz,0)).xyz),1);
    _surface.ambient.a=lm.a;_surface.ambientOcclusion=saturate(wet);
    """
}
