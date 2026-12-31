import Foundation

enum SkateMaterial:Int {case concrete,wood,pavers,steel}
struct Feature {
    enum Kind {case ramp,rail,block,deck}
    let kind:Kind,x:Double,z:Double,angle:Double,length:Double,width:Double,height:Double
    let material:SkateMaterial
    init(_ k:Kind,_ x:Double,_ z:Double,_ degrees:Double,_ l:Double,_ w:Double,_ h:Double,_ mat:SkateMaterial){
        kind=k;self.x=x;self.z=z;angle=degrees * .pi/180;length=l;width=w;height=h;material=mat
    }
    func local(_ a:Double,_ b:Double)->(side:Double,along:Double){
        ((a-x)*cos(angle)-(b-z)*sin(angle),(a-x)*sin(angle)+(b-z)*cos(angle))
    }
    func inside(_ a:Double,_ b:Double)->Bool {
        let p=local(a,b)
        return abs(p.side)<=width/2 && abs(p.along)<=length/2
    }
    func level(_ a:Double,_ b:Double)->Double {
        kind == .ramp ? height*(0.5+local(a,b).along/length):height
    }
}
struct Arena {
    static let radius=32.0
    let id:Int,features:[Feature],secrets:[CGPoint],floor:SkateMaterial
    init(_ id:Int){
        self.id=id
        func jump(_ x:Double,_ z:Double,_ a:Double,_ length:Double,_ height:Double)->Feature{
            Feature(.ramp,x,z,a,length,4,height,id==2 ? .wood:.concrete)
        }
        func rail(_ x:Double,_ z:Double,_ a:Double,_ length:Double)->Feature{
            Feature(.rail,x,z,a,length,0.12,Balance.top,.steel)
        }
        func block(_ x:Double,_ z:Double,_ a:Double,_ w:Double)->Feature{
            Feature(.block,x,z,a,0.32,w,0.32,.steel)
        }
        func pad(_ x:Double,_ z:Double,_ a:Double,_ l:Double)->Feature{
            Feature(.deck,x,z,a,l,3.2,0.31,id==3 ? .pavers:.wood)
        }
        floor=id==2 ? .wood:id==3 ? .pavers:.concrete
        switch id {
        case 1: // Slipway: central launch, rail run and a diagonal return
            features=[jump(0,-12,0,4,0.86),rail(0,4,0,10),jump(-12,12,135,5,1.14),
                      pad(-12,-4,0,7),block(12,-4,0,4),rail(14,10,165,8),jump(9,19,-90,4,0.8),
                      block(-9,-19,-75,3),pad(19,-11,35,5)]
        case 2: // Cold Store: pairs of low rails and opposing plywood launches
            features=[rail(0,-9,0,8),rail(-6,-8,0,6),jump(0,5,0,5,1.08),pad(0,16,0,6),
                      jump(14,9,180,4,0.9),jump(14,-10,0,4,0.9),rail(-15,9,90,9),
                      pad(-17,-7,15,8),block(-10,18,90,4),block(8,-17,90,3)]
        case 3: // Downtown: offset ledges and diagonal rails
            features=[block(0,-13,0,3),pad(-4,-4,30,6),rail(6,-3,35,10),jump(-13,-12,-25,4,0.8),
                      block(2,10,-45,5),rail(-12,13,95,11),jump(15,12,225,5,1.16),
                      pad(18,-8,0,9),block(8,-19,90,4),jump(-18,1,90,3.5,0.7)]
        default: // Quay: long pier ledges
            features=[pad(0,-9,0,7),rail(0,8,0,11),block(-9,2,0,4),block(-9,6,0,4),
                      jump(12,-9,0,4,0.72),pad(12,5,0,10),rail(-16,-11,160,8),jump(-8,18,90,4,0.82)]
        }
        secrets=(0..<3).map{i in
            let t=Double(i)*2.094395+Double(id)*0.71
            return CGPoint(x:27*sin(t),y:27*cos(t))
        }
    }
    func support(_ x:Double,_ z:Double)->Feature? {
        features.first{($0.kind == .ramp || $0.kind == .deck) && $0.inside(x,z)}
    }
}
extension Ride {
    mutating func explore(_ id:Int){
        arena=Arena(id);z = -22;x=0;bearing=0
    }
    var support:Feature? {arena?.support(x,z)}
    var incline:Double {
        guard let f=support,f.kind == .ramp else{return 0}
        return f.height/f.length*cos(bearing-f.angle)
    }
    var terrain:SkateMaterial {
        if balance.locked {return .steel}
        return support?.material ?? arena?.floor ?? .concrete
    }
    mutating func freeStep(_ dt:Double){
        guard let map=arena else{return}
        let old=ground,grade=incline,fromX=x,fromZ=z
        if air==0 && !balance.locked && recovery<=0 {
            bearing+=vx/5.2*min(2.35,15/max(speed,1))*dt
        }
        let ds=speed*dt
        x+=sin(bearing)*ds;z+=cos(bearing)*ds;odometer+=ds
        let radius=hypot(x,z)
        if radius>Arena.radius {
            let normal=atan2(x,z),offset=bearing-normal
            x*=Arena.radius/radius;z*=Arena.radius/radius
            if cos(offset)>0 {
                bearing=normal+(sin(offset)<0 ? -1:1)*1.82
                speed*=0.88;vx=0
            }
        }
        for (i,p) in map.secrets.enumerated() where !found.contains(i) && hypot(p.x-x,p.y-z)<1.35 {
            found.insert(i);message("HIDDEN WHEEL  \(found.count)/3")
        }
        if air==0 && !balance.locked {
            if ground-old>0.12 {
                x=fromX;z=fromZ
                if recovery<=0 {crashObstacle();bearing += .pi}
            } else if old-ground>0.09 && recovery<=0 {
                build(0,0,power:0)
                if air>0 {
                    flight.origin=old;flight.altitude=old
                    flight.initial=max(0,speed*grade);flight.vertical=flight.initial
                    flight.pitchRate=0;rampAir=true;trick="AIR";history=[];popTime = -1
                }
            } else if ground != old {
                speed=sqrt(max(0,speed*speed-2*Flight.gravity*(ground-old)))
            }
        }
        if !balance.locked && recovery<=0 {
            for (i,f) in map.features.enumerated() where f.kind == .block || f.kind == .rail {
                let q=f.local(x,z)
                guard abs(q.along)<=f.length/2 else{continue}
                if f.kind == .block {
                    if abs(q.side)<f.width/2 && !f.inside(fromX,fromZ) {
                        if clearance<f.height {
                            if air>0 {flight.impact=true} else {crashObstacle()}
                        } else if air>0 {clearBonus+=300}
                    }
                    continue
                }
                if ignoredRail==i {continue}
                if abs(q.side)<0.15 && clearance<Balance.top && (air==0 || flight.vertical>0) {
                    let was=f.local(fromX,fromZ)
                    if air>0 {flight.impact=true}
                    else if abs(was.side)>=0.15 || abs(was.along)>f.length/2 {
                        x=fromX;z=fromZ;crashObstacle();bearing += .pi
                    }
                    continue
                }
                guard abs(q.side)<(manual ? 0.16:0.30),air>0,flight.vertical<0,
                      flight.altitude<=Balance.top,flight.altitude>=Balance.top-0.10,
                      !flight.turning,!flight.impact,riding else{continue}
                let delta=bearing-f.angle
                let sign=cos(delta)>=0 ? 1.0:-1.0
                let side=slideArmed || abs(sin(delta))>0.40
                bearing=f.angle+(sign<0 ? .pi:0)
                x=f.x+sin(f.angle)*q.along;z=f.z+cos(f.angle)*q.along
                railIndex=i;slideArmed=false
                balance=Balance(move:side ? .slide:.grind,end:f.length/2-sign*q.along)
                air=0;landing = .clean;vx=0;lean=0;history=[]
                if pair.count==2 {calibrate(pair[0],pair[1])}
                message(balance.move!.rawValue);break
            }
        }
        if let index=ignoredRail {
            let r=map.features[index],q=r.local(x,z)
            if abs(q.side)>0.42 || abs(q.along)>r.length/2+0.15 {ignoredRail=nil}
        }
        balanceStep(dt,fromZ,ds)
    }
}
