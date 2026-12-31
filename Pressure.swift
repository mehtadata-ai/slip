import Foundation

// One aggregate signal. A missing stream leaves the normal gesture model intact.
struct DeckLoad {
    var target=0.0, level=0.0, peak=0.0, held=0.0, yaw=0.0
    var sliding=false, cushioned=false, squeeze=0.0
    var grip:Double {max(0,1-abs(level-0.48)/0.32)}
    mutating func sample(_ raw:Double,stage:Int) {
        target=stage<1 || !raw.isFinite ? 0:stage>1 ? 1:min(1,max(0,raw))
    }
    mutating func takeoff(_ base:Double)->Double {
        let p=max(peak,level,target)
        peak=0;held=0;sliding=false;yaw=0;squeeze=0;cushioned=false
        return base+(1-base)*p*0.78
    }
    mutating func tick(_ dt:Double,_ turn:Double,_ speed:Double,_ ground:Bool,_ late:Bool) {
        let old=level
        level+=(target-level)*(1-exp(-dt*32))
        peak=ground ? max(level,peak-dt*3.8):0
        squeeze=max(0,squeeze-dt)
        if late && old<0.40 && level>=0.40 {squeeze=0.17}
        if !ground || speed<3 || level<0.45 || abs(turn)<0.34 {
            sliding=false;held=0
        } else if level>0.67 && abs(turn)>0.58 && speed>4.3 {
            held+=dt
            if held>0.115 {sliding=true}
        } else {held=0}
        let angle=sliding ? turn*1.14:0
        yaw=ground ? yaw+(angle-yaw)*(1-exp(-dt*11)):0
    }
}
