import Foundation

/// Everything the interface remembers. Built only from real frames and events, and saved on this Mac.
final class Logbook {
    static let shared=Logbook()
    struct Trick:Codable {
        var tries=0,landed=0,clean=0,streak=0,best=0
        /// 0 none, 1 landed once, 2 three in a row, 3 ten clean.
        var mastery:Int {(landed>0 ? 1:0)+(best>=3 ? 1:0)+(clean>=10 ? 1:0)}
    }
    struct Totals:Codable {
        var seconds=0.0,metres=0.0,points=0,tries=0,landed=0,clean=0,rough=0,bails=0,unread=0,partial=0,perfect=0,pushes=0,lost=0
        var bestLine=0,longestLine=0,topSpeed=0.0,grind=0.0,manual=0.0,airtime=0.0
        var causes=[String:Int](),tricks=[String:Trick]()
        var rate:Double {tries>0 ? Double(landed)/Double(tries):0}
        var topCause:(Cause,Int)? {
            causes.max{$0.value<$1.value}.flatMap{c in Cause(rawValue:c.key).map{($0,c.value)}}
        }
    }
    struct Records:Codable {var attack=0,trial=0.0,attackRuns=0,trialRuns=0}
    /// One free-roam park. Keys are the game's own obstacle indices.
    struct Park:Codable {
        var seconds=0.0,metres=0.0,points=0,bestLine=0,longest=0,attack=0,attackRuns=0,popOuts=0
        var grind=[Int:Double](),slide=[Int:Double](),hits=Set<Int>(),marks=Set<String>()
    }
    struct News {let small:String,big:String,park:Bool}
    struct Mark {let time:Double,name:String,points:Int,cause:Cause,landed:Bool}
    struct Run {
        var marks=[Mark](),totals=Totals(),kind=RunKind.free,seen = -1.0,pending=0
    }
    private(set) var life=Totals(),records=Records(),session=Totals(),run=Run()
    private var dirty=0.0
    private var parks=[Int:Park](),rails=Set<Int>()
    // Obstacles touched in this run and in this line. Some challenges need several together.
    private var runHits=Set<Int>(),lineClears=Set<Int>(),popped=false,leaving=false
    /// Challenges finished since the HUD last asked.
    private(set) var news=[News]()
    func takeNews()->[News] {defer {news=[]};return news}
    func park(_ id:Int)->Park {parks[id] ?? Park()}
    func learned(rail i:Int){if rails.insert(i).inserted {save()}}
    func knows(rail i:Int)->Bool {rails.contains(i)}
    private let store=UserDefaults.standard
    private init(){
        func load<T:Decodable>(_ k:String,_ t:T.Type)->T? {store.data(forKey:k).flatMap{try? JSONDecoder().decode(t,from:$0)}}
        life=load("ui.life",Totals.self) ?? Totals();records=load("ui.records",Records.self) ?? Records()
        parks=load("ui.parks",[Int:Park].self) ?? [:];rails=load("ui.rails",Set<Int>.self) ?? []
    }
    func save(){
        if let d=try? JSONEncoder().encode(life) {store.set(d,forKey:"ui.life")}
        if let d=try? JSONEncoder().encode(records) {store.set(d,forKey:"ui.records")}
        if let d=try? JSONEncoder().encode(parks) {store.set(d,forKey:"ui.parks")}
        if let d=try? JSONEncoder().encode(rails) {store.set(d,forKey:"ui.rails")}
        dirty=0
    }
    func begin(_ k:RunKind){run=Run();run.kind=k;runHits=[];lineClears=[];popped=false;save()}
    private func each(_ f:(inout Totals)->Void){f(&life);f(&session);f(&run.totals)}

