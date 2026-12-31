import SceneKit
/// Kept for the game host. The course itself now belongs to each venue in World, built from Park.swift.
/// This swaps the host's stand-in rail boxes for the finished rail while leaving position and visibility to gameplay.
final class ParkScene{
    private var dressed=[SCNNode]()
    func render(_ ride:Ride,_ scene:SCNScene){
        if dressed.count<3{
            for n in scene.rootNode.childNodes where n.childNode(withName:"railModel",recursively:false)==nil && n.childNodes.contains(where:{
                guard let b=$0.geometry as? SCNBox else{return false};return abs(Double(b.length)-Balance.length)<0.001 && Double(b.width)<0.2
            }){
                n.childNodes.forEach{$0.isHidden=true}
                let r=SCNNode();r.name="railModel";r.categoryBitMask=World.bitScene|World.bitMirror;n.addChildNode(r);dressed.append(n)
            }
        }
        let g=World.live?.railGeometry(ride.park)
        for n in dressed{if let r=n.childNode(withName:"railModel",recursively:false),r.geometry !== g{r.geometry=g}}
    }
}
