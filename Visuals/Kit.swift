import Cocoa
import SceneKit
import Metal
import MetalKit
typealias Node=SCNNode
typealias V3=SIMD3<Float>
typealias V2=SIMD2<Float>
func color(_ hex:Int)->NSColor {NSColor(srgbRed:Double(hex>>16)/255,green:Double(hex>>8&255)/255,blue:Double(hex&255)/255,alpha:1)}
/// Hex sRGB to linear RGB, for shaders and the light baker.
func lin(_ hex:Int)->V3{
    func f(_ v:Int)->Float{let c=Float(v&255)/255;return c<0.04045 ? c/12.92:pow((c+0.055)/1.055,2.4)}
    return V3(f(hex>>16),f(hex>>8),f(hex))
}
func art(_ w:Int,_ h:Int,_ paint:(CGRect)->Void)->NSImage{
    let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:w,pixelsHigh:h,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:rep)
    paint(CGRect(x:0,y:0,width:w,height:h))
    NSGraphicsContext.restoreGraphicsState()
    let im=NSImage(size:NSSize(width:w,height:h));im.addRepresentation(rep);return im
}
/// Deterministic random numbers. The baked lighting relies on geometry being identical every launch.
struct Dice{
    var s:UInt64
    init(_ seed:Int){s=UInt64(bitPattern:Int64(seed)) &* 0x9E3779B97F4A7C15 | 1}
    mutating func next()->Float{
        s ^= s<<13;s ^= s>>7;s ^= s<<17
        return Float(s>>40)/Float(1<<24)
    }
    mutating func range(_ a:Float,_ b:Float)->Float{a+(b-a)*next()}
    mutating func pick<T>(_ a:[T])->T{a[min(a.count-1,Int(next()*Float(a.count)))]}
}
enum Mood:Int,CaseIterable{
    case golden=0,dusk,night
    var name:String{["golden","dusk","night"][rawValue]}
    var title:String{["GOLDEN HOUR","LAST LIGHT","NIGHT"][rawValue]}
}
enum Assets{
    /// Bundle resources first, then the source folder beside the app so a plain build.sh run still finds the scans.
    static let root:URL={
        let fm=FileManager.default
        let exe=Bundle.main.bundleURL
        var c=[URL]()
        if let r=Bundle.main.resourceURL{c.append(r.appendingPathComponent("SlipVisuals"))}
        c.append(exe.deletingLastPathComponent().appendingPathComponent("Visuals/Assets"))
        c.append(exe.appendingPathComponent("Visuals/Assets"))
        c.append(URL(fileURLWithPath:fm.currentDirectoryPath).appendingPathComponent("Visuals/Assets"))
        return c.first{fm.fileExists(atPath:$0.appendingPathComponent("models.json").path)} ?? c[0]
    }()
    static var ready:Bool{FileManager.default.fileExists(atPath:root.appendingPathComponent("models.json").path)}
    static func url(_ p:String)->URL{root.appendingPathComponent(p)}
    static func data(_ p:String)->Data?{try? Data(contentsOf:url(p),options:.mappedIfSafe)}
    static let device=MTLCreateSystemDefaultDevice()!
    static let queue=device.makeCommandQueue()!
    private static var cache=[String:MTLTexture]()
    static func flat(_ r:UInt8,_ g:UInt8,_ b:UInt8,_ a:UInt8=255,_ srgb:Bool=false)->MTLTexture{
        let k="flat\(r),\(g),\(b),\(a),\(srgb)"
        if let t=cache[k]{return t}
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:srgb ? .rgba8Unorm_srgb:.rgba8Unorm,width:1,height:1,mipmapped:false)
        let t=device.makeTexture(descriptor:d)!;var px=[r,g,b,a]
        t.replace(region:MTLRegionMake2D(0,0,1,1),mipmapLevel:0,withBytes:&px,bytesPerRow:4);cache[k]=t;return t
    }
    static func texture(_ name:String,srgb:Bool)->MTLTexture?{
        if let t=cache[name]{return t}
        let t=try? MTKTextureLoader(device:device).newTexture(URL:url("tex/"+name),options:[
            .SRGB:NSNumber(value:srgb),.generateMipmaps:NSNumber(value:true),
            .textureStorageMode:NSNumber(value:MTLStorageMode.private.rawValue)])
        cache[name]=t;return t
    }
    static func texture(_ im:NSImage,srgb:Bool=true)->MTLTexture{
        let rep=im.representations.first as! NSBitmapImageRep
        let w=rep.pixelsWide,h=rep.pixelsHigh
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:srgb ? .rgba8Unorm_srgb:.rgba8Unorm,width:w,height:h,mipmapped:true)
        let t=device.makeTexture(descriptor:d)!
        t.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:rep.bitmapData!,bytesPerRow:rep.bytesPerRow)
        mips(t);return t
    }
    static func mips(_ t:MTLTexture){
        guard t.mipmapLevelCount>1 else{return}
        let b=queue.makeCommandBuffer()!,e=b.makeBlitCommandEncoder()!
        e.generateMipmaps(for:t);e.endEncoding();b.commit();b.waitUntilCompleted()
    }
    static func half(_ w:Int,_ h:Int,_ px:[Float16],mip:Bool)->MTLTexture{
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba16Float,width:w,height:h,mipmapped:mip)
        let t=device.makeTexture(descriptor:d)!
        px.withUnsafeBytes{t.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:0,withBytes:$0.baseAddress!,bytesPerRow:w*8)}
        mips(t);return t
    }
    /// Radiance .hdr reader for the run-length encoded files Poly Haven ships.
    static func hdr(_ path:URL)->(w:Int,h:Int,px:[Float16])?{
        guard let data=try? Data(contentsOf:path) else{return nil}
        return data.withUnsafeBytes{(raw:UnsafeRawBufferPointer)->(w:Int,h:Int,px:[Float16])? in
            let p=raw.bindMemory(to:UInt8.self);var i=0,line="",w=0,h=0
            while i<p.count{
                let c=p[i];i+=1
                if c != 10{line.append(Character(UnicodeScalar(c)));continue}
                if line.hasPrefix("-Y"){let s=line.split(separator:" ");h=Int(s[1])!;w=Int(s[3])!;break}
                line=""
            }
            guard w>0 else{return nil}
            var scale=[Float](repeating:0,count:256)
            for e in 1..<256{scale[e]=ldexp(1,e-136)}
            var out=[Float16](repeating:1,count:w*h*4),row=[UInt8](repeating:0,count:w*4)
            for y in 0..<h{
                guard i+4<=p.count else{return nil}
                i+=4
                for c in 0..<4{
                    var x=0
                    while x<w{
                        guard i+1<p.count else{return nil}
                        let n=Int(p[i]);i+=1
                        if n>128{let v=p[i];i+=1;for _ in 0..<(n-128){row[c*w+x]=v;x+=1}}
                        else{for _ in 0..<n{row[c*w+x]=p[i];i+=1;x+=1}}
                    }
                }
                for x in 0..<w{
                    let s=scale[Int(row[3*w+x])],o=(y*w+x)*4
                    out[o]=Float16(min(60000,Float(row[x])*s));out[o+1]=Float16(min(60000,Float(row[w+x])*s));out[o+2]=Float16(min(60000,Float(row[2*w+x])*s))
                }
            }
            return (w,h,out)
        }
    }
}
/// How a static surface looks. Lighting comes from the path-traced bake.
struct Mat{
    var id:String
    var tex:String?=nil            // scan base name, expects _d _n _m
    var files:(d:String?,n:String?,m:String?)?=nil
    var image:(()->NSImage)?=nil   // generated artwork
    var tint=V3(repeating:1)
    var albedo=V3(repeating:0.4)   // average reflectance used by bounce light
    var rough:Float=1,metal:Float=0,bump:Float=1,scale:Float=1
    var wet:Float=0.6              // rain response of upward faces
    var glow:[V3]=[.zero,.zero,.zero]
    var kind:Float=0               // 0 surface, 1 window, 2 foliage, 3 self-lit artwork
}
struct Buf{
    var p=[V3](),n=[V3](),u=[V2](),i=[UInt32]()
}
struct Lamp{var p:V3,c:[V3],r:Float}
/// Accumulates one 16 m stretch of street, split by material.
final class Mesh{
    var m=[String:Buf](),lamps=[Lamp]()
    static var mats=[String:Mat]()
    static func def(_ x:Mat)->String{mats[x.id]=x;return x.id}
    var keys:[String]{m.keys.sorted()}
    /// a b c d run counter-clockwise seen from the front. UVs are in metres.
    func quad(_ a:V3,_ b:V3,_ c:V3,_ d:V3,_ mat:String,_ cell:Float=0.8,uv:(V2,V2,V2,V2)?=nil){
        let e=b-a,f=d-a,lu=length(e),lv=length(f)
        guard lu>1e-4,lv>1e-4 else{return}
        let nu=max(1,min(64,Int(ceil(lu/cell)))),nv=max(1,min(64,Int(ceil(lv/cell))))
        let n=normalize(cross(e,f))
        // World aligned texture coordinates keep neighbouring boxes from sharing the same stains.
        let base:V2=abs(n.y)>0.7 ? V2(a.x,a.z):abs(n.x)>abs(n.z) ? V2(a.z,a.y):V2(a.x,a.y)
        var g=m[mat] ?? Buf();let o=UInt32(g.p.count)
        for j in 0...nv{for i in 0...nu{
            let s=Float(i)/Float(nu),t=Float(j)/Float(nv)
            let p=(a*(1-s)+b*s)*(1-t)+(d*(1-s)+c*s)*t
            g.p.append(p);g.n.append(n)
            if let q=uv{let lo=q.0*(1-s)+q.1*s,hi=q.3*(1-s)+q.2*s;g.u.append(lo*(1-t)+hi*t)}
            else{g.u.append(abs(base.x+base.y)>1e6 ? V2(s*lu,t*lv):V2(base.x+s*lu,-(base.y+t*lv)))}
        }}
        let w=UInt32(nu+1)
        for j in 0..<UInt32(nv){for i in 0..<UInt32(nu){
            let k=o+j*w+i;g.i += [k,k+1,k+w+1,k,k+w+1,k+w]
        }}
        m[mat]=g
    }
    func box(_ mat:String,_ x:Float,_ y:Float,_ z:Float,_ w:Float,_ h:Float,_ d:Float,_ bevel:Float=0,_ cell:Float=0.8,yaw:Float=0,skipBottom:Bool=true,top:String?=nil){
        let c=V3(x,y,z),r=cos(yaw),q=sin(yaw)
        func at(_ a:Float,_ b:Float,_ e:Float)->V3{c+V3(a*r+e*q,b,-a*q+e*r)}
        let X=w/2,Y=h/2,Z=d/2,b=min(bevel,min(X,min(Y,Z))*0.9)
        let t=top ?? mat
        quad(at(-X+b,-Y,Z),at(X-b,-Y,Z),at(X-b,Y-b,Z),at(-X+b,Y-b,Z),mat,cell)
        quad(at(X-b,-Y,-Z),at(-X+b,-Y,-Z),at(-X+b,Y-b,-Z),at(X-b,Y-b,-Z),mat,cell)
        quad(at(X,-Y,Z-b),at(X,-Y,-Z+b),at(X,Y-b,-Z+b),at(X,Y-b,Z-b),mat,cell)
        quad(at(-X,-Y,-Z+b),at(-X,-Y,Z-b),at(-X,Y-b,Z-b),at(-X,Y-b,-Z+b),mat,cell)
        quad(at(-X+b,Y,Z-b),at(X-b,Y,Z-b),at(X-b,Y,-Z+b),at(-X+b,Y,-Z+b),t,cell)
        if !skipBottom{quad(at(-X,-Y,-Z),at(X,-Y,-Z),at(X,-Y,Z),at(-X,-Y,Z),mat,cell)}
        guard b>0 else{return}
        quad(at(-X+b,Y-b,Z),at(X-b,Y-b,Z),at(X-b,Y,Z-b),at(-X+b,Y,Z-b),t,cell)
        quad(at(X-b,Y-b,-Z),at(-X+b,Y-b,-Z),at(-X+b,Y,-Z+b),at(X-b,Y,-Z+b),t,cell)
        quad(at(X,Y-b,Z-b),at(X,Y-b,-Z+b),at(X-b,Y,-Z+b),at(X-b,Y,Z-b),t,cell)
        quad(at(-X,Y-b,-Z+b),at(-X,Y-b,Z-b),at(-X+b,Y,Z-b),at(-X+b,Y,-Z+b),t,cell)
        for (s,u) in [(Float(1),Float(1)),(1,-1),(-1,-1),(-1,1)]{
            let p=at(s*(X-b),-Y,u*Z),q2=at(s*X,-Y,u*(Z-b)),p2=at(s*(X-b),Y-b,u*Z),q3=at(s*X,Y-b,u*(Z-b))
            if s*u>0{quad(p,q2,q3,p2,mat,cell)}else{quad(q2,p,p2,q3,mat,cell)}
        }
    }
    func tube(_ mat:String,_ a:V3,_ b:V3,_ r0:Float,_ r1:Float?=nil,seg:Int=8,cell:Float=1.2,cap:Bool=false){
        let d=normalize(b-a),h=abs(d.y)>0.9 ? V3(1,0,0):V3(0,1,0)
        let s=normalize(cross(d,h)),t=cross(s,d),L=length(b-a),R=r1 ?? r0
        let nv=max(1,Int(ceil(L/cell)))
        var g=m[mat] ?? Buf();let o=UInt32(g.p.count)
        for j in 0...nv{for i in 0...seg{
            let k=Float(j)/Float(nv),w=Float(i)/Float(seg)*2 * .pi
            let n=s*cos(w)+t*sin(w)
            g.p.append(a+d*(L*k)+n*(r0+(R-r0)*k));g.n.append(n);g.u.append(V2(Float(i)/Float(seg)*r0*6.28,L*k))
        }}
        let W=UInt32(seg+1)
        for j in 0..<UInt32(nv){for i in 0..<UInt32(seg){
            let k=o+j*W+i;g.i += [k,k+W+1,k+1,k,k+W,k+W+1]
        }}
        if cap{
            let c=UInt32(g.p.count);g.p.append(b);g.n.append(d);g.u.append(.zero)
            for i in 0...seg{let w=Float(i)/Float(seg)*2 * .pi;g.p.append(b+(s*cos(w)+t*sin(w))*R);g.n.append(d);g.u.append(V2(cos(w),sin(w))*R)}
            for i in 0..<UInt32(seg){g.i += [c,c+2+i,c+1+i]}
        }
        m[mat]=g
    }
    func rope(_ mat:String,_ a:V3,_ b:V3,_ sag:Float,_ r:Float,_ n:Int=10,each:((V3)->Void)?=nil){
        var last=a
        for i in 1...n{
            let t=Float(i)/Float(n);var p=a+(b-a)*t;p.y -= sag*4*t*(1-t)
            tube(mat,last,p,r,seg:4,cell:5);last=p
            if i<n{each?(p)}
        }
    }
    func place(_ name:String,_ x:Float,_ y:Float,_ z:Float,yaw:Float=0,scale:Float=1,tint:V3=V3(repeating:1),key:String=""){
        guard let model=Models.all[name] else{return}
        let r=cos(yaw),q=sin(yaw)
        for part in model{
            let id="scan:"+part.mat+key
            if Mesh.mats[id]==nil{
                let leaf=part.mat.contains("leaves") || part.mat.contains("shrub")
                Mesh.mats[id]=Mat(id:id,files:part.files,tint:tint,albedo:leaf ? V3(0.12,0.16,0.05)*tint:V3(0.3,0.28,0.25)*tint,wet:0.5,kind:leaf ? 2:0)
            }
            var g=m[id] ?? Buf();let o=UInt32(g.p.count)
            for k in 0..<part.buf.p.count{
                let p=part.buf.p[k]*scale,n=part.buf.n[k]
                g.p.append(V3(p.x*r+p.z*q+x,p.y+y,-p.x*q+p.z*r+z));g.n.append(V3(n.x*r+n.z*q,n.y,-n.x*q+n.z*r))
            }
            g.u += part.buf.u;g.i += part.buf.i.map{$0+o};m[id]=g
        }
    }
    func lamp(_ x:Float,_ y:Float,_ z:Float,_ c:[V3],_ r:Float=0.15){lamps.append(Lamp(p:V3(x,y,z),c:c,r:r))}
}
enum Models{
    struct Part{var mat:String,files:(d:String?,n:String?,m:String?),buf:Buf}
    static let all:[String:[Part]]={
        guard let j=Assets.data("models.json"),let b=Assets.data("models.bin"),
              let list=try? JSONSerialization.jsonObject(with:j) as? [[String:Any]] else{return [:]}
        var out=[String:[Part]]()
        b.withUnsafeBytes{raw in
            for e in list{
                var parts=[Part]()
                for p in e["parts"] as! [[String:Any]]{
                    let t=p["tex"] as! [String:String];var g=Buf()
                    let vo=p["vo"] as! Int,vc=p["vc"] as! Int,io=p["io"] as! Int,ic=p["ic"] as! Int
                    for k in 0..<vc{
                        func f(_ i:Int)->Float{raw.loadUnaligned(fromByteOffset:vo+k*32+i*4,as:Float.self)}
                        g.p.append(V3(f(0),f(1),f(2)));g.n.append(V3(f(3),f(4),f(5)));g.u.append(V2(f(6),f(7)))
                    }
                    for k in 0..<ic{g.i.append(raw.loadUnaligned(fromByteOffset:io+k*4,as:UInt32.self))}
                    parts.append(Part(mat:p["mat"] as! String,files:(t["d"],t["n"],t["m"]),buf:g))
                }
                out[e["name"] as! String]=parts
            }
        }
        return out
    }()
}
/// Linear RGB to a display color.
func tint(_ c:V3,_ a:Double=1)->NSColor{
    func f(_ v:Float)->CGFloat{let x=max(0,min(1,v));return CGFloat(x<0.0031308 ? x*12.92:1.055*pow(x,1/2.4)-0.055)}
    return NSColor(srgbRed:f(c.x),green:f(c.y),blue:f(c.z),alpha:CGFloat(a))
}
