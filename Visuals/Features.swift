import Cocoa
import SceneKit
/// Every obstacle in Explore.swift, modelled to its exact collision size and finished on all sides.
/// Local frame: x runs across (Feature.local side), d runs along (Feature.local along), y is up.
enum Features{
    static func build(_ v:Venue,_ a:Arena)->Mesh{
        let m=Mesh()
        for (i,f) in a.features.enumerated(){
            let s=Mesh()
            switch f.kind{
            case .ramp:ramp(s,f,v,i)
            case .rail:rail(s,f,v)
            case .block:block(s,f,v,i)
            case .deck:deck(s,f,v,i)
            }
            m.add(s,-Float(f.angle),Float(f.x),0,-Float(f.z))
        }
        return m
    }
    static func ramp(_ m:Mesh,_ f:Feature,_ v:Venue,_ i:Int){
        let W=Float(f.width/2),L=Float(f.length),H=Float(f.height),D=L/2
        func h(_ d:Float)->Float{H*(0.5+d/L)}
        func at(_ x:Float,_ d:Float,_ e:Float=0)->V3{V3(x,h(d)+e,-d)}
        func strip(_ mat:String,_ a:Float,_ b:Float,_ d0:Float,_ d1:Float,_ e:Float,_ cell:Float=0.35,art:Bool=false){m.quad(at(a,d0,e),at(b,d0,e),at(b,d1,e),at(a,d1,e),mat,cell,uv:art ? Plaza.unit:nil)}
        let face=["pour","pour","skate","tread"][v.rawValue],side=["boards","cast","ply","granite"][v.rawValue]
        strip(face,-W,W,-D,D,0,0.25)
        for s in [Float(-1),1]{strip("orange",min(s*W,s*(W-0.10)),max(s*W,s*(W-0.10)),-D,D,0.003)}
        strip("inox",-W+0.1,W-0.1,-D,-D+0.17,0.002);strip("inox",-W,W,D-0.06,D,0.004);strip("orange",-W+0.1,W-0.1,D-0.36,D-0.09,0.003)
        let n=Int((L/1.05).rounded());for j in 1..<n{let d = -D+L*Float(j)/Float(n);strip("black",-W+0.1,W-0.1,d-0.004,d+0.004,0.0015)}
        if v == .coldstore{for x in [Float(-0.67),0.67]{strip("black",x-0.004,x+0.004,-D,D,0.0015)}}
        for d in [-D+L*0.28,-D+L*0.50]{strip("chevW",-0.75,0.75,d-0.33,d+0.33,0.003,0.6,art:true)}
        for a in stride(from:-W+0.3,through:W-0.3,by:0.425){for d in [-D+0.085,D-0.225]{m.tube("inox",at(a,d,0.002),at(a,d,0.006),0.012,seg:6,cap:true)}}
        // Cheeks, tall end and what holds it up
        let q=8,inset:Float=v == .coldstore || v == .quay ? 0.028:0
        for k in 0..<q{
            let a=max(-D+0.02,-D+L*Float(k)/Float(q)),b = -D+L*Float(k+1)/Float(q),c0 = -W+inset,c1=W-inset
            m.quad(V3(c0,0,-b),V3(c0,0,-a),at(c0,a),at(c0,b),side,0.3);m.quad(V3(c1,0,-a),V3(c1,0,-b),at(c1,b),at(c1,a),side,0.3)}
        m.quad(V3(W,0,-D+inset),V3(-W,0,-D+inset),V3(-W,H,-D+inset),V3(W,H,-D+inset),side,0.4)
        if inset>0{ // timber frame
            for k in 1...6{let d = -D+L*Float(k)/6.2,y=h(d)-0.03;if y>0.08{for s in [Float(-1),1]{m.box("deckwood",s*(W-0.014),y/2,-d,0.027,y,0.07,0,1)}}}
            for k in 0...4{let x = -W+0.05+(2*W-0.10)*Float(k)/4;m.box("deckwood",x,H/2-0.02,-D+0.014,0.08,H-0.05,0.027,0,1)}
            m.box("deckwood",0,0.05,-D+0.014,2*W-0.02,0.09,0.027,0,1)}
        // The drop has its own striped edge so it never looks like a way up.
        m.quad(V3(W,H-0.17,-D-0.003),V3(-W,H-0.17,-D-0.003),V3(-W,H-0.02,-D-0.003),V3(W,H-0.02,-D-0.003),"hazard",0.6,uv:Plaza.unit)
        let g=Graf.ramp(v,i),gh=min(H-0.24,0.80),gw=min(2*W-0.5,gh*3.2)
        m.quad(V3(gw/2,0.03,-D-0.004),V3(-gw/2,0.03,-D-0.004),V3(-gw/2,0.03+gh,-D-0.004),V3(gw/2,0.03+gh,-D-0.004),g,0.5,uv:Plaza.unit)
        let id="yp\(i)";_=Plaza.sign(id,{Marks.plate(String(format:"%.2f",f.height),"METRES",0)},[0,0.01,0.015])
        for s in [Float(-1),1]{let x=s*(W+0.004),a = D-0.24,b=D-0.52,y1=min(0.06+0.36,h(b)-0.05),y0=y1-0.35
            if s<0{m.quad(V3(x,y0,-a),V3(x,y0,-b),V3(x,y1,-b),V3(x,y1,-a),id,1,uv:Plaza.unit)}else{m.quad(V3(x,y0,-b),V3(x,y0,-a),V3(x,y1,-a),V3(x,y1,-b),id,1,uv:Plaza.unit)}}
    }
    static func rail(_ m:Mesh,_ f:Feature,_ v:Venue){
        let L=Float(f.length),T=Float(f.height),paint=["navy","yellow","coral","sage"][v.rawValue]
        m.box("inox",0,T-0.006,0,0.12,0.012,L,0.003,0.5)
        if v == .downtown || v == .quay{for y in [T-0.075,T-0.135]{m.tube(paint,V3(0,y,L/2-0.05),V3(0,y,-L/2+0.05),0.012,seg:7,cell:1.2)}}
        m.box(paint,0,T-0.034,0,0.112,0.044,L-0.004,0.004,0.5,skipBottom:false);m.tube(paint,V3(0,0.105,L/2-0.06),V3(0,0.105,-L/2+0.06),0.017,seg:8,cell:1.2)
        let n=max(2,Int((L/2.4).rounded()))
        for k in 0...n{let z = -L/2+0.05+(L-0.1)*Float(k)/Float(n)
            m.box(paint,0,(T-0.05)/2,z,0.06,T-0.05,0.06,0.006,0.3);m.box("inox",0,0.006,z,0.24,0.012,0.18,0.003,0.5)
            for a in [Float(-0.09),0.09]{for b in [Float(-0.06),0.06]{m.tube("inox",V3(a,0.012,z+b),V3(a,0.022,z+b),0.011,seg:6,cap:true)}}}
        for s in [Float(-1),1]{let z=s*(L/2-0.035)
            m.box("mint",0,T-0.03,z,0.124,0.062,0.07,0.004,0.5,skipBottom:false);m.box("mint",0,T/2-0.02,z,0.066,T-0.07,0.066,0.004,0.5)
            m.box("mintglow",0,T-0.03,s*(L/2+0.001),0.10,0.034,0.004,0,1);m.box("mintglow",0,T/2-0.02,z+s*0.0345,0.03,T-0.10,0.004,0,1)}
    }
    /// Low wall across the line of travel. Both long faces carry the stripes.
    static func block(_ m:Mesh,_ f:Feature,_ v:Venue,_ i:Int){
        let w=Float(f.width),h=Float(f.height),D=Float(f.length)
        switch v{
        case .coldstore:
            for k in 0..<3{m.box("boards",0,0.05+Float(k)*0.10,0,w-0.02,0.094,D-0.03,0.008,0.4)};for k in 0...4{m.box("deckwood",-w/2+0.06+(w-0.12)*Float(k)/4,h/2-0.02,0,0.08,h-0.05,D-0.008,0.004,0.6)}
        case .downtown:m.box("granite",0,h/2-0.01,0,w,h-0.02,D,0.012,0.3)
        case .quay:for s in [Float(-1),1]{m.box("boards",0,h/2-0.015,s*D/4,w,h-0.03,D/2-0.006,0.012,0.4)};for k in 0...3{m.box("steel",-w/2+0.2+(w-0.4)*Float(k)/3,h/2-0.013,0,0.07,h-0.026,D-0.001,0.004,0.6)}
        default:m.box("cast",0,h/2-0.01,0,w,h-0.02,D-0.004,0.015,0.3)
        }
        m.box("inox",0,h-0.010,0,w,0.020,D,0.004,0.4)
        for s in [Float(-1),1]{let z=s*(D/2+0.003),a=s*(w/2-0.10),y0=h*0.26,y1=h-0.045
            m.quad(V3(-a,y0,z),V3(a,y0,z),V3(a,y1,z),V3(-a,y1,z),"hazard",0.5,uv:Plaza.unit)
            m.box("orange",s*(w/2-0.045),h/2,0,0.09,h+0.002,D+0.004,0.006,0.4)}
    }
    static func deck(_ m:Mesh,_ f:Feature,_ v:Venue,_ i:Int){
        let w=Float(f.width),h=Float(f.height),L=Float(f.length)
        let top=["boards","boards","skate","flagstone"][v.rawValue],side=["granite","cast","ply","granite"][v.rawValue],trim=["granite","inox","inox","granite"][v.rawValue]
        let b:Float=v == .downtown || v == .quay ? 0.30:0.06
        m.box(side,0,h/2-0.01,0,w,h-0.02,L,0,0.4)
        m.quad(V3(-w/2+b,h,L/2-b),V3(w/2-b,h,L/2-b),V3(w/2-b,h,-L/2+b),V3(-w/2+b,h,-L/2+b),top,0.35)
        for s in [Float(-1),1]{m.box(trim,s*(w/2-b/2),h-0.03,0,b,0.06,L,0.008,0.5,skipBottom:false);m.box(trim,0,h-0.03,s*(L/2-b/2),w-2*b,0.06,b,0.008,0.5,skipBottom:false)
            // Cream nosing at both ends marks where to hop on.
            m.box("cream",0,h-0.004,s*(L/2-0.05),w-0.02,0.010,0.07,0,0.8);m.quad(V3(-s*(w/2-0.05),0.05,s*(L/2+0.003)),V3(s*(w/2-0.05),0.05,s*(L/2+0.003)),V3(s*(w/2-0.05),h-0.07,s*(L/2+0.003)),V3(-s*(w/2-0.05),h-0.07,s*(L/2+0.003)),"creamstripe",0.5,uv:Plaza.unit)}
        for k in 1..<max(2,Int((L/1.2).rounded())){let z = -L/2+L*Float(k)/Float(max(2,Int((L/1.2).rounded())));m.box("black",0,h+0.0005,z,w-2*b,0.001,0.008,0,1)}
        if v == .coldstore{for s in [Float(-1),1]{for k in 0...Int(L/0.8){m.box("deckwood",s*(w/2-0.006),h/2-0.03,-L/2+0.06+(L-0.12)*Float(k)/Float(Int(L/0.8)),0.016,h-0.09,0.06,0,1)}}}
        for s in [Float(-1),1]{let g=Graf.pad(v,i,s>0),a=min(L*0.6,3.2)/2,x=s*(w/2+0.004)
            if s<0{m.quad(V3(x,0.02,-a),V3(x,0.02,a),V3(x,h-0.075,a),V3(x,h-0.075,-a),g,0.5,uv:Plaza.unit)}else{m.quad(V3(x,0.02,a),V3(x,0.02,-a),V3(x,h-0.075,-a),V3(x,h-0.075,a),g,0.5,uv:Plaza.unit)}}
    }
}
