import Cocoa
import SceneKit
import Metal
// shot <outdir> <w> <h> [mood] [names...]   Offscreen stills and GPU timing with the shipping World class.
let av=CommandLine.arguments,dir=av[1],W=Int(av[2])!,H=Int(av[3])!
let t0=CACurrentMediaTime();let w=World();w.adaptive=false;print(String(format:"load %.2fs quality %.2f %@",CACurrentMediaTime()-t0,w.quality,Assets.device.name))
let r=SCNRenderer(device:Assets.device,options:nil);r.scene=w.scene;r.pointOfView=w.cam
var clock=10.0
func pose(_ n:String)->Ride{
    var a=Ride();a.started=true;a.speed=6.8;a.school=true;a.z=20
    switch n{
    case "school":break
    case "zclose":a.z=52
    case "kclose":a.z=52;a.build(1,0);for _ in 0..<44{a.step(1/120.0)}
    case "ledge":a.school=false;a.z=11.4
    case "kick":a.school=false;a.z=11.2;a.build(1,0);for _ in 0..<30{a.step(1/120.0)}
    case "tre":a.school=false;a.z=31;a.x = -1;a.build(1,2);for _ in 0..<44{a.step(1/120.0)}
    case "gate":a.school=false;a.race=true;a.z=10
    case "rail":a.z=20;let n=SCNNode();for (y,h,d,c) in [(0.2225,0.075,10.0,NSColor.systemMint),(0.09,0.185,0.085,NSColor.darkGray)]{let g=SCNBox(width:0.12,height:h,length:d,chamferRadius:0.008);let m=SCNMaterial();m.diffuse.contents=c;g.materials=[m];let q=SCNNode(geometry:g);q.position=SCNVector3(0,y,-29);n.addChildNode(q)};w.scene.rootNode.addChildNode(n)
    case "carve":a.z=48;a.vx=3;a.x=1.6
    default:if let z=Double(n.dropFirst()){a.z=z}
    }
    return a
}
func shot(_ n:String){
    var a=pose(n);let end=a
    // Ride into the pose in real time so particles, water and camera motion match play.
    if end.air==0{a.z-=0.7*end.speed;a.x-=0.7*end.vx}
    for k in 0..<42{let t0=CACurrentMediaTime();if end.air==0{a.z+=end.speed/60;a.x+=end.vx/60}
        if end.air==0||k==0{w.render(a)};clock+=1/60.0;_=r.snapshot(atTime:clock,with:CGSize(width:330,height:204),antialiasingMode:.none);let e=CACurrentMediaTime()-t0;if e<1/60.0{usleep(UInt32((1/60.0-e)*1e6))}}
    a=end;w.render(a)
    if n.hasSuffix("close"){w.cam.camera!.fieldOfView=24;let e:CGFloat=n=="kclose" ? -0.12 : -0.43;w.cam.eulerAngles.x=e;let q=w.scene.rootNode.childNode(withName:"slipMirror",recursively:true)!;q.camera!.fieldOfView=24;q.eulerAngles.x = -e}
    for _ in 0..<1{clock+=0.016;_=r.snapshot(atTime:clock,with:CGSize(width:W,height:H),antialiasingMode:.none)}
    clock+=0.016;let i=r.snapshot(atTime:clock,with:CGSize(width:W,height:H),antialiasingMode:.none)
    try! NSBitmapImageRep(data:i.tiffRepresentation!)!.representation(using:.jpeg,properties:[.compressionFactor:0.88])!.write(to:URL(fileURLWithPath:"\(dir)/\(w.mood.name)-\(n).jpg"))
}
let moods=av.count>4 && av[4] != "all" ? [Mood(rawValue:Int(av[4])!)!]:Mood.allCases
let names=av.count>5 ? Array(av[5...]):["school","ledge","kick"]
for m in moods{let ms=CACurrentMediaTime();w.setMood(m);print(String(format:"%@ switch %.2fs",m.name,CACurrentMediaTime()-ms));for n in names{if n=="time"{timing()}else{shot(n)}}}
func timing(){
    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:W,height:H,mipmapped:false);d.usage=[.renderTarget,.shaderRead];d.storageMode = .private
    let t=Assets.device.makeTexture(descriptor:d)!;var g=[Double](),c=[Double]();var a=pose("ledge")
    for f in 0..<400{
        let s=CACurrentMediaTime();a.z+=6.8/60;w.render(a);clock+=1/60.0
        let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=t;p.colorAttachments[0].loadAction = .clear;p.colorAttachments[0].storeAction = .store
        let b=Assets.queue.makeCommandBuffer()!;r.render(atTime:clock,viewport:CGRect(x:0,y:0,width:W,height:H),commandBuffer:b,passDescriptor:p);b.commit();let e=CACurrentMediaTime();b.waitUntilCompleted()
        if f>60{g.append((b.gpuEndTime-b.gpuStartTime)*1000);c.append((e-s)*1000)}
    }
    g.sort();c.sort();print(String(format:"%@ %dx%d q%.2f GPU ms median %.2f p95 %.2f max %.2f | CPU ms median %.2f p95 %.2f",w.mood.name,W,H,w.quality,g[g.count/2],g[Int(Double(g.count)*0.95)],g.last!,c[c.count/2],c[Int(Double(c.count)*0.95)]))
}
