import Cocoa
import SceneKit
import Metal
// envshot <outdir> <w> <h> <mood|all> <venue|base> names...   p<metres> park ride, s<metres> street ride, air<metres>, rail, time, high<metres>
let av=CommandLine.arguments,dir=av[1],W=Int(av[2])!,H=Int(av[3])!
let t0=CACurrentMediaTime(),w=World(),park=ParkScene();w.adaptive=false
print(String(format:"load %.2fs %@",CACurrentMediaTime()-t0,Assets.device.name))
let r=SCNRenderer(device:Assets.device,options:nil);r.scene=w.scene;r.pointOfView=w.cam
var rails=[SCNNode](),clock=10.0
/// Copy of the host's temporary rail boxes, so the swap in ParkScene is tested as it happens in the app.
func props(_ a:Ride){
    park.render(a,w.scene)
    if rails.isEmpty{
        func bar(_ p:SCNNode,_ c:NSColor,_ y:Double,_ z:Double,_ w:Double,_ h:Double,_ d:Double){
            let g=SCNBox(width:w,height:h,length:d,chamferRadius:0.006),m=SCNMaterial();m.diffuse.contents=c;g.materials=[m]
            let n=SCNNode(geometry:g);n.position=SCNVector3(0,y,z);n.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror;p.addChildNode(n)
        }
        for _ in 0..<3{let n=SCNNode();w.scene.rootNode.addChildNode(n);rails.append(n);bar(n,.systemOrange,Balance.top-0.03,-5,0.12,0.06,10);for i in 0...4{bar(n,.darkGray,0.1,-Double(i)*2.5,0.07,0.2,0.07)}}
    }
    for (i,n) in rails.enumerated(){n.isHidden = !a.park && (!a.school || a.railMode==nil);n.position.z=CGFloat(-(a.railStart+Double(i-1)*a.railSpacing))}
}
func pose(_ n:String)->Ride{
    var a=Ride();a.started=true;a.speed=6.8;a.keyboard=true;a.park = !n.hasPrefix("s")
    if n.hasPrefix("air"){a.z=Double(n.dropFirst(3))!;a.build(1,0);for _ in 0..<34{a.step(1/120.0)}}
    else if n=="rail"{a.z=40;a.balance=Balance(move:.grind,end:46)}
    else if n.hasPrefix("high"){a.z=Double(n.dropFirst(4))!}
    else{let v=n.dropFirst().split(separator:"x");a.z=Double(v[0])!;if v.count>1{a.x=Double(v[1])!}}
    return a
}
func frame(_ a:Ride){w.render(a);props(a)}
func shot(_ n:String){
    var a=pose(n);let end=a
    if end.air==0{a.z-=0.5*end.speed}
    for k in 0..<30{let s=CACurrentMediaTime();if end.air==0{a.z+=end.speed/60};if end.air==0||k==0{frame(a)};clock+=1/60.0;_=r.snapshot(atTime:clock,with:CGSize(width:330,height:204),antialiasingMode:.none);let e=CACurrentMediaTime()-s;if e<1/60.0{usleep(UInt32((1/60.0-e)*1e6))}}
    frame(end)
    if n.hasPrefix("high"){ // concept overview camera
        for q in [w.cam,w.scene.rootNode.childNode(withName:"slipMirror",recursively:true)!]{let s:CGFloat=q===w.cam ? 1:-1;q.position=SCNVector3(-3.4,s*5.0,-end.z+6);q.eulerAngles=SCNVector3(s * -0.36,-0.20,0);q.camera!.fieldOfView=62}
    }
    for _ in 0..<2{clock+=0.016;_=r.snapshot(atTime:clock,with:CGSize(width:W,height:H),antialiasingMode:.none)}
    let i=r.snapshot(atTime:clock+0.016,with:CGSize(width:W,height:H),antialiasingMode:.none)
    try! NSBitmapImageRep(data:i.tiffRepresentation!)!.representation(using:.jpeg,properties:[.compressionFactor:0.88])!.write(to:URL(fileURLWithPath:"\(dir)/\(tag)-\(w.mood.name)-\(n).jpg"))
}
func timing(){
    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm_srgb,width:W,height:H,mipmapped:false);d.usage=[.renderTarget,.shaderRead];d.storageMode = .private
    let t=Assets.device.makeTexture(descriptor:d)!;var g=[Double](),c=[Double](),a=pose("p2")
    for f in 0..<700{
        let s=CACurrentMediaTime();a.z+=6.8/60;frame(a);clock+=1/60.0
        let p=MTLRenderPassDescriptor();p.colorAttachments[0].texture=t;p.colorAttachments[0].loadAction = .clear;p.colorAttachments[0].storeAction = .store
        let b=Assets.queue.makeCommandBuffer()!;r.render(atTime:clock,viewport:CGRect(x:0,y:0,width:W,height:H),commandBuffer:b,passDescriptor:p);b.commit();let e=CACurrentMediaTime();b.waitUntilCompleted()
        if f>60{g.append((b.gpuEndTime-b.gpuStartTime)*1000);c.append((e-s)*1000)}
    }
    g.sort();c.sort();print(String(format:"%@ %@ %dx%d q%.2f GPU ms p50 %.2f p95 %.2f max %.2f | CPU ms p50 %.2f p95 %.2f",tag,w.mood.name,W,H,w.quality,g[g.count/2],g[g.count*95/100],g.last!,c[c.count/2],c[c.count*95/100]))
}
let moods=av[4]=="all" ? Mood.allCases:[Mood(rawValue:Int(av[4])!)!]
var tag="base"
#if !BASE
if let v=Venue(rawValue:Int(av[5]) ?? -1){tag=v.name;w.parkVenue=v;w.streetVenue=v}
#endif
for m in moods{
    let s=CACurrentMediaTime();w.setMood(m);frame(pose("p2"));print(String(format:"%@ %@ ready in %.2fs",tag,m.name,CACurrentMediaTime()-s))
    for n in av[6...]{if n=="time"{timing()}else{shot(n)}}
}