    /// Replays run the clock backwards, so anything at or before the furthest moment seen is ignored.
    func read(_ f:HUDFrame,_ events:[HUDEvent],_ dt:Double){
        guard f.time>run.seen else {return}
        let step=run.seen<0 ? 0:min(0.1,f.time-run.seen)
        run.seen=f.time
        let mps=f.kmh/3.6
        each{t in
            if mps>0.3 || f.phase == .air {t.seconds+=step;t.metres+=mps*step}
            if f.phase == .air {t.airtime+=step}
            t.topSpeed=max(t.topSpeed,f.kmh)
            if f.balance != nil {
                if f.phase == .grind {t.grind=max(t.grind,f.balanceMetres)} else {t.manual=max(t.manual,f.balanceMetres)}
            }
            t.longestLine=max(t.longestLine,f.chain)
        }
        for e in events {
            switch e {
            case .pop(let perfect):if perfect {each{$0.perfect+=1}}
            case .push:each{$0.pushes+=1}
            case .banked(let n):each{$0.points+=n;$0.bestLine=max($0.bestLine,n)}
            case .railDone(let r):leaving=r.out && r.metres>=1
            case .verdict(let a):
                if leaving,a.read,a.name != BalanceMove.grind.rawValue,a.name != BalanceMove.slide.rawValue {
                    leaving=false
                    each{t in
                        var q=t.tricks["POP OUT"] ?? Trick();q.tries+=1
                        if a.landed {q.landed+=1;q.streak+=1;q.best=max(q.best,q.streak);if a.kind != .rough {q.clean+=1}} else {q.streak=0}
                        t.tricks["POP OUT"]=q
                    }
                }
                verdict(a,f)
            default:break
            }
        }
        if let m=f.map {roam(m.arena.id,f,events,step,mps*step)}
        if f.pending>0 {run.pending=f.pending}
        dirty+=dt;if dirty>8 {save()}
    }
    private func roam(_ id:Int,_ f:HUDFrame,_ events:[HUDEvent],_ dt:Double,_ metres:Double){
        var p=park(id)
        if f.phase != .idle {p.seconds+=dt;p.metres+=metres}
        p.longest=max(p.longest,f.chain)
        if events.isEmpty {parks[id]=p;return}
        let before=Set(Parks.jobs(id).filter{$0.done}.map{$0.id}),share=Parks.tally(id).share
        for e in events {
            switch e {
            case .railOn(_,let i) where i>=0:p.hits.insert(i);runHits.insert(i)
            case .feature(let i):p.hits.insert(i);runHits.insert(i)
            case .cleared(let i):p.hits.insert(i);runHits.insert(i);lineClears.insert(i)
            case .railDone(let r) where r.index>=0:
                if r.move == .slide {p.slide[r.index]=max(p.slide[r.index] ?? 0,r.metres)} else {p.grind[r.index]=max(p.grind[r.index] ?? 0,r.metres)}
                popped=r.out && r.metres>=1
            case .verdict(let a) where a.name != BalanceMove.grind.rawValue && a.name != BalanceMove.slide.rawValue && a.read:
                if popped && a.landed {p.popOuts+=1}
                popped=false
                if !a.landed {lineClears=[]}
            case .bail:lineClears=[]
            case .banked(let n):p.points+=n;p.bestLine=max(p.bestLine,n);lineClears=[]
            default:break
            }
        }
        func all(_ k:String,_ need:Set<Int>,_ have:Set<Int>){if need.isSubset(of:have) {p.marks.insert(k)}}
        switch id {
        case 0:all("double",[2,3],lineClears)
        case 1:all("launch",[0,2,6],runHits)
        case 2:all("pair",[0,1],runHits)
        default:all("cross",[2,5],runHits);all("kerb",[0,4,8],runHits)
        }
        parks[id]=p
        for j in Parks.jobs(id) where j.done && !before.contains(j.id) {news.append(News(small:"Challenge done",big:j.title,park:false))}
        if share<1 && Parks.tally(id).share>=1 {news.append(News(small:"Everything found and ridden",big:Parks.names[id].uppercased(),park:true))}
    }
    /// A park keeps its own Score Attack record beside the overall one.
    func attack(_ score:Int,park id:Int)->(old:Int,record:Bool) {
        var p=park(id);let old=p.attack
        p.attack=max(old,score);p.attackRuns+=1;parks[id]=p;save()
        return (old,score>old && score>0)
    }
    private func verdict(_ a:Attempt,_ f:HUDFrame){
        if a.kind == .unread {each{$0.unread+=1;$0.causes[a.cause.rawValue,default:0]+=1};return}
        let dropped=run.pending       // read before `each` takes hold of the run
        // Coasting off a ramp isn't a trick, and hitting a barrier while rolling isn't an attempt.
        if a.name=="AIR" && a.landed {return}
        if a.name=="Rolling" || a.name=="AIR" {
            each{$0.bails+=1;$0.lost+=dropped;$0.causes[a.cause.rawValue,default:0]+=1};run.pending=0
            run.marks.append(Mark(time:f.clock,name:a.name,points:0,cause:a.cause,landed:false));return
        }
        let key=a.name.replacingOccurrences(of:"LATE ",with:"")
        each{t in
            t.tries+=1
            if a.cause != .none {t.causes[a.cause.rawValue,default:0]+=1}
            var q=t.tricks[key] ?? Trick();q.tries+=1
            if a.landed {
                t.landed+=1;q.landed+=1;q.streak+=1;q.best=max(q.best,q.streak)
                if a.kind == .rough {t.rough+=1} else {t.clean+=1;q.clean+=1}
                if a.kind == .partial {t.partial+=1}
            } else {t.bails+=1;q.streak=0;t.lost+=dropped}
            t.tricks[key]=q
        }
        if !a.landed {run.pending=0}
        run.marks.append(Mark(time:f.clock,name:a.name,points:a.points,cause:a.cause,landed:a.landed))
    }
    /// Returns the previous best and whether this run beat it.
    func attack(_ score:Int,known:Int)->(old:Int,record:Bool) {
        // The game stores its own best and passes it in after updating it.
        let old=max(records.attack,known>score ? known:0)
        records.attack=max(records.attack,score,known);records.attackRuns+=1;save()
        return (old,score>old && score>0)
    }
    func trial(_ time:Double)->(old:Double,record:Bool) {
        let old=records.trial
        if old==0 || time<old {records.trial=time}
        records.trialRuns+=1;save()
        return (old,old==0 || time<old)
    }
    func trick(_ name:String)->Trick {life.tricks[name] ?? Trick()}

