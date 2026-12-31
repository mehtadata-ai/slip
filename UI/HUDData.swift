import Foundation

// The whole contract between gameplay and interface. Nothing in UI/ except RideBridge.swift
// knows about Ride. Optional values are systems the HUD hides until gameplay supplies them.

struct PadFrame {
    var aspect=1.6
    var front:CGPoint?,rear:CGPoint?      // normalised trackpad coordinates, origin bottom left
    var extra=[CGPoint]()
    var push:CGPoint?,pushWait=0.0         // third finger, and 0...1 until the next push counts
    var steer=0.0                          // -1...1
    var steerSource=""                    // SHIFT, TURN or CENTER
    var centre=0.5                         // neutral midpoint x
    var travel=0.0                         // 0...1 progress of the current pop flick
    var popDistance=0.064                  // flick length needed, in pad heights
    var flip=0,scoop=0                     // recognised flick directions
    var airborne=false
}

struct HUDFrame {
    enum Phase {case idle,roll,air,grind,manual,bail}
    enum Catch {case none,wait,now,armed,caught}
    struct Lesson {var drill="",index=0,count=18,title="",cue="",tip="",flip=0,scoop=0,nose=false,twist=false}
    /// Free roam only. The arena is the game's own definition, so the map can't disagree with the ground.
    struct Map {var arena:Arena,x=0.0,z=0.0,bearing=0.0,found=Set<Int>(),timed=false}
    struct Race {var time=0.0,gate=0,total=10}
    struct Challenge {var title="",done=0,total=1}
    struct Level {var number=1,progress=0.0,gained=0}

    var phase=Phase.idle
    var time=0.0,clock=0.0                 // simulation seconds, and the clock shown to the player
    var flip=0,scoop=0,nose=false          // flicks read in the current or last jump
    var timeLeft:Double?                   // Score Attack only
    var score=0,pending=0,chain=0
    var comboLeft=0.0                      // 0...1. Paused while airborne.
    var comboHeld=false
    var kmh=0.0
    var trick="",line=[String]()          // current trick, and tricks in this combo
    var charge:Double?,sweet=0.68...0.90,inZone=false
    var air=0.0,height=0.0,peak=0.6        // flight progress, metres, metres
    var flickEnds=0.53,catchEnds=0.99      // flight progress where each window closes
    var catching=Catch.none
    var bank=0.0,spin=0.0                  // turns completed
    var bankGoal=0,spinGoal=0.0            // turns required
    var balance:Double?                    // -1...1, falls off at either end
    var balanceName="",balanceMetres=0.0,balancePoints=0
    var rail:RailGuide?,railLeft:Double?,railLength=1.0   // before the rail, and while on it
    var map:Map?
    var flow:Double?,flowReady=0.2,focusReady=false,focusActive=false,timeScale=1.0
    var lesson:Lesson?,race:Race?,challenge:Challenge?,level:Level?
    var pad=PadFrame()
}

struct RailRide {var index = -1,move=BalanceMove.grind,metres=0.0,points=0,out=false}

enum HUDEvent {
    case railOn(BalanceMove,Int)           // locked on, with the feature index
    case railDone(RailRide)                // left the rail upright. `out` means popped off it.
    case feature(Int)                      // rode or launched off an obstacle
    case cleared(Int)                      // jumped a block
    case wheel(Int,Int,Bool)               // index, total found, whether the game keeps it
    case pop(perfect:Bool)
    case trick(String)                     // name changed in the air
    case caught
    case landed(name:String,clean:Bool,points:Int,style:String)
    case bail(String)
    case banked(Int)
    case bonus(String,Int)
    case missed(String)                    // a gesture the game saw but could not accept
    case discovered(String,Int,Int)
    case best(Int)
    case levelUp(Int)
    case push(Double)                      // km/h gained
    case pushRefused(String)
    case verdict(Attempt)                  // the outcome of every attempt, read or not
}

enum HUDStyle:Int {case arcade,realistic,minimal}
