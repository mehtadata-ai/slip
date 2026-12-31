import Cocoa
import SceneKit
import Metal
// yardshot <outdir> <w> <h> <mood|all> <location> names...   x,z,bearing | map | eye:x,y,z,bearing,pitch,fov | f<index> approach obstacle | time | spin
let av=CommandLine.arguments,dir=av[1],W=Int(av[2])!,H=Int(av[3])!,id=Int(av[5])!
let w=World();w.adaptive=false
let r=SCNRenderer(device:Assets.device,options:nil);r.scene=w.scene;r.pointOfView=w.cam
w.freeRoam=true
var clock=10.0
func draw(_ a:Ride){w.render(a);w.chase(a)}
func pose(_ x:Double,_ z:Double,_ b:Double)->Ride{var a=Ride();a.explore(id);a.started=true;a.keyboard=true;a.speed=6.8;a.x=x;a.z=z;a.bearing=b * .pi/180;return a}
func save(_ n:String,_ aa:Bool=true){for _ in 0..<2{clock+=0.016;_=r.snapshot(atTime:clock,with:CGSize(width:W,height:H),antialiasingMode:.none)}
    let i=r.snapshot(atTime:clock+0.016,with:CGSize(width:W,height:H),antialiasingMode:.none)
    try! NSBitmapImageRep(data:i.tiffRepresentation!)!.representation(using:.jpeg,properties:[.compressionFactor:0.88])!.write(to:URL(fileURLWithPath:"\(dir)/\(Venue(rawValue:id)!.name)-\(w.mood.name)-\(n).jpg"))}
func settle(_ a:Ride){for _ in 0..<14{draw(a);clock+=1/60.0;_=r.snapshot(atTime:clock,with:CGSize(width:320,height:200),antialiasingMode:.none);usleep(12000)}}
func eye(_ p:V3,_ b:Float,_ pitch:Float,_ fov:CGFloat){w.cam.simdPosition=p;w.cam.simdOrientation=simd_quatf(angle:-b*rad,axis:V3(0,1,0))*simd_quatf(angle:pitch*rad,axis:V3(1,0,0));w.cam.camera!.fieldOfView=fov
    let m=w.scene.rootNode.childNode(withName:"slipMirror",recursively:true)!,q=w.cam.simdOrientation;m.simdPosition=V3(p.x,-p.y,p.z);m.simdOrientation=simd_quatf(ix:-q.imag.x,iy:q.imag.y,iz:-q.imag.z,r:q.real);m.camera!.fieldOfView=fov}
func timing(_ spin:Bool){
    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:W,height:H,mipmapped:false);d.usage=[.renderTarget,.shaderRead];d.storageMode = .private
    let t=Assets.device.makeTexture(descriptor:d)!;var g=[Double](),c=[Double](),worst=(0.0,0.0,0.0,0.0)
    for f in 0..<780{
        // One slow lap with a full turn of the view at every stop, so every direction is measured.
        let k=Double(f)/780,q=k*2 * .pi,rr=spin ? 0.0:20,b=(spin ? q:q*9)*180 / .pi,a=pose(rr*sin(q),rr*cos(q),b),s=CACurrentMediaTime();draw(a);clock+=1/60.0
        let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=t;p.colorAttachments[0].loadAction = .clear;p.colorAttachments[0].storeAction = .store
        let b2=Assets.queue.makeCommandBuffer()!;r.render(atTime:clock,viewport:CGRect(x:0,y:0,width:W,height:H),commandBuffer:b2,passDescriptor:p);b2.commit();let e=CACurrentMediaTime();b2.waitUntilCompleted()
        if f>60{let ms=(b2.gpuEndTime-b2.gpuStartTime)*1000;g.append(ms);c.append((e-s)*1000);if ms>worst.0{worst=(ms,a.x,a.z,b.truncatingRemainder(dividingBy:360))}}
    }
    g.sort();c.sort();print(String(format:"%@ %@ %dx%d q%.2f GPU ms p05 %.2f p25 %.2f p50 %.2f p95 %.2f p99 %.2f max %.2f | CPU ms p50 %.2f p95 %.2f | slowest at %.0f,%.0f facing %.0f",Venue(rawValue:id)!.name,w.mood.name,W,H,w.quality,g[g.count/20],g[g.count/4],g[g.count/2],g[g.count*95/100],g[g.count*99/100],g.last!,c[c.count/2],c[c.count*95/100],worst.1,worst.2,worst.3))
}
for m in av[4]=="all" ? Mood.allCases:[Mood(rawValue:Int(av[4])!)!]{
    let s=CACurrentMediaTime();w.setMood(m);draw(pose(0,-22,0));print(String(format:"%@ %@ ready %.2fs",Venue(rawValue:id)!.name,m.name,CACurrentMediaTime()-s))
    for n in av[6...]{
        if n=="time"{timing(false)}else if n=="spin"{timing(true)}
        else if n=="map"{settle(pose(0,-22,0));eye(V3(0,58,0.1),0,-89.9,62);save("map")}
        else if n.hasPrefix("eye:"){let v=n.dropFirst(4).split(separator:",").map{Float($0)!};settle(pose(0,-22,0));eye(V3(v[0],v[1],-v[2]),v[3],v[4],CGFloat(v[5]));save("eye\(Int(v[3]))_\(Int(v[0]))")}
        else if n.hasPrefix("f"){let f=Arena(id).features[Int(n.dropFirst())!],b=f.angle,d=f.length/2+2.2;settle(pose(f.x-d*sin(b),f.z-d*cos(b),b * 180 / .pi));save(n)}
        else{let v=n.split(separator:",").map{Double($0)!};settle(pose(v[0],v[1],v[2]));save("\(Int(v[0]))_\(Int(v[1]))_\(Int(v[2]))")}
    }
}
