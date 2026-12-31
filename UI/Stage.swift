import Cocoa
import SceneKit
import simd

/// Points the game's own camera at the board while a menu is open, then hands it back.
/// Call `frame` straight after World.render, with both inside one SCNTransaction. Otherwise the
/// renderer can draw between the two commits and flash the gameplay camera.
final class Stage {
    struct Shot {
        var eye:SIMD3<Float>,look:SIMD3<Float>,fov=46.0
    }
    // Offsets from the board in metres. +z is behind it. Looking below the board lifts it above the kerb.
    static let shots:[String:Shot]=[
        "title":Shot(eye:[1.25,0.20,-1.35],look:[0.42,0.40,0.3],fov:46),
        "continue":Shot(eye:[0.92,0.34,0.98],look:[-0.16,-0.02,-0.12],fov:42),
        "free":Shot(eye:[-1.35,0.42,1.25],look:[0.35,0.02,-0.9],fov:54),
        "school":Shot(eye:[0.62,1.02,1.10],look:[0.02,-0.12,0.02],fov:46),
        "attack":Shot(eye:[-0.95,0.16,0.35],look:[0.05,-0.03,-0.1],fov:44),
        "trial":Shot(eye:[0.35,0.62,1.75],look:[0,0.12,-4],fov:58),
        "park":Shot(eye:[1.7,0.9,2.1],look:[0,0,-1.2],fov:50),
        "arena":Shot(eye:[-4.6,2.7,5.6],look:[1.1,0.45,-3.4],fov:52),
        "deck":Shot(eye:[0.46,0.34,0.36],look:[0,-0.02,0.02],fov:46),
        "workshop":Shot(eye:[-0.70,0.76,1.80],look:[-0.70,0.70,0],fov:40),
        "tricks":Shot(eye:[0.95,0.10,-0.25],look:[0,0.12,-0.02],fov:50),
        "settings":Shot(eye:[-0.62,0.62,1.35],look:[-0.62,0.08,-0.5],fov:50),
        "quit":Shot(eye:[0.3,0.5,3.4],look:[0,0.3,0],fov:50)
    ]
    private var from=Shot(eye:.zero,look:.zero),to=Stage.shots["title"]!,t=1.0,span=1.0
    private(set) var hold=Spring(1,hz:0.75,damp:1)      // 1 menu camera, 0 gameplay camera
    private var base=54.0,wrote = -1.0,knock=Spring(0,hz:7,damp:0.22),drift=0.0
    private var side=Spring(0,hz:1.4,damp:0.9)
    func go(_ name:String,_ seconds:Double=0.95){
        guard let s=Stage.shots[name] else {return}
        from=now;to=s;t=0;span=Motion.reduced ? 0.01:seconds
    }
    private var now:Shot {
        let k=t<1 ? 1-pow(1-t,4):1,f=Float(k)
        return Shot(eye:from.eye+(to.eye-from.eye)*f,look:from.look+(to.look-from.look)*f,fov:mix(from.fov,to.fov,k))
    }
    func menu(_ on:Bool){hold.target=on ? 1:0}
    /// Steps the gameplay camera sideways so the board clears the settings slab.
    func aside(_ on:Bool){side.target=on ? 1:0}
    func thud(_ k:Double){knock.v-=k*Settings.value("shake")*0.9}
    private static func aim(_ d:SIMD3<Float>)->simd_quatf {
        let z = -simd_normalize(d),x=simd_normalize(simd_cross([0,1,0],z)),y=simd_cross(z,x)
        return simd_quatf(simd_float3x3(columns:(x,y,z)))
    }
    func frame(_ cam:SCNNode,boardX:Double,boardZ:Double,_ dt:Double){
        // The World may animate its own lens. The player's setting is an offset on top of it.
        let lens=Double(cam.camera?.fieldOfView ?? 54)
        if abs(lens-wrote)>0.0001 {base=lens}
        t=min(1,t+dt/span);hold.step(dt);knock.step(dt);side.step(dt);drift+=dt
        SCNTransaction.begin();SCNTransaction.animationDuration=0
        var eye=cam.simdPosition,turn=cam.simdOrientation
        eye.z+=Float(Settings.value("distance"));eye.y+=Float(Settings.value("height")+knock.x*0.05)
        let play=base+Settings.value("fov")-54
        eye.x-=Float(side.x*1.03*tan(play*Double.pi/360)*(1.68+Settings.value("distance")))
        let k=clamp(hold.x)
        if k>0.0005 {
            let s=now,rig=SIMD3<Float>(Float(boardX),0,Float(boardZ))
            // A slow handheld drift keeps the menu alive.
            let sway=Motion.reduced ? SIMD3<Float>.zero:SIMD3<Float>(Float(sin(drift*0.31))*0.035,Float(sin(drift*0.47))*0.014,Float(cos(drift*0.26))*0.03)
            let q=Float(smooth(k))
            eye=eye*(1-q)+(rig+s.eye+sway)*q
            turn=simd_slerp(turn,Stage.aim(s.look-s.eye-sway*0.5),q)
            wrote=mix(play,s.fov,Double(q))
        } else {wrote=play}
        cam.camera?.fieldOfView=CGFloat(wrote)
        cam.simdPosition=eye;cam.simdOrientation=turn
        SCNTransaction.commit()
    }
}
