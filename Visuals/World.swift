import Cocoa
import SceneKit
import Metal
/// SLIP renderer. Slip.swift relies only on scene, cam and render(_:).
class World{
    let scene=SCNScene(),cam=Node()
    let rig=Node(),deck=Node(),street=Node(),shade=Node()
    private let mirror=Node(),far=Node(),sunNode=Node(),lampA=Node(),lampB=Node(),spray=Node()
    let board=Board()
    private var ledges=[Node](),gates=[Node]()
    /// The place that is loaded now. Others stay cached after their first visit.
    private final class Stage{
        let venue:Venue,root=Node(),meshes:[Mesh],course:Mesh,rail:Mesh
        var nodes=[Node](),courses=[Node](),ground=[SCNMaterial](),lit:Mood?
        var light=[MTLTexture](),railPark:SCNGeometry?,railPlain:SCNGeometry?,layer = -1
        init(_ v:Venue){venue=v;meshes=(0..<v.count).map(v.build);course=Course.build(v);rail=Course.rail(v)}
    }
    private var stages=[Venue:Stage](),stage:Stage!,sky:Sky!,skyMood:Mood?,horizon:Mesh
    private(set) static weak var live:World?
    /// Where Skatepark and Score Attack take place. Saved between launches.
    var parkVenue=Venue(rawValue:UserDefaults.standard.object(forKey:"slip.parkVenue") as? Int ?? 1) ?? .slipway{didSet{UserDefaults.standard.set(parkVenue.rawValue,forKey:"slip.parkVenue")}}
    /// Where Street, Time Trial and School take place.
    var streetVenue=Venue(rawValue:UserDefaults.standard.object(forKey:"slip.streetVenue") as? Int ?? 0) ?? .quay{didSet{UserDefaults.standard.set(streetVenue.rawValue,forKey:"slip.streetVenue")}}
    var venue:Venue{yard?.venue ?? stage.venue}
    /// Draw the full free-roam locations whenever a ride has an arena. Off by default, so a host with its own stand-in scene is unaffected.
    /// When on, the host must call `chase` after its own camera changes, and must not turn the board or camera itself.
    var freeRoam=false
    private var yards=[Venue:Yard](),yard:Yard?
    private let pivot=Node(),tilt=Node()
    private var view=0.0,lift=0.0,settled=false
    private var statics=[String:SCNMaterial](),skyMat=SCNMaterial(),waterMat=SCNMaterial()
    private var tech:SCNTechnique?,library:MTLLibrary?
    private var wheelSpray=SCNParticleSystem(),motes=SCNParticleSystem()
    private var look=Look.at(.golden)
    private(set) var mood=Mood.golden
    /// Internal resolution. Drops a step if the Mac cannot hold 60 fps.
    private(set) var quality:Double=0.8
    var adaptive=true
    static let bitScene=1,bitLit=2,bitMirror=4
    init(){
        horizon=Plaza.horizon()
        let root=scene.rootNode
        for n in [cam,mirror,rig,street,far]{root.addChildNode(n)}
        for n in [cam,mirror]{let c=SCNCamera();n.camera=c;c.zNear=0.05;c.zFar=1200;c.fieldOfView=54;c.wantsHDR=false}
        mirror.name="slipMirror"
        // Keeps water, puddle ripples and gulls alive while the game itself is idle.
        // It also keeps reflections locked to the camera when another module, such as a menu, moves it.
        far.runAction(.repeatForever(.customAction(duration:60){[weak self] _,_ in self?.follow()}))
        for p in [2,1]{ // 1 = Pro, Max and Ultra chips have the GPU headroom for a sharper image
            let n=Assets.device.name;if p==1 && (n.contains("Pro") || n.contains("Max") || n.contains("Ultra")){quality=1.0}
        }
        buildStatics();buildHazards();buildRig()
        do{library=try Assets.device.makeLibrary(source:Shaders.post,options:nil)}catch{NSLog("SLIP post shader: \(error)")}
        World.live=self;stage=Stage(.quay);assemble(stage)
        setMood(Mood(rawValue:UserDefaults.standard.integer(forKey:"slip.look")) ?? .golden)
        setQuality(quality)
    }
    // MARK: Moods
    func nextMood()->String{setMood(Mood(rawValue:(mood.rawValue+1)%3)!);return mood.title}
    func setMood(_ m:Mood){
        mood=m;UserDefaults.standard.set(m.rawValue,forKey:"slip.look")
        if skyMood != m{sky=Look.at(m).load();skyMood=m}
        relight()
    }
    // MARK: Venues
    /// Loads a place on first use. Call from a menu to avoid a pause when a run starts.
    func prepare(_ v:Venue){
        if stages[v]==nil{stages[v]=Stage(v);assemble(stages[v]!)}
    }
    private func activate(_ v:Venue){
        prepare(v);yard?.root.isHidden=true;yard=nil;stage.root.isHidden=true;stage=stages[v]!;stage.root.isHidden=false;relight()
    }
    /// Loads a free-roam location early, for example while its card is on screen. Optional.
    func prepareRoam(_ id:Int){
        let v=Venue(rawValue:id) ?? .quay
        if yards[v]==nil{let y=Yard(v);yards[v]=y;assemble(y)}
    }
    private func enter(_ id:Int){
        prepareRoam(id);yard?.root.isHidden=true;stage.root.isHidden=true;yard=yards[Venue(rawValue:id) ?? .quay]!;yard!.root.isHidden=false;settled=false;relight()
    }
    private func assemble(_ y:Yard){
        let v=y.venue,p=y.plan;street.addChildNode(y.root);y.root.isHidden=true
        for m in y.meshes{let q=Node();q.categoryBitMask=World.bitScene|World.bitMirror;q.castsShadow=m===y.obstacles;y.nodes.append(q);y.root.addChildNode(q)}
        let m=shader(Shaders.yard,Shaders.light("_surface.ambient.a"),"_output.color.a=1.0+_surface.ambientOcclusion;")
        for (keys,n) in [(["tD","tN","tM"],p.a.scan),(["tQ","tR","tO"],p.b.scan)]{
            if n.isEmpty{tex(m,keys[0],Assets.texture(Props.composite()));tex(m,keys[1],Assets.flat(128,128,255));tex(m,keys[2],Assets.flat(255,170,0))}
            else{for (k,q) in zip(keys,["_d","_n","_m"]){let t=Assets.texture(n+q+".jpg",srgb:q=="_d") ?? (q=="_n" ? Assets.flat(128,128,255):Assets.flat(150,150,0));tex(m,k,t)}}}
        m.setValue(puddle,forKey:"tP");tex(m,"tK",Assets.texture(y.paint));tex(m,"tZ",Assets.texture(y.zones,srgb:false))
        m.setValue(SCNVector4(Double(p.a.tint.x),Double(p.a.tint.y),Double(p.a.tint.z),Double(p.a.scale)),forKey:"pA");m.setValue(SCNVector4(Double(p.b.tint.x),Double(p.b.tint.y),Double(p.b.tint.z),Double(p.b.scale)),forKey:"pF")
        m.setValue(SCNVector4(Double(Yard.span),Double(p.slab.x),Double(p.slab.y),Double(p.kind)),forKey:"pG");y.ground=m
        let g=Mesh();for k in 0..<12{g.ring("ground",[V2(0.001,0),V2(11,0),V2(22,0),V2(33.2,0)],Float(k)*30,Float(k+1)*30,step:3,cell:12)};let b=g.m["ground"]!
        let gn=Node(geometry:World.pack(b.p,b.n,b.u,[SIMD4<Float>](repeating:SIMD4(1,1,1,1),count:b.p.count),[SCNGeometryElement(indices:b.i,primitiveType:.triangles)],[m]))
        gn.categoryBitMask=World.bitScene;gn.castsShadow=false;y.root.addChildNode(gn)
        if v.water{let w=Mesh(),a:(Float,Float)=v == .slipway ? (209,351):(187,379);w.ring("w",[V2(33.4,-1.5),V2(90,-1.5),V2(1300,-1.5)],a.0,a.1,step:60,cell:900);let b=w.m["w"]!
            let n=Node(geometry:World.pack(b.p,b.n,b.u,[SIMD4<Float>](repeating:SIMD4(1,1,1,1),count:b.p.count),[SCNGeometryElement(indices:b.i,primitiveType:.triangles)],[waterMat]));n.categoryBitMask=World.bitScene;n.castsShadow=false;y.root.addChildNode(n)}
        let sk=Node();sk.name="ring";sk.categoryBitMask=World.bitScene|World.bitMirror;sk.castsShadow=false;y.root.addChildNode(sk)
        // The three hidden wheels gameplay looks for.
        for q in y.map.secrets{
            let n=Node(),t=SCNTube(innerRadius:0.075,outerRadius:0.19,height:0.13);t.radialSegmentCount=28
            let u=Board.pbr(0x5fd8bb,0.35);u.emission.contents=color(0x54ffd4);u.emission.intensity=0.30;t.materials=[u];let c=Node(geometry:t);c.eulerAngles.z = .pi/2;c.position.y=0.23
            let hub=SCNCylinder(radius:0.075,height:0.10);hub.materials=[Board.pbr(0xb8bec4,0.24,1)];let h=Node(geometry:hub);c.addChildNode(h);n.addChildNode(c)
            n.position=SCNVector3(Double(q.x),0,-Double(q.y));n.enumerateHierarchy{k,_ in k.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror};n.runAction(.repeatForever(.rotateBy(x:0,y:2 * .pi,z:0,duration:5)));y.wheels.append(n);y.root.addChildNode(n)}
    }
    func railGeometry(_ park:Bool)->SCNGeometry?{park ? stage.railPark:stage.railPlain}
    private func assemble(_ s:Stage){
        stages[s.venue]=s;street.addChildNode(s.root)
        let v=s.venue,f=v.floor,n=v.count,H=v.chunk/2
        let marks=SCNMaterialProperty(contents:Assets.texture(v == .quay ? Signs.stencil():Venue.stencil(v)))
        for _ in 0..<n*v.rings{let q=Node();q.categoryBitMask=World.bitScene|World.bitMirror;q.castsShadow=false;s.nodes.append(q);s.root.addChildNode(q)}
        for _ in 0..<3{let q=Node();q.categoryBitMask=World.bitScene|World.bitMirror;q.castsShadow=true;s.courses.append(q);s.root.addChildNode(q)}
        for i in 0..<n{
            let m=shader(Shaders.ground,Shaders.light("_surface.ambient.a"),"_output.color.a=1.0+_surface.ambientOcclusion;")
            tex(m,"tD",Assets.texture(f.scan+"_d.jpg",srgb:true));tex(m,"tN",Assets.texture(f.scan+"_n.jpg",srgb:false));tex(m,"tM",Assets.texture(f.scan+"_m.jpg",srgb:false))
            m.setValue(puddle,forKey:"tP");m.setValue(marks,forKey:"tK")
            m.setValue(SCNVector4(Double(v.period),0,0,0),forKey:"pG")
            m.setValue(SCNVector4(Double(f.tint.x),Double(f.tint.y),Double(f.tint.z),1),forKey:"pA")
            let stencil=v == .quay ? (i==0 || i==4):i==f.mark
            m.setValue(SCNVector4(Double(v.period-v.chunk*Float(i)),stencil ? 1:0,v == .quay ? 0:Double(Venue.stencilOffset(v)),0),forKey:"pE")
            s.ground.append(m)
            let g=Mesh();g.quad(V3(-5,0,H),V3(5,0,H),V3(5,0,-H),V3(-5,0,-H),"ground",2);let b=g.m["ground"]!
            let geo=World.pack(b.p,b.n,b.u,[SIMD4<Float>](repeating:SIMD4(1,1,1,1),count:b.p.count),[SCNGeometryElement(indices:b.i,primitiveType:.triangles)],[m])
            for r in 0..<v.rings{let q=Node(geometry:geo);q.categoryBitMask=World.bitScene;q.castsShadow=false;s.nodes[i+r*n].addChildNode(q)}
        }
    }
    private lazy var puddle=SCNMaterialProperty(contents:World.puddles())
    /// Applies the current look to the active place. Outdoor looks are used exactly as before.
    private func relight(){
        let s=stage!,v=venue;look=v.look(mood);let local=v.probe(mood) ?? sky!
        scene.lightingEnvironment.contents=local.cube;scene.lightingEnvironment.intensity=1
        let l=sunNode.light!,k=max(look.key.x,max(look.key.y,look.key.z))
        l.color=tint(look.key/k);l.intensity=CGFloat(k*1000)
        sunNode.simdPosition=look.sun*24+V3(0,0,-3);sunNode.simdOrientation=simd_quatf(from:V3(0,0,-1),to:-look.sun)
        let flat=SIMD4<Float>(local.mean*0.8,1)
        if let y=yard{
            if y.lit != mood{
                let bake=y.load(mood)
                for (i,m) in y.meshes.enumerated(){y.nodes[i].geometry=m.m.isEmpty ? nil:geometry(m){k,c in bake?.verts[i][k] ?? [SIMD4<Float>](repeating:flat,count:c)}}
                y.light=bake.map{Assets.half(Yard.lightSize,Yard.lightSize,$0.ground,mip:false)} ?? Assets.half(1,1,[Float16(flat.x),Float16(flat.y),Float16(flat.z),1],mip:false)
                y.root.childNodes.first{$0.name=="ring"}!.geometry=v.indoor ? nil:geometry(Horizon.ring(v)){_,n in [SIMD4<Float>](repeating:SIMD4(self.sky.mean*0.6,1),count:n)}
                y.lit=mood
            }
            y.ground.setValue(SCNMaterialProperty(contents:y.light!),forKey:"tL")
        }else if s.lit != mood{
            let all=v.course ? s.meshes+[s.course,s.rail]:s.meshes,bake=Bake.load(v,mood,all),n=v.count
            func lit(_ m:Mesh,_ i:Int)->SCNGeometry{geometry(m){k,c in i>=0 ? (bake?.verts[i][k] ?? [SIMD4<Float>](repeating:flat,count:c)):[SIMD4<Float>](repeating:flat,count:c)}}
            for (i,m) in s.meshes.enumerated(){let g=lit(m,i);for r in 0..<v.rings{s.nodes[i+r*n].geometry=g}}
            let g=lit(s.course,v.course ? n:-1);for q in s.courses{q.geometry=g}
            s.railPark=lit(s.rail,v.course ? n+1:-1);s.railPlain=lit(s.rail,-1)
            s.light=bake?.ground.map{Assets.half(Bake.gw,Bake.rows(v),$0,mip:false)} ?? [Assets.half(1,1,[Float16(flat.x),Float16(flat.y),Float16(flat.z),1],mip:false)]
            s.lit=mood
        }
        s.layer = -1
        far.childNodes.first{$0.name=="skyline"}!.geometry=geometry(horizon){_,n in [SIMD4<Float>](repeating:SIMD4(self.sky.mean*0.6,1),count:n)}
        for n in far.childNodes where yard != nil && n.name != "dome"{n.isHidden=n.geometry != nil || !v.water}
        for n in far.childNodes where yard==nil{switch n.name{case "dome":break;case "skyline":n.isHidden = !v.skyline;case "bay":n.isHidden=v.indoor;default:n.isHidden = !v.water}}
        let sunV=SCNVector4(Double(look.sun.x),Double(look.sun.y),Double(look.sun.z),0),env=SCNMaterialProperty(contents:local.tex),lum=(local.mean.x+local.mean.y+local.mean.z)/3
        for (id,mat) in statics{
            let d=Mesh.mats[id]!,g=d.glow[mood.rawValue]
            mat.setValue(env,forKey:"tEnv");mat.setValue(sunV,forKey:"pS")
            mat.setValue(SCNVector4(Double(d.kind),Double(look.lit),Double(lum),Double(local.rot)),forKey:"pC")
            mat.setValue(SCNVector4(Double(d.rough),Double(d.metal),Double(d.bump),Double(d.wet*v.damp)),forKey:"pB")
            mat.setValue(SCNVector4(Double(g.x),Double(g.y),Double(g.z),0),forKey:"pD")
        }
        if let y=yard{let mat=y.ground!,p=y.plan
            mat.setValue(env,forKey:"tEnv");mat.setValue(sunV,forKey:"pS");mat.setValue(SCNVector4(0,0,Double(lum),Double(local.rot)),forKey:"pC")
            mat.setValue(SCNVector4(Double(look.puddle+p.puddle),Double(v.indoor ? 0.10:max(0.02,look.damp+p.damp)),Double(p.bump),0),forKey:"pB")}
        for mat in s.ground{
            mat.setValue(env,forKey:"tEnv");mat.setValue(sunV,forKey:"pS")
            mat.setValue(SCNVector4(0,0,Double(lum),Double(local.rot)),forKey:"pC");mat.setValue(SCNVector4(Double(look.puddle+v.floor.puddle),Double(v.indoor ? 0.16:max(0.02,look.damp+v.floor.damp)),1,0),forKey:"pB")
        }
        let open=SCNMaterialProperty(contents:sky.tex),ol=(sky.mean.x+sky.mean.y+sky.mean.z)/3
        for mat in [skyMat,waterMat]{mat.setValue(open,forKey:"tEnv");mat.setValue(SCNVector4(0,0,Double(ol),Double(sky.rot)),forKey:"pC")}
        skyMat.setValue(SCNVector4(1,1,1,1),forKey:"pA")
        waterMat.setValue(SCNVector4(Double(look.water.x),Double(look.water.y),Double(look.water.z),1),forKey:"pA");waterMat.setValue(SCNVector4(Double(ol),Double(ol),Double(ol),0),forKey:"pD")
        let p=look.fogB*0.8+local.mean*0.5,w=0.30/look.expo*(v.indoor ? 0.35:1)
        wheelSpray.particleColor=tint(V3(1,0.97,0.93)*w,0.8);motes.particleColor=tint(p*0.35/look.expo,mood == .golden ? 0.8:0.4)
        applyLook()
    }
    // MARK: Pipeline
    private static let floats=["tanH","fogD","time","expo","bloom","flash"],vecs=["cR","cU","cF","cP","fogA","fogB","sunD","sunC","vel","look","tintA","tintB"]
    func setQuality(_ q:Double){
        quality=q
        guard let library=library else{return}
        let names=["uni":"uniforms"]
        func quad(_ f:String,_ i:[String:String],_ o:String,_ u:Bool=true)->[String:Any]{
            ["draw":"DRAW_QUAD","metalVertexShader":"qv","metalFragmentShader":f,"inputs":u ? i.merging(names){a,_ in a}:i,"outputs":["color":o]]
        }
        func scene(_ c:String,_ d:String,_ mask:Int?,_ pov:String?)->[String:Any]{
            var p:[String:Any]=["draw":"DRAW_SCENE","inputs":[String:String](),"outputs":["color":c,"depth":d],"colorStates":["clear":true,"clearColor":"0 0 0 1"],"depthStates":["clear":true]]
            if let m=mask{p["includeCategoryMask"]=m}else{p["samples"]=4};if let v=pov{p["pointOfView"]=v};return p
        }
        func tgt(_ f:String,_ s:Double)->[String:Any]{["type":"color","format":f,"scaleFactor":s]}
        let dict:[String:Any]=[
            "passes":["refl":scene("tR","dR",World.bitMirror,"slipMirror"),"main":scene("tS","dS",nil,nil),
                "ao":quad("aoF",["dep":"dS"],"tA"),"rb":quad("rblur",["refl":"tR"],"tRB",false),
                "comp":quad("comp",["scene":"tS","refl":"tR","reflB":"tRB","aoT":"tA","dep":"dS"],"tC"),
                "br":quad("bright",["src":"tC"],"tB"),"bh":quad("blurH",["src":"tB"],"tB2",false),"bv":quad("blurV",["src":"tB2"],"tB3",false),
                "wd":quad("wideF",["src":"tB3"],"tW"),"gr":quad("grade",["src":"tC","blm":"tB3","wide":"tW"],"tG"),"fin":quad("finalF",["src":"tG"],"COLOR")],
            "sequence":["refl","main","ao","rb","comp","br","bh","bv","wd","gr","fin"],
            "targets":["tR":tgt("rgba16f",q*0.55),"dR":["type":"depth","scaleFactor":q*0.55],"tS":tgt("rgba16f",q),"dS":["type":"depth","scaleFactor":q],
                "tA":tgt("rgba16f",q*0.5),"tRB":tgt("rgba16f",q*0.25),"tC":tgt("rgba16f",q),"tB":tgt("rgba16f",q*0.25),"tB2":tgt("rgba16f",q*0.25),"tB3":tgt("rgba16f",q*0.25),"tW":tgt("rgba16f",q*0.125),"tG":tgt("rgba16f",q)],
            "symbols":["uniforms":["type":"sampler2D"]]]
        guard let t=SCNTechnique(dictionary:dict) else{NSLog("SLIP technique rejected");return}
        t.library=library;t.setObject(SCNMaterialProperty(contents:uniforms),forKeyedSubscript:"uniforms" as NSString);tech=t;applyLook();cam.camera!.technique=t
    }
    /// SceneKit reads technique symbols once, at attach time. A shared-memory texture carries the per-frame values instead.
    private let uniforms:MTLTexture={
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:32,height:1,mipmapped:false);d.storageMode = .shared;d.usage = .shaderRead
        return Assets.device.makeTexture(descriptor:d)!
    }()
    private var uni=[SIMD4<Float>](repeating:.zero,count:32)
    private func set(_ k:String,_ v:V3){uni[World.vecs.firstIndex(of:k)!]=SIMD4(v,1)}
    private func set(_ k:String,_ v:Double){uni[12+World.floats.firstIndex(of:k)!]=SIMD4(repeating:Float(v))}
    private func flush(){uni[18]=SIMD4(0.05,1200,0,0);uniforms.replace(region:MTLRegionMake2D(0,0,32,1),mipmapLevel:0,withBytes:uni,bytesPerRow:512)}
    private func applyLook(){
        gate.lock()
        set("fogA",look.fogA);set("fogB",look.fogB);set("sunD",look.sun);set("sunC",look.key);set("fogD",Double(look.fog))
        set("look",V3(look.sat,look.contrast,0));set("tintA",look.cool);set("tintB",look.warm);set("expo",Double(look.expo));set("bloom",Double(look.bloom));set("flash",0)
        gate.unlock()
        sync()
    }
    private let gate=NSLock()
    /// Mirrors the live camera through the ground plane and hands its frame to the post chain.
    private func follow(){
        let p=cam.simdPosition,q=cam.simdOrientation,f=cam.camera!.fieldOfView
        mirror.simdPosition=V3(p.x,-p.y,p.z)
        // Reflecting a rotation through y = 0 negates its x and z components.
        mirror.simdOrientation=simd_quatf(ix:-q.imag.x,iy:q.imag.y,iz:-q.imag.z,r:q.real)
        if mirror.camera!.fieldOfView != f{mirror.camera!.fieldOfView=f}
        sync()
    }
    private func sync(){
        gate.lock();defer{gate.unlock()}
        let q=cam.simdOrientation
        set("cR",q.act(V3(1,0,0)));set("cU",q.act(V3(0,1,0)));set("cF",q.act(V3(0,0,-1)));set("cP",cam.simdPosition)
        set("tanH",tan(Double(cam.camera!.fieldOfView)*Double.pi/360));set("time",CACurrentMediaTime().truncatingRemainder(dividingBy:600));set("vel",travel);flush()
    }
    // MARK: Scene assembly
    private func geometry(_ m:Mesh,_ light:(String,Int)->[SIMD4<Float>])->SCNGeometry{
        var p=[V3](),n=[V3](),u=[V2](),c=[SIMD4<Float>](),e=[SCNGeometryElement](),mats=[SCNMaterial]()
        for k in m.keys{
            let g=m.m[k]!,o=UInt32(p.count);p+=g.p;n+=g.n;u+=g.u;c+=light(k,g.p.count)
            e.append(SCNGeometryElement(indices:g.i.map{$0+o},primitiveType:.triangles));mats.append(material(k))
        }
        return World.pack(p,n,u,c,e,mats)
    }
    static func pack(_ p:[V3],_ n:[V3],_ u:[V2],_ c:[SIMD4<Float>],_ e:[SCNGeometryElement],_ mats:[SCNMaterial])->SCNGeometry{
        func src<T>(_ a:[T],_ s:SCNGeometrySource.Semantic,_ k:Int)->SCNGeometrySource{
            SCNGeometrySource(data:a.withUnsafeBytes{Data($0)},semantic:s,vectorCount:a.count,usesFloatComponents:true,componentsPerVector:k,bytesPerComponent:4,dataOffset:0,dataStride:MemoryLayout<T>.stride)
        }
        let g=SCNGeometry(sources:[src(p,.vertex,3),src(n,.normal,3),src(u,.texcoord,2),src(c,.color,4)],elements:e);g.materials=mats;return g
    }
    private func shader(_ surface:String,_ light:String?,_ frag:String?=nil)->SCNMaterial{
        let m=SCNMaterial();m.lightingModel=light==nil ? .constant:.blinn;m.blendMode = .replace
        m.diffuse.contents=Assets.flat(255,255,255)
        var s:[SCNShaderModifierEntryPoint:String]=[.geometry:Shaders.geometry,.surface:surface]
        if let l=light{s[.lightingModel]=l};if let f=frag{s[.fragment]=f}
        m.shaderModifiers=s
        let white=SCNMaterialProperty(contents:Assets.flat(255,255,255)),up=SCNMaterialProperty(contents:Assets.flat(128,128,255))
        m.setValue(white,forKey:"tD");m.setValue(up,forKey:"tN");m.setValue(SCNMaterialProperty(contents:Assets.flat(255,255,255)),forKey:"tM");m.setValue(white,forKey:"tEnv")
        for k in ["pA","pB","pC","pD","pE","pS"]{m.setValue(SCNVector4(1,1,1,1),forKey:k)}
        return m
    }
    private func tex(_ m:SCNMaterial,_ k:String,_ t:MTLTexture?){
        if let t=t{m.setValue(SCNMaterialProperty(contents:t),forKey:k)}
        else if k=="tD"{m.setValue(SCNMaterialProperty(contents:Assets.flat(104,103,102,255,true)),forKey:k)} // scan missing: plain grey
    }
    private func material(_ id:String)->SCNMaterial{
        if let m=statics[id]{return m}
        let d=Mesh.mats[id]!
        let m=shader(Shaders.surface,Shaders.light("in.bake.a",d.kind==2 ? "0.35":"0.0"))
        if let t=d.tex{tex(m,"tD",Assets.texture(t+"_d.jpg",srgb:true));tex(m,"tN",Assets.texture(t+"_n.jpg",srgb:false));tex(m,"tM",Assets.texture(t+"_m.jpg",srgb:false))}
        if let f=d.files{if let x=f.d{tex(m,"tD",Assets.texture(x,srgb:true))};if let x=f.n{tex(m,"tN",Assets.texture(x,srgb:false))};if let x=f.m{tex(m,"tM",Assets.texture(x,srgb:false))}}
        if let i=d.image{tex(m,"tD",Assets.texture(i()))}
        if d.kind==2{m.isDoubleSided=true}
        m.setValue(SCNVector4(Double(d.tint.x),Double(d.tint.y),Double(d.tint.z),Double(d.scale)),forKey:"pA")
        m.setValue(SCNVector4(Double(d.rough),Double(d.metal),Double(d.bump),Double(d.wet)),forKey:"pB")
        m.setValue(SCNVector4(Double(id.unicodeScalars.reduce(0){($0*31+Int($1.value))%997})*0.37,0,0,0),forKey:"pE")
        statics[id]=m;return m
    }
    private func buildStatics(){
        skyMat=shader(Shaders.sky,nil);skyMat.isDoubleSided=true;skyMat.writesToDepthBuffer=false;skyMat.readsFromDepthBuffer=false
        let dome=SCNSphere(radius:900);dome.segmentCount=48;dome.materials=[skyMat]
        let dn=Node(geometry:dome);dn.categoryBitMask=World.bitScene|World.bitMirror;dn.castsShadow=false;dn.renderingOrder = -100;dn.name="dome";far.addChildNode(dn)
        let sk=Node();sk.name="skyline";sk.categoryBitMask=World.bitScene|World.bitMirror;sk.castsShadow=false;far.addChildNode(sk)
        waterMat=shader(Shaders.water,nil,"_output.color.a=4.0;")
        let w=SCNPlane(width:1400,height:1500);w.materials=[waterMat]
        let wn=Node(geometry:w);wn.eulerAngles.x = -.pi/2;wn.position=SCNVector3(-708.3,-1.5,-300);wn.categoryBitMask=World.bitScene;wn.castsShadow=false;far.addChildNode(wn)
        let w2=SCNPlane(width:1400,height:900);w2.materials=[waterMat]
        let wm=Node(geometry:w2);wm.eulerAngles.x = -.pi/2;wm.position=SCNVector3(0,-1.6,-700);wm.categoryBitMask=World.bitScene;wm.castsShadow=false;wm.name="bay";far.addChildNode(wm)
        gulls()
    }
    private func gulls(){
        let m=Board.pbr(0xe8e4dc,0.8);m.isDoubleSided=true;var d=Dice(9)
        for k in 0..<7{
            let b=Node();b.position=SCNVector3(Double(d.range(-46,-14)),Double(d.range(8,19)),Double(d.range(-85,-35)));far.addChildNode(b)
            for s in [Float(-1),1]{
                let g=Board.geometry([V3(0,0,-0.12),V3(s*0.42,0.10,-0.16),V3(s*0.42,0.10,0.10),V3(0,0,0.14),V3(s*0.95,0.02,0.10)],[V2](repeating:.zero,count:5),[0,1,2,0,2,3,1,4,2]);g.materials=[m]
                let w=Node(geometry:g);w.categoryBitMask=World.bitScene|World.bitLit;w.castsShadow=false;b.addChildNode(w);w.eulerAngles.z=CGFloat(s)*0.25
                let t=Double(d.range(0.28,0.4));let u=SCNAction.rotateBy(x:0,y:0,z:CGFloat(-s)*0.7,duration:t);u.timingMode = .easeInEaseOut
                w.runAction(.repeatForever(.sequence([u,u.reversed(),u,u.reversed(),.wait(duration:Double(k)*0.3+0.6)])))
            }
            let r=Double(d.range(5,11)),t=Double(d.range(14,22)),o=b.position
            b.runAction(.repeatForever(.customAction(duration:t){n,e in let a=Double(e)/t*6.283;n.position=SCNVector3(o.x+CGFloat(cos(a)*r),o.y+CGFloat(sin(a*2)*0.7),o.z+CGFloat(sin(a)*r));n.eulerAngles.y=CGFloat(-a+Double.pi)}))
        }
    }
    /// Tileable height field: r = broad dips, g = grime, b = scuff areas, a = crack ridges.
    static func puddles()->MTLTexture{
        let n=1024;var px=[UInt8](repeating:0,count:n*n*4)
        func h(_ x:Int,_ y:Int,_ s:Int)->Float{var k=UInt32(truncatingIfNeeded:x &* 374761393 &+ y &* 668265263 &+ s &* 974711);k=(k^(k>>13)) &* 1274126177;return Float((k^(k>>16))&0xffff)/65535}
        func v(_ x:Float,_ y:Float,_ p:Int,_ s:Int)->Float{
            let i=Int(floor(x)),j=Int(floor(y));var f=x-floor(x),g=y-floor(y);f=f*f*(3-2*f);g=g*g*(3-2*g)
            func q(_ a:Int,_ b:Int)->Float{h((a%p+p)%p,(b%p+p)%p,s)}
            return (q(i,j)*(1-f)+q(i+1,j)*f)*(1-g)+(q(i,j+1)*(1-f)+q(i+1,j+1)*f)*g
        }
        func fbm(_ x:Float,_ y:Float,_ p:Int,_ o:Int,_ s:Int)->Float{var a:Float=0.5,r:Float=0,w:Float=0,q=p;for k in 0..<o{r+=a*v(x*Float(q),y*Float(q),q,s+k);w+=a;a*=0.5;q*=2};return r/w}
        px.withUnsafeMutableBufferPointer{b in let b=b
            DispatchQueue.concurrentPerform(iterations:n){y in for x in 0..<n{
                let u=Float(x)/Float(n),w=Float(y)/Float(n),o=(y*n+x)*4
                b[o]=UInt8(255*min(1,fbm(u,w,7,5,1)));b[o+1]=UInt8(255*fbm(u,w,11,6,20));b[o+2]=UInt8(255*fbm(u,w,5,4,40));b[o+3]=UInt8(255*fbm(u,w,6,5,60))
            }}
        }
        let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:n,height:n,mipmapped:true),t=Assets.device.makeTexture(descriptor:d)!
        t.replace(region:MTLRegionMake2D(0,0,n,n),mipmapLevel:0,withBytes:px,bytesPerRow:n*4);Assets.mips(t);return t
    }
    private func scan(_ t:String,_ tint:Int,_ s:Double)->SCNMaterial{
        let m=Board.pbr(0xffffff,0.8)
        for (p,k,g) in [(m.diffuse,"_d",true),(m.normal,"_n",false),(m.roughness,"_m",false)]{
            if let x=Assets.texture(t+k+".jpg",srgb:g){p.contents=x};p.wrapS = .repeat;p.wrapT = .repeat;p.contentsTransform=SCNMatrix4MakeScale(CGFloat(s),CGFloat(s),1);p.mipFilter = .linear;p.maxAnisotropy=8
        }
        m.roughness.textureComponents = .green;m.multiply.contents=color(tint);return m
    }
    private func buildHazards(){
        let cast=scan("concrete_wall_007",0xc9ccd0,1),paint=Board.pbr(0xf4501a,0.36),steel=Board.pbr(0xb8bec4,0.24,1),black=Board.pbr(0x14171b,0.45,0.3)
        paint.emission.contents=color(0xff4810);paint.emission.intensity=0.10
        let tag=Board.pbr(0xffffff,0.6);tag.diffuse.contents=art(1024,160){r in
            color(0x1b1f24).setFill();r.fill();color(0xf3e6cf).setFill()
            for k in 0..<17{let x=Double(k)*62-10;let p=NSBezierPath();p.move(to:.init(x:x,y:20));p.line(to:.init(x:x+26,y:20));p.line(to:.init(x:x+52,y:140));p.line(to:.init(x:x+26,y:140));p.close();p.fill()}
            Signs.grime(r,900,3,0.4)}
        let glow=Board.pbr(0x0a2a24,0.5);glow.emission.contents=color(0x54ffd4);glow.emission.intensity=1.5;hazardGlow=[(paint,0.10),(glow,1.5)]
        func b(_ p:Node,_ m:SCNMaterial,_ x:Double,_ y:Double,_ z:Double,_ w:Double,_ h:Double,_ d:Double,_ r:Double=0){
            let g=SCNBox(width:w,height:h,length:d,chamferRadius:r);g.materials=[m];let n=Node(geometry:g);n.position=SCNVector3(x,y,z);p.addChildNode(n)
        }
        for x in Ride.lines{
            let a=Node(),g=Node()
            // Same 2.42 x 0.23 x 0.46 envelope the simulation uses.
            b(a,cast,0,0.106,0,2.42,0.212,0.46,0.006)
            b(a,paint,0,0.222,0.223,2.44,0.016,0.034,0.003);b(a,paint,0,0.207,0.2345,2.44,0.044,0.010,0.002)
            b(a,paint,0,0.222,-0.223,2.44,0.016,0.034,0.003);b(a,paint,0,0.207,-0.2345,2.44,0.044,0.010,0.002)
            for s in [-1.0,1.0]{b(a,paint,s*1.203,0.222,0,0.034,0.016,0.44,0.003)}
            b(a,steel,0,0.2305,0.224,1.5,0.001,0.018)   // waxed bare metal where boards grind
            b(a,tag,0,0.098,0.2315,2.3,0.12,0.003)
            for s in [-1.0,1.0]{
                b(g,black,s*1.55,1,0,0.10,2.04,0.10,0.012);b(g,glow,s*1.55,1,0.052,0.03,1.9,0.006);b(g,glow,s*1.497,1,0,0.006,1.9,0.03)
                b(g,steel,s*1.55,0.012,0,0.26,0.02,0.26,0.004)
            }
            b(g,black,0,2.05,0,3.24,0.10,0.10,0.012);b(g,glow,0,2.05,0.052,3.0,0.03,0.006);b(g,glow,0,1.997,0,3.0,0.006,0.03)
            b(g,glow,0,0.004,0,3.0,0.006,0.035)
            for n in [a,g]{let f=n.flattenedClone();f.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror;f.position.x=x;scene.rootNode.addChildNode(f);if n===a{ledges.append(f)}else{gates.append(f)}}
        }
    }
    private var hazardGlow=[(SCNMaterial,Double)]()
    private func buildRig(){
        rig.addChildNode(pivot);pivot.addChildNode(tilt);tilt.addChildNode(deck);deck.addChildNode(board.node)
        board.node.enumerateHierarchy{n,_ in n.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror}
        let l=SCNLight();sunNode.light=l;l.type = .directional;l.castsShadow=true;l.shadowMode = .forward
        l.shadowMapSize=CGSize(width:2048,height:2048);l.orthographicScale=8;l.zNear=1;l.zFar=60;l.shadowRadius=2.2;l.shadowSampleCount=8;l.shadowBias=0.8;l.shadowColor=NSColor.black
        rig.addChildNode(sunNode)
        for n in [lampA,lampB]{let o=SCNLight();n.light=o;o.type = .omni;o.categoryBitMask=World.bitLit;o.castsShadow=false;o.intensity=0;scene.rootNode.addChildNode(n)}
        let blob=SCNMaterial();blob.lightingModel = .constant;blob.writesToDepthBuffer=false;blob.colorBufferWriteMask=[.red,.green,.blue]
        blob.diffuse.contents=art(256,512){r in
            NSColor(white:0,alpha:0).setFill();r.fill()
            for k in 0..<40{let t=Double(k)/39;NSColor(white:0,alpha:0.05).setFill();NSBezierPath(roundedRect:r.insetBy(dx:4+t*92,dy:4+t*120),xRadius:120*(1-t)+30,yRadius:120*(1-t)+30).fill()}}
        let pl=SCNPlane(width:0.46,height:1.12);pl.materials=[blob];let sn=Node(geometry:pl);sn.eulerAngles.x = -.pi/2;sn.position.y=0.004;sn.categoryBitMask=World.bitScene;sn.castsShadow=false
        shade.addChildNode(sn);pivot.addChildNode(shade)
        let dot=art(32,32){r in NSColor.black.setFill();r.fill();NSGradient(starting:.white,ending:.black)!.draw(in:NSBezierPath(ovalIn:r.insetBy(dx:2,dy:2)),relativeCenterPosition:.zero)}
        func system()->SCNParticleSystem{let p=SCNParticleSystem();p.particleImage=dot;p.isLightingEnabled=false;p.blendMode = .additive;p.birthRate=0;p.isLocal=false;return p}
        wheelSpray=system();wheelSpray.particleLifeSpan=0.34;wheelSpray.particleLifeSpanVariation=0.14;wheelSpray.particleSize=0.0022;wheelSpray.particleSizeVariation=0.0016;wheelSpray.stretchFactor=0.03
        wheelSpray.emittingDirection=SCNVector3(0,0.55,0.8);wheelSpray.spreadingAngle=26;wheelSpray.particleVelocity=1.5;wheelSpray.particleVelocityVariation=0.9;wheelSpray.acceleration=SCNVector3(0,-6.5,0)
        wheelSpray.emitterShape=SCNBox(width:0.23,height:0.004,length:0.6,chamferRadius:0);spray.position.y=0.012;spray.addParticleSystem(wheelSpray);pivot.addChildNode(spray)
        motes=system();motes.blendMode = .additive;motes.birthRate=26;motes.particleLifeSpan=4;motes.particleSize=0.006;motes.particleSizeVariation=0.005;motes.particleVelocity=0.12;motes.spreadingAngle=180
        motes.emitterShape=SCNBox(width:9,height:2.6,length:12,chamferRadius:0);let mn=Node();mn.position=SCNVector3(0,1.4,-8);mn.addParticleSystem(motes);pivot.addChildNode(mn)
        for n in [spray,mn]{n.categoryBitMask=World.bitScene}
    }
    private func splash(_ power:Double){
        if let y=yard,y.venue.indoor{return}
        let p=wheelSpray.copy() as! SCNParticleSystem;p.birthRate=yard==nil ? 1400:380;p.emissionDuration=0.05;p.loops=false;p.spreadingAngle=70;p.particleVelocity=CGFloat(0.9+power);p.emittingDirection=SCNVector3(0,1,0)
        spray.addParticleSystem(p)
    }
    // MARK: Frame
    private var clock=CACurrentMediaTime(),was=0.0,dip=0.0,dipV=0.0,rush=0.0,travel=V3.zero,zoom=0.0,pace=[Double]()
    func render(_ a:Ride){
        let now=CACurrentMediaTime(),raw=now-clock,dt=max(0,min(0.05,raw));clock=now
        tune(raw,a)
        if freeRoam,let map=a.arena{if yard==nil || yard!.map.id != map.id{enter(map.id)}}
        else{let want=a.park ? parkVenue:streetVenue;if yard != nil || want != stage.venue{activate(want)}}
        let roam=yard,turn=roam==nil ? 0:a.bearing
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        rig.position=SCNVector3(a.x,0,-a.z);far.position=roam==nil ? SCNVector3(0,0,-a.z):SCNVector3(0,0,0)
        pivot.eulerAngles.y=CGFloat(-turn)
        // The contact shadow follows the ramp surface under the board.
        let surface=a.ground,slope=a.air>0 ? 0:atan(roam==nil ? (a.ramp?.slope ?? 0):a.incline)
        // Riding across a ramp leans the board to match it.
        var cross=0.0;if a.air==0,let f=roam==nil ? nil:a.support,f.kind == .ramp{cross=atan(f.height/f.length*sin(f.angle-a.bearing))}
        tilt.eulerAngles.z=0;shade.eulerAngles.z=CGFloat(cross)
        shade.position.y=CGFloat(surface);shade.eulerAngles.x=CGFloat(slope);shade.opacity=max(0,1-max(0,a.height-surface)*1.5);shade.eulerAngles.y=a.air>0 ? -a.vx*0.055:a.yaw-a.vx*0.055
        deck.position.y=0.094+a.height
        deck.eulerAngles=SCNVector3(a.pitch,a.yaw-a.vx*0.055,a.roll-a.vx*0.025+cross)
        for w in board.wheels{w.eulerAngles.x=CGFloat(-((roam==nil ? a.z:a.odometer)/0.0378).truncatingRemainder(dividingBy:2*Double.pi))*(w.parent!.eulerAngles.y==0 ? 1:-1)*(cos(a.heading)>=0 ? 1:-1)}
        // Landing compresses the camera and kicks up water. The simulation is untouched.
        if was>0 && a.air==0{dipV -= 0.55;if a.speed>1{splash(a.speed/7*(a.landing == .clean ? 1:0.7))}}
        was=a.air
        dipV+=(-dip*190-dipV*19)*dt;dip+=dipV*dt
        rush+=(min(1,a.speed/8.6)-rush)*(1-exp(-dt*3))
        // Focus tightens the lens, cools the grade and closes the frame around the board.
        zoom+=((a.arcade.focus ? 1:0)-zoom)*(1-exp(-dt*7))
        gate.lock();set("look",V3(look.sat*Float(1-0.30*zoom),look.contrast*Float(1+0.07*zoom),Float(zoom)));gate.unlock()
        wheelSpray.birthRate=a.air==0 && a.speed>1.5 && !(roam?.venue.indoor ?? false) ? CGFloat(a.speed*34):0
        let s=rush*0.0016,t=clock,sh=(sin(t*31)*0.6+sin(t*47.3)*0.4)*s,sv=(sin(t*37.7)*0.5+sin(t*59.1)*0.5)*s
        var p=V3(Float(a.x*0.94-a.vx*0.038+sh),Float(0.80+a.height*0.34+dip+sv),Float(1.66-a.z))
        let ex = -0.186-dip*0.25,ez = -a.vx*0.010
        if roam != nil{
            // The V10 chase framing, facing north. `chase` swings it round behind the board once menus and settings have had their say.
            p=V3(Float(a.x-a.vx*0.02+sh),Float(1.12+max(a.height*0.42,a.ground*0.85)+dip+sv),Float(2.15-a.z))
            cam.simdPosition=p;cam.eulerAngles=SCNVector3(-0.26-dip*0.25,0,ez)
        }else{cam.simdPosition=p;cam.eulerAngles=SCNVector3(ex,0,ez)}
        let fov=CGFloat(53+rush*5-zoom*7);cam.camera!.fieldOfView=fov
        if roam != nil,!venue.indoor{let away=0.5-0.5*Double(simd_dot(normalize(V3(Float(sin(view)),0,Float(-cos(view)))),normalize(V3(look.sun.x,0,look.sun.z))))
            gate.lock();set("expo",Double(look.expo)*(1+[0.62,0.24,0.06][mood.rawValue]*away*away*(3-2*away)));gate.unlock()}
        travel=(roam==nil ? V3(Float(a.vx),0,Float(-a.speed)):V3(Float(sin(turn)*a.speed),0,Float(-cos(turn)*a.speed)))*Float(0.0058*(0.35+0.65*a.rate))
        if let y=roam{
            for (i,n) in y.wheels.enumerated(){n.isHidden=a.found.contains(i)}
            for g in ledges+gates{g.isHidden=true}
            let near=y.keys.sorted{hypot($0.x-Float(a.x),$0.z+Float(a.z))<hypot($1.x-Float(a.x),$1.z+Float(a.z))}.prefix(2),gain=Double(y.venue.gain(mood)),tone=tint(y.venue.indoor ? lin(0xffdcae):lin(0xffc48a))
            for (n,k) in zip([lampA,lampB],near){
                let d=hypot(Double(k.x)-a.x,Double(k.z)+a.z),r2=max(29,d*d+Double(k.y*k.y))
                n.simdPosition=k;n.light!.intensity=CGFloat(gain/r2*(1-pow(min(1,d/16),4))*1000);n.light!.color=tone;n.light!.attenuationStartDistance=0;n.light!.attenuationEndDistance=0}
            adopt();SCNTransaction.commit();return
        }
        let v=stage.venue,span=Double(v.period),step=Double(v.chunk)
        for (i,n) in stage.nodes.enumerated(){
            let b=Double(i%v.count)*step,loop=ceil((a.z-step/2-6-b)/span)+Double(i/v.count)
            n.position.z = CGFloat(-b-span*loop)
        }
        for (i,n) in stage.courses.enumerated(){n.isHidden = !a.park;n.position.z=CGFloat(-(a.z-a.parkZ+Double(i-1)*Park.period))}
        let want2=a.park || stage.light.count<2 ? 0:1
        if stage.layer != want2{stage.layer=want2;let t=SCNMaterialProperty(contents:stage.light[want2]);for m in stage.ground{m.setValue(t,forKey:"tL")}}
        for i in 0..<10{
            let d=Double(i)*20+15,z = -d-200*floor((a.z+190-d)/200)
            ledges[i].position.z=CGFloat(z);gates[i].position.z=CGFloat(-d)
            ledges[i].isHidden=a.race || a.school || a.park;gates[i].isHidden = !a.race
        }
        // The two nearest lamps of this place light the board as it passes.
        let w=v.indoor ? lin(0xffdcae):lin(0xffc48a),gain=Double(v.gain(mood))
        let near:[(Double,Double,Double)]
        if v == .quay{near=[(-4.9,4.0),(4.9,-4.0)].map{x,o in(x,5.45,((a.z-o)/16).rounded()*16+o)}}
        else{near=Array(v.keys.map{k in(k.0,k.1,k.2+((a.z-k.2)/span).rounded()*span)}.sorted{hypot($0.0-a.x,$0.2-a.z)<hypot($1.0-a.x,$1.2-a.z)}.prefix(2))}
        for (n,k) in zip([lampA,lampB],near){
            let dx=k.0-a.x,dz=k.2-a.z,r2=max(29,dx*dx+dz*dz+k.1*k.1)
            n.position=SCNVector3(k.0,k.1,-k.2);n.light!.intensity=CGFloat(gain/r2*(1-pow(min(1,abs(dz)/(v == .quay ? 8:11)),6))*1000)
            n.light!.color=tint(w);n.light!.attenuationStartDistance=0;n.light!.attenuationEndDistance=0
        }
        adopt();follow()
        SCNTransaction.commit()
    }
    /// Free roam: turns the finished camera pose to follow the rider. Call last, inside the same transaction as render.
    func chase(_ a:Ride){
        guard let y=yard,a.arena != nil else{return}
        let now=CACurrentMediaTime(),dt=max(0,min(0.05,now-swung));swung=now
        // Trails a turn slightly. Snaps after a restart or a change of location.
        let gap=(a.bearing-view).remainder(dividingBy:2 * .pi)
        view=settled ? view+gap*(1-exp(-dt*(7+abs(gap)*3))):a.bearing
        let turn=simd_quatf(angle:Float(-view),axis:V3(0,1,0)),at=V3(Float(a.x),0,Float(-a.z));var p=at+turn.act(cam.simdPosition-at)
        let out=hypot(p.x,p.z),limit=Yard.clear-0.12;if out>limit{p.x*=limit/out;p.z*=limit/out}
        // Rise over a ramp or platform between the camera and the board.
        var need:Float=0;for f in y.map.features where f.kind == .ramp || f.kind == .deck{let g=f.local(Double(p.x),Double(-p.z));if abs(g.side)<f.width/2+0.25 && abs(g.along)<f.length/2+0.25{
            let d=max(-f.length/2,min(f.length/2,g.along)),top=f.kind == .ramp ? f.height*(0.5+d/f.length):f.height;need=max(need,Float(top)+0.38-p.y)}}
        lift=settled ? lift+(Double(need)-lift)*(1-exp(-dt*(Double(need)>lift ? 18:4))):Double(need);settled=true
        p.y+=Float(max(0,lift))
        cam.simdPosition=p;cam.simdOrientation=turn*cam.simdOrientation
        follow()
    }
    private var swung=CACurrentMediaTime()
    private var known=0
    /// Gameplay may add its own props, such as practice rails. Include them in reflections and lamp light.
    private func adopt(){
        let kids=scene.rootNode.childNodes;guard kids.count != known else{return};known=kids.count
        for n in kids where n.categoryBitMask==1 && ![cam,mirror,rig,street,far,lampA,lampB].contains(n){
            n.enumerateHierarchy{c,_ in c.categoryBitMask=World.bitScene|World.bitLit|World.bitMirror}
        }
    }
    /// Lowers internal resolution one step if frames keep arriving late.
    private func tune(_ dt:Double,_ a:Ride){
        guard adaptive,a.speed>1,dt>0.004,dt<0.1 else{pace=[];return}
        pace.append(dt);guard pace.count>=150 else{return}
        let s=pace.sorted(),slow=s[Int(Double(s.count)*0.75)];pace=[]
        if slow>0.0195 && quality>0.5{setQuality(max(0.5,quality-0.1))}
    }
}
