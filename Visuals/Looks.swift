import SceneKit
import Metal
/// Time-of-day settings shared by the renderer and the light baker.
struct Look{
    var hdr:String,sunU:Float?=nil
    var sun:V3               // direction toward the key light
    var key:V3               // its radiance
    var sky:Float            // average sky level after calibration
    var peak:Float=8
    var expo:Float,bloom:Float,lit:Float
    var fogA:V3,fogB:V3,fog:Float
    var sat:Float,contrast:Float,cool:V3,warm:V3
    var water:V3,puddle:Float,damp:Float=0.12,skyTint=V3(1,1,1)
    static func at(_ m:Mood)->Look{
        switch m{
        case .golden:return Look(hdr:"belfast_sunset_puresky",sun:normalize(V3(-0.40,0.215,-0.89)),key:V3(3.9,2.15,1.02),sky:0.38,
            expo:0.60,bloom:0.13,lit:0.30,fogA:V3(0.23,0.215,0.235),fogB:V3(0.95,0.56,0.31),fog:0.0038,
            sat:1.10,contrast:1.07,cool:V3(0.95,0.99,1.05),warm:V3(1.03,1.0,0.95),water:V3(0.020,0.032,0.040),puddle:0.54,damp:0.10,skyTint:V3(1.10,1.0,0.86))
        case .dusk:return Look(hdr:"the_sky_is_on_fire",sunU:0.40,sun:normalize(V3(-0.34,0.30,-0.89)),key:V3(0.30,0.15,0.14),sky:0.115,peak:16,
            expo:1.75,bloom:0.18,lit:0.52,fogA:V3(0.045,0.042,0.075),fogB:V3(0.13,0.062,0.055),fog:0.0042,
            sat:1.10,contrast:1.07,cool:V3(0.93,0.98,1.09),warm:V3(1.04,1.0,0.95),water:V3(0.004,0.008,0.014),puddle:0.505,damp:0.34)
        case .night:return Look(hdr:"belfast_sunset_puresky",sun:normalize(V3(0.45,0.70,-0.55)),key:V3(0.030,0.040,0.062),sky:0.050,peak:4,
            expo:2.15,bloom:0.20,lit:0.52,fogA:V3(0.007,0.010,0.019),fogB:V3(0.010,0.014,0.026),fog:0.0045,
            sat:1.08,contrast:1.08,cool:V3(0.92,0.98,1.10),warm:V3(1.04,1.0,0.95),water:V3(0.0015,0.003,0.005),puddle:0.495,damp:0.55,skyTint:V3(0.42,0.62,1.35))
        }
    }
}
struct Sky{var tex:MTLTexture,cube:MTLTexture,rot:Float,mean:V3}
extension Look{
    func load()->Sky{
        let raw=Assets.hdr(Assets.url("sky/\(hdr).hdr")) ?? fallback()
        var px=raw.px;let w=raw.w,h=raw.h
        var sum=V3.zero,area:Float=0,best:Float=0,bu=0
        let top=Int(Float(h)*0.4975)
        px.withUnsafeMutableBufferPointer{p in
            for y in stride(from:0,to:top,by:2){
                let th=(Float(y)+0.5)/Float(h) * .pi,sw=sin(th)*cos(th)
                for x in stride(from:0,to:w,by:2){
                    let o=(y*w+x)*4,c=V3(Float(p[o]),Float(p[o+1]),Float(p[o+2]))
                    let l=c.x+c.y+c.z;if l>best{best=l;bu=x}
                    sum += simd_min(c,V3(repeating:40))*sw;area+=sw
                }
            }
        }
        sum/=max(area,1e-6)
        let k=sky/max(1e-6,(sum.x+sum.y+sum.z)/3)
        let g=skyTint*k,cap=peak*sky
        px.withUnsafeMutableBufferPointer{p in
            DispatchQueue.concurrentPerform(iterations:h){y in
                for x in 0..<w{
                    let o=(y*w+x)*4;var c=V3(Float(p[o]),Float(p[o+1]),Float(p[o+2]))*g
                    let m=max(c.x,max(c.y,c.z));if m>cap{c*=cap/m}
                    p[o]=Float16(c.x);p[o+1]=Float16(c.y);p[o+2]=Float16(c.z)
                }
            }
        }
        let rot=(sunU ?? Float(bu)/Float(w))-(atan2(sun.x,-sun.z)/6.2831853+0.5)
        // Small cube for the skateboard and other fully dynamic objects.
        let N=128
        let d=MTLTextureDescriptor.textureCubeDescriptor(pixelFormat:.rgba16Float,size:N,mipmapped:true)
        let cube=Assets.device.makeTexture(descriptor:d)!
        for f in 0..<6{
            var face=[Float16](repeating:1,count:N*N*4)
            for y in 0..<N{for x in 0..<N{
                let a=(Float(x)+0.5)/Float(N)*2-1,b=1-(Float(y)+0.5)/Float(N)*2
                let r=normalize([V3(1,b,-a),V3(-1,b,a),V3(a,1,-b),V3(a,-1,b),V3(a,b,1),V3(-a,b,-1)][f])
                var u=atan2(r.x,-r.z)/6.2831853+0.5+rot;u-=floor(u)
                let v=min(0.4975,acos(max(0.004,min(1,abs(r.y))))/Float.pi)
                let cx=Int(u*Float(w))%w,cy=min(h-1,Int(v*Float(h)));var c=V3.zero
                for (i,j) in [(0,0),(6,0),(-6,0),(0,-6),(0,6)]{let o=(min(top,max(0,cy+j))*w+(cx+i+w)%w)*4;c+=V3(Float(px[o]),Float(px[o+1]),Float(px[o+2]))}
                c*=0.2*(r.y<0 ? 0.35:1);let o=(y*N+x)*4
                face[o]=Float16(c.x);face[o+1]=Float16(c.y);face[o+2]=Float16(c.z)
            }}
            cube.replace(region:MTLRegionMake2D(0,0,N,N),mipmapLevel:0,slice:f,withBytes:face,bytesPerRow:N*8,bytesPerImage:N*N*8)
        }
        Assets.mips(cube)
        return Sky(tex:Assets.half(w,h,px,mip:true),cube:cube,rot:rot,mean:sum*g)
    }
    /// Gradient used only when the scan folder is missing, so the game still runs.
    func fallback()->(w:Int,h:Int,px:[Float16]){
        let w=256,h=128;var p=[Float16](repeating:1,count:w*h*4)
        for y in 0..<h{for x in 0..<w{let t=max(0,1-abs(Float(y)-64)/64),s=exp(-pow((Float(x)-90)/20,2)-pow((Float(y)-60)/8,2))*20
            let c=V3(0.25,0.4,0.8)*(1-t)+V3(1.2,0.7,0.45)*t+V3(1,0.7,0.4)*s,o=(y*w+x)*4
            p[o]=Float16(c.x);p[o+1]=Float16(c.y);p[o+2]=Float16(c.z)}}
        return (w,h,p)
    }
}
/// Path-traced irradiance, stored per vertex for structures and as a texture for the ground.
struct Bake{
    static let gw=256
    static func rows(_ v:Venue)->Int{v == .quay ? 2560:1664}
    var verts:[[String:[SIMD4<Float>]]],ground:[[Float16]]
    /// Course venues store a stamp of the collision numbers. A mismatch falls back to flat light instead of wrong shadows.
    static func load(_ v:Venue,_ m:Mood,_ meshes:[Mesh])->Bake?{
        guard let d=Assets.data("bake/"+(v == .quay ? "":v.name+"-")+m.name+".bin") else{return nil}
        let total=meshes.reduce(0){$0+$1.m.values.reduce(0){$0+$1.p.count}},gh=rows(v),layer=gw*gh*8
        let rest=d.count-4-total*8,key=UInt32(total) &+ (v.course ? Layout.live.stamp:0)
        guard rest>0,rest%layer==0,!v.course || d.withUnsafeBytes({$0.loadUnaligned(as:UInt32.self)})==key else{NSLog("SLIP light bake for \(v.name) does not match Park.swift. Run Tools/bake.");return nil}
        return d.withUnsafeBytes{raw in
            var o=4,out=[[String:[SIMD4<Float>]]]()
            for mesh in meshes{
                var g=[String:[SIMD4<Float>]]()
                for k in mesh.keys{
                    let n=mesh.m[k]!.p.count;var a=[SIMD4<Float>]();a.reserveCapacity(n)
                    for _ in 0..<n{a.append(SIMD4<Float>(raw.loadUnaligned(fromByteOffset:o,as:SIMD4<Float16>.self)));o+=8}
                    g[k]=a
                }
                out.append(g)
            }
            let ground=(0..<rest/layer).map{Array(UnsafeRawBufferPointer(rebasing:raw[(o+$0*layer)..<(o+($0+1)*layer)]).bindMemory(to:Float16.self))}
            return Bake(verts:out,ground:ground)
        }
    }
}
