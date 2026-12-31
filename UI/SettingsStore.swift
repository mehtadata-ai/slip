import Foundation

/// Every setting is one Double in UserDefaults under "ui.<key>". Read them with `Settings.value`.
struct Setting {
    enum Control {case choice([String]),slider(Double,Double,Double,(Double)->String),toggle,action(String)}
    let key:String,label:String,help:String,control:Control,initial:Double
    /// False when the value is saved but no game system reads it yet. The screen says so.
    var live=true
}

enum Settings {
    static var onChange:(String,Double)->Void={_,_ in}
    private static var cache=[String:Double]()
    static func value(_ key:String)->Double {
        if let v=cache[key] {return v}
        let d=UserDefaults.standard
        let v=d.object(forKey:"ui."+key) != nil ? d.double(forKey:"ui."+key):pages.flatMap{$0.items}.first{$0.key==key}?.initial ?? 0
        cache[key]=v
        return v
    }
    static func on(_ key:String)->Bool {value(key)>0.5}
    static func set(_ key:String,_ v:Double){cache[key]=v;UserDefaults.standard.set(v,forKey:"ui."+key);onChange(key,v)}
    static func reset(_ page:Page){for i in page.items {cache[i.key]=i.initial;UserDefaults.standard.removeObject(forKey:"ui."+i.key);onChange(i.key,i.initial)}}
    enum Demo {case world,pad,hud,none}
    struct Page {let name:String,demo:Demo,items:[Setting]}
    /// Board parts are settings too, so the game applies them at launch, but they are chosen in the workshop.
    static let shown=pages.filter{$0.name != "Board" && $0.name != "Maps"}
    private static let pct={(v:Double)->String in "\(Int((v*100).rounded()))%"}
    private static let step={(v:Double)->String in "\(100+Int(v)*8)%"}
    static let pages:[Page]=[
        Page(name:"Display",demo:.world,items:[
            Setting(key:"quality",label:"Graphics quality",help:"Sets the internal 3D resolution. Auto lowers it for you if frames run late. Menus and the HUD stay sharp.",control:.choice(["Auto","Low","Medium","High","Ultra"]),initial:0),
            Setting(key:"mood",label:"Time of day",help:"Three skies over the same plaza. Night is the hardest to read.",control:.choice(["Golden hour","Last light","Night"]),initial:0),
            Setting(key:"window",label:"Display mode",help:"Full screen hides the menu bar and gives the plaza the whole display.",control:.choice(["Window","Full screen"]),initial:0),
            Setting(key:"fps",label:"Frame rate limit",help:"120 needs a ProMotion display and uses more battery.",control:.choice(["30","60","120"]),initial:1)]),
        Page(name:"Camera",demo:.world,items:[
            Setting(key:"fov",label:"Field of view",help:"Wider feels faster and shows more of the ledges either side.",control:.slider(40,75,1){"\(Int($0))°"},initial:54),
            Setting(key:"distance",label:"Distance",help:"How far the camera follows behind the board.",control:.slider(-0.5,1.2,0.1){String(format:"%.1f m",1.68+$0)},initial:0),
            Setting(key:"height",label:"Height",help:"Lower is more dramatic. Higher makes landings easier to judge.",control:.slider(-0.4,0.8,0.1){String(format:"%.1f m",0.87+$0)},initial:0),
            Setting(key:"shake",label:"Landing shake",help:"A short knock through the camera when the wheels hit.",control:.slider(0,1,0.1,pct),initial:0.5)]),
        Page(name:"Controls",demo:.pad,items:[
            Setting(key:"pop",label:"Pop sensitivity",help:"Higher needs a shorter flick to pop. The yellow line shows how far.",control:.slider(-4,4,1,step),initial:0),
            Setting(key:"flick",label:"Flick sensitivity",help:"Higher needs a shorter sideways flick to flip or spin the board.",control:.slider(-4,4,1,step),initial:0),
            Setting(key:"force",label:"Pressure controls",help:"Press into turns and pops. Hold a hard turn at speed to slide. Toggle with 9.",control:.toggle,initial:1),
            Setting(key:"sfx",label:"Skate sounds",help:"Wheel noise, grinds and impacts. Press 0 to mute or restore.",control:.slider(0,1,0.1,pct),initial:0.6),
            Setting(key:"steer",label:"Steering sensitivity",help:"How quickly the board turns when you shift your fingers.",control:.slider(0.5,1.5,0.1,pct),initial:1)]),
        Page(name:"Trackpad",demo:.pad,items:[
            Setting(key:"calibrate",label:"Resting position",help:"Rest two fingers the way you would stand on a board, then hold still.",control:.action("Set"),initial:0),
            Setting(key:"swap",label:"Nose finger",help:"The nose finger points up the street. Swap it if tricks come out backwards.",control:.choice(["Upper finger","Lower finger"]),initial:0),
            Setting(key:"hand",label:"Hand",help:"Moves the trackpad view to the side your hand does not cover.",control:.choice(["Right","Left"]),initial:0),
            Setting(key:"padview",label:"Trackpad view",help:"Shows what the game reads from your fingers. Press D during play.",control:.toggle,initial:1)]),
        Page(name:"Gameplay",demo:.world,items:[
            Setting(key:"expert",label:"Difficulty",help:"Assisted helps catch the board. Expert rolls faster and you catch it yourself.",control:.choice(["Assisted","Expert"]),initial:0),
            Setting(key:"slow",label:"Slow practice",help:"Runs Skate School at 55% speed. Your flick still has to be quick.",control:.toggle,initial:1),
            Setting(key:"countdown",label:"Start countdown",help:"Counts 3, 2, 1 before Score Attack and Time Trial. Off starts the clock when you roll.",control:.toggle,initial:1),
            Setting(key:"units",label:"Speed",help:"Shown in the lower left while riding.",control:.toggle,initial:1)]),
        Page(name:"HUD",demo:.hud,items:[
            Setting(key:"hud",label:"Layout",help:"Arcade shows score and combos. Realistic drops the points. Minimal shows only what you must react to.",control:.choice(["Arcade","Realistic","Minimal"]),initial:0),
            Setting(key:"hudscale",label:"HUD size",help:"Scales everything on screen during play.",control:.slider(0.8,1.4,0.1,pct),initial:1),
            Setting(key:"padscale",label:"Trackpad view size",help:"Make it larger while learning, smaller once your fingers know the way.",control:.slider(0.7,1.5,0.1,pct),initial:1),
            Setting(key:"outline",label:"Outline weight",help:"A heavier edge separates the HUD from bright ground.",control:.slider(0.6,1.6,0.2,pct),initial:1),
            Setting(key:"minimap",label:"Map",help:"Rotating keeps the way you're rolling at the top. Fixed keeps north at the top. Free-roam parks only.",control:.choice(["Rotating","Fixed","Off"]),initial:0),
            Setting(key:"mapwhole",label:"Map range",help:"Nearby is larger and easier to read at speed. Whole park shows every obstacle.",control:.choice(["Nearby","Whole park"]),initial:0),
            Setting(key:"wheelhint",label:"Wheel hints",help:"The map pulses pink when a hidden wheel is close. Off if you'd rather hunt.",control:.toggle,initial:1)]),
        Page(name:"Feedback",demo:.hud,items:[
            Setting(key:"adapt",label:"Follow the trick",help:"Hides speed, map and flow while they can't help with what the board is doing. Off keeps everything up.",control:.toggle,initial:1),
            Setting(key:"coach",label:"Coaching",help:"After a miss, says whether the game read your fingers, what went wrong and what to change.",control:.choice(["Always","School only","Off"]),initial:0),
            Setting(key:"fbRail",label:"Rail guide",help:"As you near a rail: whether you're lined up, when to pop, and which trick you'll lock into.",control:.toggle,initial:1),
            Setting(key:"fbArc",label:"Flight arc",help:"Your height through a jump, when to flick and when to catch.",control:.toggle,initial:1),
            Setting(key:"fbCalls",label:"Trick names",help:"Spells each trick across the view as you do it.",control:.toggle,initial:1),
            Setting(key:"fbGrades",label:"Landing results",help:"Clean or rough, points earned and points banked.",control:.toggle,initial:1),
            Setting(key:"fbPush",label:"Push feedback",help:"Speed gained by a third-finger push, or why it didn't count.",control:.toggle,initial:1),
            Setting(key:"fbStickers",label:"Stickers",help:"New tricks, hidden wheels, finished challenges and level ups.",control:.toggle,initial:1)]),
        Page(name:"Haptics",demo:.none,items:[
            Setting(key:"haptics",label:"Trackpad haptics",help:"The master switch for every tap below. Press H during play.",control:.toggle,initial:1),
            Setting(key:"hapPop",label:"Pops and flicks",help:"Leaving the ground, and each flip or spin you start.",control:.toggle,initial:1),
            Setting(key:"hapCatch",label:"Catches",help:"The moment your feet stop the board turning.",control:.toggle,initial:1),
            Setting(key:"hapLand",label:"Landings",help:"Wheels down. A rough landing taps differently from a clean one.",control:.toggle,initial:1),
            Setting(key:"hapRail",label:"Rails and balance",help:"One tap when it's time to pop, then the grind itself.",control:.toggle,initial:1),
            Setting(key:"hapBail",label:"Bails",help:"Three uneven knocks when you come off.",control:.toggle,initial:1),
            Setting(key:"hapGround",label:"Ground texture",help:"Seams, boards and pavers as they pass under the wheels.",control:.toggle,initial:1),
            Setting(key:"hapMenu",label:"Menus and countdown",help:"A tap as you move through menus, and on 3, 2, 1.",control:.toggle,initial:1)]),
        Page(name:"Board",demo:.world,items:[
            Setting(key:"deck",label:"Deck print",help:"Choose the grip stripes and underside artwork. All decks ride the same.",control:.choice(["Tideworks","Lagoon","Orchid"]),initial:0),
            Setting(key:"wheels",label:"Wheels",help:"Change the colour of all four wheels.",control:.choice(["Cream","Orange","Ice blue","Black"]),initial:0),
            Setting(key:"trucks",label:"Trucks",help:"Choose the metal finish under your board.",control:.choice(["Silver","Gold","Graphite"]),initial:0)]),
        Page(name:"Maps",demo:.world,items:[
            Setting(key:"parkMap",label:"Park map",help:"Same course, different place.",control:.choice(["The Slipway","Cold Store","Ninth & Canal"]),initial:0),
            Setting(key:"streetMap",label:"Street map",help:"Same ledges, different place.",control:.choice(["Tideworks Quay","Ninth & Canal"]),initial:0)]),
        Page(name:"Access",demo:.hud,items:[
            Setting(key:"calm",label:"Reduce motion",help:"No flips, sparks or overshoot in the interface. The skating is unchanged.",control:.toggle,initial:0),
            Setting(key:"focusbars",label:"Focus bars",help:"Dark bars at the top and bottom while time is slowed.",control:.toggle,initial:1),
            Setting(key:"bold",label:"High contrast HUD",help:"Doubles the outline around everything on the HUD.",control:.toggle,initial:0)])
    ]
}
