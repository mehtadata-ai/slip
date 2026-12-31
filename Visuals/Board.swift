import Cocoa
import SceneKit
/// The hero skateboard. Dimensions match the original 0.264 x 0.90 m deck and its wheel contact height.
final class Board{
    let node=Node();private(set) var wheels=[Node]()
    static func pbr(_ c:Int,_ rough:Double,_ metal:Double=0)->SCNMaterial{
        let m=SCNMaterial();m.lightingModel = .physicallyBased;m.diffuse.contents=color(c);m.roughness.contents=rough;m.metalness.contents=metal
        m.blendMode = .replace;return m
    }
    /// Marks pixels that travel with the camera so motion blur leaves them sharp.
    static func ride(_ m:SCNMaterial)->SCNMaterial{m.shaderModifiers=[.fragment:"_output.color.a=0.5;"];return m}
    static func noise(_ n:Int,_ seed:Int,_ f:(inout Dice,Int,Int)->(UInt8,UInt8,UInt8))->MTLTexture{
        var d=Dice(seed);var px=[UInt8](repeating:255,count:n*n*4)
        for y in 0..<n{for x in 0..<n{let c=f(&d,x,y),o=(y*n+x)*4;px[o]=c.0;px[o+1]=c.1;px[o+2]=c.2}}
        let t=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:n,height:n,mipmapped:true)
        let q=Assets.device.makeTexture(descriptor:t)!
        q.replace(region:MTLRegionMake2D(0,0,n,n),mipmapLevel:0,withBytes:px,bytesPerRow:n*4);Assets.mips(q);return q
    }
    private var gripMat=SCNMaterial(),printMat=SCNMaterial(),tyre=SCNMaterial(),metalMat=SCNMaterial()
    private var printIndex=0
    func customize(_ key:String,_ i:Int){
        switch key {
        case "deck" where i != printIndex:
            printIndex=i
            let accent=[0xff5a1c,0x32dfff,0xff58b5][i]
            gripMat.diffuse.contents=Board.grip(accent)
            printMat.diffuse.contents=Board.graphic(accent)
        case "wheels":tyre.diffuse.contents=color([0xf3e3c4,0xff5922,0x78daff,0x191b21][i])
        case "trucks":metalMat.diffuse.contents=color([0xc9ced4,0xe6ac42,0x424652][i])
        default:break
        }
    }
    static func grip(_ accent:Int=0xff5a1c)->NSImage {return art(1024,3490){r in
        color(0x101215).setFill();r.fill();var d=Dice(5)
        for _ in 0..<150000{let v=d.next();NSColor(white:Double(v<0.93 ? v*0.20:0.62),alpha:0.5).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*3490,width:Double(d.range(1.5,5)),height:Double(d.range(1.5,5))).fill()}
        // Shoe wear over the bolts and on the pop
        for (x,y,w,h) in [(512.0,2790.0,620.0,520.0),(480,760,680,600),(540,250,520,280),(420,1980,420,460)]{
            for _ in 0..<700{
                let a=Double(d.next())*6.28,q=Double(sqrt(d.next()))
                NSColor(srgbRed:0.42,green:0.39,blue:0.36,alpha:Double(d.range(0.02,0.11))).setFill()
                NSGraphicsContext.saveGraphicsState();let t=NSAffineTransform();t.translateX(by:x+cos(a)*q*w/2,yBy:y+sin(a)*q*h/2);t.rotate(byDegrees:Double(d.range(-28,28)));t.concat()
                CGRect(x:-40,y:-2,width:Double(d.range(20,130)),height:Double(d.range(1,5))).fill();NSGraphicsContext.restoreGraphicsState()
            }
        }
        // Orange cut-in stripes
        for k in -1...1{
            let y=1745+Double(k)*228
            let p=NSBezierPath();p.move(to:.init(x:152,y:y-108));p.line(to:.init(x:872,y:y+42));p.line(to:.init(x:872,y:y+152));p.line(to:.init(x:152,y:y+2));p.close();color(accent).setFill();p.fill()
        }
        for _ in 0..<9000{NSColor(white:Double(d.range(0,0.2)),alpha:0.42).setFill();CGRect(x:Double(d.range(150,870)),y:Double(d.range(1380,2130)),width:Double(d.range(1,16)),height:Double(d.range(1,3))).fill()}
        color(0x62f5d0).setFill();CGRect(x:162,y:330,width:700,height:46).fill()
        for _ in 0..<300{NSColor(white:0.1,alpha:0.3).setFill();CGRect(x:Double(d.range(160,860)),y:Double(d.range(325,378)),width:Double(d.range(2,20)),height:2).fill()}
    }}
    static func graphic(_ accent:Int=0xff6426)->NSImage {return art(1024,3490){r in
        color(0xf2e6cf).setFill();r.fill()
        color(0x12303a).setFill();CGRect(x:0,y:0,width:1024,height:1500).fill()
        color(accent).setFill();NSBezierPath(ovalIn:CGRect(x:172,y:1500-340,width:680,height:680)).fill()
        let c=[0x0f4e58,0x1c8480,0x62f5d0,0x12303a]
        for k in 0..<4{let p=NSBezierPath();p.move(to:.zero)
            for i in 0...32{let x=Double(i)*32;p.line(to:.init(x:x,y:1440-Double(k)*190+sin(x*0.011+Double(k)*1.4)*70))}
            p.line(to:.init(x:1024,y:0));p.close();color(c[k]).setFill();p.fill()}
        NSGraphicsContext.saveGraphicsState();let t=NSAffineTransform();t.translateX(by:512,yBy:2420);t.rotate(byDegrees:90);t.concat()
        Signs.text("SLIP",Signs.font("Futura-CondensedExtraBold",620),color(0x12303a),0,-390,kern:10);NSGraphicsContext.restoreGraphicsState()
        Signs.text("TIDEWORKS QUAY",Signs.font("HelveticaNeue-Bold",58),color(0xf2e6cf),512,420,kern:8)
        for k in -1...1{let y=300.0,x=512+Double(k)*110;let p=NSBezierPath();p.move(to:.init(x:x-50,y:y-70));p.line(to:.init(x:x,y:y-70));p.line(to:.init(x:x+50,y:y+50));p.line(to:.init(x:x,y:y+50));p.close();color(accent).setFill();p.fill()}
        // Slide scratches through the paint to raw maple
        var d=Dice(31)
        for _ in 0..<420{color([0xd8a66a,0xe8c592,0x8a6238][Int(d.next()*2.99)]).withAlphaComponent(Double(d.range(0.15,0.8))).setFill()
            let y=1745+Double(d.range(-1,1))*Double(d.next())*900;CGRect(x:Double(d.range(20,900)),y:y,width:Double(d.range(20,340)),height:Double(d.range(1,6))).fill()}
    }}
    static let ply={()->NSImage in art(1024,112){r in
        let c=[0xd9a768,0xe3b87e,0x2fae95,0xdcae72,0xcf9a5c,0xe0572a,0xd9a768];var d=Dice(8)
        for k in 0..<7{color(c[k]).setFill();CGRect(x:0,y:Double(k)*16,width:1024,height:16).fill();color(0x5b3a1e).withAlphaComponent(0.55).setFill();CGRect(x:0,y:Double(k)*16,width:1024,height:1.6).fill()}
        for _ in 0..<1500{color(0x4a2e18).withAlphaComponent(Double(d.range(0.05,0.3))).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*112,width:Double(d.range(4,60)),height:1).fill()}
        for _ in 0..<26{color(0xf0d3a2).withAlphaComponent(0.5).setFill();CGRect(x:Double(d.next())*1024,y:Double(d.next())*90,width:Double(d.range(3,26)),height:Double(d.range(6,24))).fill()}
    }}
    static func half(_ z:Float)->Float{let q=max(0,abs(z)-0.32)/0.13;return 0.132*sqrt(max(0,1-q*q))}
    static func rise(_ x:Float,_ z:Float)->Float{
        let k=max(0,abs(z)-0.292)/0.158;return 0.006*pow(abs(x)/0.132,2)*(1-k*0.6)+0.040*k*k*(1.35-0.35*k)
    }
    static func geometry(_ p:[V3],_ u:[V2],_ i:[UInt32])->SCNGeometry{
        var n=[V3](repeating:.zero,count:p.count)
        for t in stride(from:0,to:i.count,by:3){let a=Int(i[t]),b=Int(i[t+1]),c=Int(i[t+2]);let q=cross(p[b]-p[a],p[c]-p[a]);n[a]+=q;n[b]+=q;n[c]+=q}
        n=n.map{length($0)>0 ? normalize($0):V3(0,1,0)}
        return SCNGeometry(sources:[SCNGeometrySource(vertices:p.map{SCNVector3($0)}),SCNGeometrySource(normals:n.map{SCNVector3($0)}),SCNGeometrySource(textureCoordinates:u.map{CGPoint(x:Double($0.x),y:Double($0.y))})],elements:[SCNGeometryElement(indices:i,primitiveType:.triangles)])
    }
    static func lathe(_ prof:[(Float,Float)],_ seg:Int=40)->SCNGeometry{
        // Axis along x. Profile pairs are (x, radius).
        var p=[V3](),u=[V2](),i=[UInt32]()
        for (k,q) in prof.enumerated(){for s in 0...seg{let a=Float(s)/Float(seg)*6.28318;p.append(V3(q.0,cos(a)*q.1,sin(a)*q.1));u.append(V2(0.5+cos(a)*q.1/0.08,0.5+sin(a)*q.1/0.08));_=k}}
        let w=UInt32(seg+1)
        for k in 0..<UInt32(prof.count-1){for s in 0..<UInt32(seg){let o=k*w+s;i += [o,o+1,o+w+1,o,o+w+1,o+w]}}
        return geometry(p,u,i)
    }
    init(){
        let ride=Board.ride
        // Deck shell
        let nz=88,nx=14,t:Float=0.0118
        var stations=[Float]()
        for k in 0...nz{let s=Float(k)/Float(nz)*2-1;stations.append(0.45*sin(s * .pi/2*0.999))}
        func sheet(_ dy:Float,_ up:Bool)->SCNGeometry{
            var p=[V3](),u=[V2](),i=[UInt32]()
            for z in stations{let w=Board.half(z);for k in 0...nx{let x=w*(Float(k)/Float(nx)*2-1)
                p.append(V3(x,Board.rise(x,z)+dy,z));u.append(V2(up ? 0.5+x/0.264:0.5-x/0.264,0.5+z/0.9))}}
            let W=UInt32(nx+1)
            for j in 0..<UInt32(nz){for k in 0..<UInt32(nx){let o=j*W+k;i += up ? [o,o+W,o+W+1,o,o+W+1,o+1]:[o,o+W+1,o+W,o,o+1,o+W+1]}}
            return Board.geometry(p,u,i)
        }
        let normal=Board.noise(256,3){d,_,_ in(UInt8(128+d.range(-62,62)),UInt8(128+d.range(-62,62)),UInt8(215))}
        let g=ride(Board.pbr(0xffffff,0.72));g.diffuse.contents=Board.grip();g.normal.contents=normal;g.normal.contentsTransform=SCNMatrix4MakeScale(2.2,7.5,1)
        g.normal.wrapS = .repeat;g.normal.wrapT = .repeat;g.normal.intensity=1.0;g.diffuse.maxAnisotropy=8;g.diffuse.mipFilter = .linear
        let under=ride(Board.pbr(0xffffff,0.46));under.diffuse.contents=Board.graphic();under.diffuse.mipFilter = .linear;under.diffuse.maxAnisotropy=8
        let edge=ride(Board.pbr(0xffffff,0.5));edge.diffuse.contents=Board.ply();edge.diffuse.wrapS = .repeat;edge.isDoubleSided=true;edge.diffuse.mipFilter = .linear
        let top=sheet(0.0118,true);top.materials=[g];node.addChildNode(Node(geometry:top))
        let bot=sheet(0,false);bot.materials=[under];node.addChildNode(Node(geometry:bot))
        do{
            var loop=[V2]();for z in stations{loop.append(V2(Board.half(z),z))};for z in stations.reversed(){loop.append(V2(-Board.half(z),z))}
            var p=[V3](),u=[V2](),i=[UInt32](),run:Float=0
            for (k,q) in loop.enumerated(){
                if k>0{run+=length(q-loop[k-1])};let y=Board.rise(q.x,q.y),o=length(q)>0 ? normalize(V2(q.x/0.132,q.y/0.6))*0.0016:.zero
                for (h,v) in [(Float(0),Float(0)),(t*0.5,1),(t,0)]{p.append(V3(q.x+o.x*v,y+h,q.y+o.y*v));u.append(V2(run*1.6,1-h/t))}
            }
            for k in 0..<UInt32(loop.count-1){for r in 0..<UInt32(2){let o=k*3+r;i += [o,o+1,o+4,o,o+4,o+3]}}
            let e=Board.geometry(p,u,i);e.materials=[edge];node.addChildNode(Node(geometry:e))
        }
        // Hardware
        let scratch=Board.noise(256,12){d,x,y in let v=UInt8(120+d.range(-40,60)+(y%23==0 ? 60:0));return(v,v,v)}
        let alu=ride(Board.pbr(0xc9ced4,0.36,1));alu.roughness.contents=scratch
        let steel=ride(Board.pbr(0x9aa1a8,0.25,1)),black=ride(Board.pbr(0x121417,0.5,0.4)),bush=ride(Board.pbr(0xff5a1c,0.42)),mint=ride(Board.pbr(0x62f5d0,0.42))
        let ure=ride(Board.pbr(0xf3e3c4,0.40));ure.subsurfaceTint();gripMat=g;printMat=under;tyre=ure;metalMat=alu
        let wheelArt=ride(Board.pbr(0xffffff,0.42));wheelArt.diffuse.contents=art(512,512){r in
            color(0xf0dfbf).setFill();r.fill()
            color(0xe8551e).setStroke();let p=NSBezierPath();p.appendArc(withCenter:.init(x:256,y:256),radius:168,startAngle:20,endAngle:160);p.lineWidth=34;p.stroke()
            color(0x1b9c86).setStroke();let q=NSBezierPath();q.appendArc(withCenter:.init(x:256,y:256),radius:168,startAngle:200,endAngle:340);q.lineWidth=34;q.stroke()
            var d=Dice(4);for _ in 0..<500{NSColor(white:0.2,alpha:Double(d.range(0.02,0.16))).setFill();CGRect(x:Double(d.next())*512,y:Double(d.next())*512,width:Double(d.range(2,24)),height:2).fill()}
        }
        func put(_ g:SCNGeometry,_ m:SCNMaterial,_ x:Double,_ y:Double,_ z:Double,_ p:Node)->Node{g.materials=[m];let n=Node(geometry:g);n.position=SCNVector3(x,y,z);p.addChildNode(n);return n}
        for s in [-1.0,1.0]{
            let truck=Node();truck.position=SCNVector3(0,0,s*0.286);truck.eulerAngles.y=s>0 ? 0:Double.pi;node.addChildNode(truck)
            _=put(SCNBox(width:0.056,height:0.006,length:0.088,chamferRadius:0.002),black,0,-0.003,0,truck)
            _=put(SCNBox(width:0.052,height:0.008,length:0.082,chamferRadius:0.003),alu,0,-0.010,0,truck)
            _=put(SCNBox(width:0.026,height:0.016,length:0.026,chamferRadius:0.005),alu,0,-0.020,0.022,truck)
            let pin=put(SCNCylinder(radius:0.0045,height:0.052),steel,0,-0.034,-0.008,truck);pin.eulerAngles.x=0.42
            let b1=put(SCNCylinder(radius:0.0125,height:0.011),bush,0,-0.026,-0.004,truck);b1.eulerAngles.x=0.42
            let b2=put(SCNCone(topRadius:0.012,bottomRadius:0.009,height:0.010),mint,0,-0.046,-0.013,truck);b2.eulerAngles.x=0.42
            let nut=put(SCNCylinder(radius:0.007,height:0.006),steel,0,-0.056,-0.0175,truck);nut.eulerAngles.x=0.42
            // Hanger: tapered body cast around the axle
            let hang=Board.lathe([(-0.083,0.0001),(-0.083,0.0085),(-0.078,0.0105),(-0.05,0.0115),(-0.022,0.017),(0,0.0195),(0.022,0.017),(0.05,0.0115),(0.078,0.0105),(0.083,0.0085),(0.083,0.0001)],24)
            let h=put(hang,alu,0,-0.052,0,truck);h.scale=SCNVector3(1,0.85,0.95)
            _=put(SCNBox(width:0.024,height:0.014,length:0.042,chamferRadius:0.006),alu,0,-0.041,0.016,truck)
            let ax=put(SCNCylinder(radius:0.004,height:0.246),steel,0,-0.055,0,truck);ax.eulerAngles.z = .pi/2
            for q in [-1.0,1.0]{
                for d in [-0.027,0.027]{
                    let bolt=put(SCNCylinder(radius:0.0046,height:0.0022),q*d<0 && s<0 ? mint:steel,q*0.021,0.0130,d,truck);_=bolt
                    _=put(SCNCylinder(radius:0.0022,height:0.0024),black,q*0.021,0.0131,d,truck)
                    _=put(SCNCylinder(radius:0.0042,height:0.005),steel,q*0.021,-0.016,d,truck)
                }
                let w=Node();w.position=SCNVector3(q*0.107,-0.055,0);truck.addChildNode(w);wheels.append(w)
                let body=Board.lathe([(-0.018,0.020),(-0.019,0.029),(-0.0165,0.0352),(-0.012,0.0378),(0.012,0.0378),(0.0165,0.0352),(0.019,0.029),(0.018,0.020)])
                _=put(body,ure,0,0,0,w)
                for f in [-1.0,1.0]{
                    let face=Board.lathe([(Float(f)*0.0183,0.0205),(Float(f)*0.0192,0.0290)],40);let n=put(face,wheelArt,0,0,0,w);wheelArt.isDoubleSided=true;_=n
                    let core=Board.lathe([(Float(f)*0.0135,0.0001),(Float(f)*0.0135,0.0112),(Float(f)*0.0150,0.0116),(Float(f)*0.0150,0.0205),(Float(f)*0.0183,0.0205)],28);core.materials=[steel];steel.isDoubleSided=true;w.addChildNode(Node(geometry:core))
                    let shield=put(SCNCylinder(radius:0.0098,height:0.0006),mint,f*0.0139,0,0,w);shield.eulerAngles.z = .pi/2
                }
                for k in 0..<6{let a=Double(k)/6*6.283;_=put(SCNBox(width:0.031,height:0.004,length:0.004,chamferRadius:0),black,0,cos(a)*0.0155,sin(a)*0.0155,w)}
                let nt=put(SCNCylinder(radius:0.0062,height:0.007),steel,q*0.127,-0.055,0,truck);nt.geometry!.materials=[steel];(nt.geometry as! SCNCylinder).radialSegmentCount=6;nt.eulerAngles.z = .pi/2
            }
        }
    }
}
extension SCNMaterial{
    /// Slight inner glow for translucent urethane.
    func subsurfaceTint(){
        shaderModifiers=[.fragment:"_output.color.rgb+=float3(0.10,0.055,0.02)*_output.color.rgb;_output.color.a=0.5;"]
    }
}