    // MARK: Level
    /// `career` is the game's own lifetime total. Use whichever is larger so old play still counts.
    var points:Int {max(life.points,store.integer(forKey:"career"))}
    /// The game awards a level every 9,000 points. Keep the same rule here.
    static func need(_ level:Int)->Int {9000*(level-1)}
    var level:HUDFrame.Level {
        var n=1;while points>=Logbook.need(n+1) {n+=1}
        let a=Logbook.need(n),b=Logbook.need(n+1)
        return HUDFrame.Level(number:n,progress:Double(points-a)/Double(b-a),gained:b-points)
    }

    // MARK: Goals
    struct Goal {let id:String,title:String,line:String,have:Double,want:Double;var done:Bool {have>=want}}
    var goals:[Goal] {
        let t=life,known=Double(Lesson.list.filter{trick($0.title).landed>0}.count)
        let solid=Double(Lesson.list.filter{trick($0.title).mastery>=2}.count)
        func g(_ i:String,_ a:String,_ b:String,_ h:Double,_ w:Double)->Goal {Goal(id:i,title:a,line:b,have:h,want:w)}
        return [
            g("first","FIRST WHEELS","Land any trick",Double(t.landed),1),
            g("five","FIVE DOWN","Land 5 different tricks",known,5),
            g("line","LINKED UP","Land 5 tricks in one line",Double(t.longestLine),5),
            g("clean","TIDY FEET","Land 50 tricks clean",Double(t.clean),50),
            g("perfect","SWEET SPOT","Hit 10 perfect pops",Double(t.perfect),10),
            g("solid","ON DEMAND","Land 4 tricks three times in a row",solid,4),
            g("grind","WAXED","Grind 8 metres in one go",t.grind,8),
            g("manual","TIGHTROPE","Hold a manual for 12 metres",t.manual,12),
            g("fast","PUSHING IT","Reach 40 km/h",t.topSpeed,40),
            g("bank","BIG BANK","Bank 3,000 points in one line",Double(t.bestLine),3000),
            g("attack","MINUTE MADE","Score 8,000 in Score Attack",Double(records.attack),8000),
            g("all","THE WHOLE BOOK","Land all 18 tricks",known,18),
            g("rails","LOCKED ON","Finish the three rail lessons",Double(rails.count),3),
            g("wheels","LOST AND FOUND","Find all 12 hidden wheels",Double((0..<4).reduce(0){$0+Parks.wheels($1).count}),12)
        ]
    }
}

func grouped(_ n:Int)->String {
    let s=String(abs(n));var out=""
    for (i,c) in s.enumerated() {if i>0 && (s.count-i)%3==0 {out+=","};out.append(c)}
    return (n<0 ? "-":"")+out
}
func clockText(_ s:Double)->String {
    let n=Int(s);return n<60 ? "\(n) s":n<3600 ? "\(n/60) min":"\(n/3600) h \(n/60%60) min"
}
