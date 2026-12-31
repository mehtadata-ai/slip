import Foundation

// Course coordinates in metres. Collision and rendering share these definitions.
enum Park {
    static let period=72.0, rail=36.0
    struct Ramp {
        let x:Double,z:Double,width:Double,length:Double,rise:Double
        var slope:Double {rise/length}
        func contains(_ lateral:Double)->Bool {abs(lateral-x)<=width/2}
    }
    static let ramps=[
        Ramp(x:0,z:9,width:2.9,length:4,rise:0.86),
        Ramp(x:2.8,z:22,width:2.5,length:3.2,rise:0.76),
        Ramp(x:-2.6,z:50,width:2.8,length:4.2,rise:1.15),
        Ramp(x:1.4,z:60,width:2.6,length:3.3,rise:0.62)
    ]
    static let barriers:[(x:Double,z:Double,width:Double,height:Double)]=[
        (-2.6,24,2.3,0.29),(2.7,42,2.2,0.32),(0,65,1.9,0.25)
    ]
}
extension Ride {
    var parkZ:Double {z.truncatingRemainder(dividingBy:Park.period)}
    var ramp:Park.Ramp? {
        guard park && arena==nil else{return nil}
        return Park.ramps.first{$0.contains(x) && parkZ >= $0.z && parkZ < $0.z+$0.length}
    }
    var ground:Double {
        if let f=support {return f.level(x,z)}
        guard let r=ramp else{return 0}
        return (parkZ-r.z)*r.slope
    }
    var railSpacing:Double {park ? Park.period:Balance.spacing}
    var scoreLeft:Double {max(0,60-time)}
    mutating func push(){
        guard riding,air==0,!balance.active,balance.drop==0,recovery<=0,!finished,kickWait<=0 else{return}
        speed=min(13,speed+2.35);kickWait=0.38;kicks+=1
        lastAction="PUSH";message("PUSH")
    }
    mutating func parkStep(_ old:Double,_ oldGround:Double,_ slope:Double){
        if air==0 && recovery<=0 && !balance.locked {
            if oldGround>0 && ground==0 {
                let offLip=slope>0 && Park.ramps.contains{abs(parkZ-($0.z+$0.length))<0.2}
                build(0,0,power:0)
                if air>0 {
                    flight.origin=oldGround;flight.altitude=oldGround
                    flight.initial=offLip ? max(0.3,speed*slope):0
                    flight.vertical=flight.initial;flight.pitchRate=0
                    rampAir=true;trick="AIR";history=[];popTime = -1
                }
            } else if ground>oldGround {
                if ground-oldGround>0.16 {crashObstacle();x=oldX;vx=0}
                else {speed=sqrt(max(0,speed*speed-2*Flight.gravity*(ground-oldGround)))}
            }
        }
        for b in Park.barriers where parkZ>=b.z && parkZ-(z-old)<b.z && abs(x-b.x)<b.width/2+0.1 {
            if clearance<b.height {
                if air>0 {flight.impact=true} else {crashObstacle()}
            } else if air>0 {clearBonus+=300}
        }
    }
    mutating func crashObstacle(){
        if balance.active {endBalance(true);return}
        speed*=0.32;vx=0;recovery=0.42;landing = .bail
        arcade.crash();chain=0;remaining=0;combo=[];bank=0;message("CLIPPED OBSTACLE")
    }
    mutating func endScoreRun(){
        if balance.active {endBalance(false)}
        score+=bank;best=max(best,bank);bank=0;remaining=0
        finished=true;time=60;arcade.suspend()
    }
}
