import Cocoa
import SceneKit

// Keep SceneKit's render thread independent of the HUD and memory queries.
final class Performance: NSObject, SCNSceneRendererDelegate {
    let panel=CALayer()
    private let title=CATextLayer(),detail=CATextLayer()
    private let lock=NSLock()
    private var start=0.0,last=0.0,render=0.0
    private var periods=[Double]()
    private var epoch=CACurrentMediaTime(),cpu=clock(),work=0.0,ticks=0
    override init(){
        super.init()
        panel.backgroundColor=NSColor(calibratedWhite:0.035,alpha:0.84).cgColor
        panel.cornerRadius=9
        panel.bounds=CGRect(x:0,y:0,width:242,height:94)
        panel.anchorPoint=CGPoint(x:1,y:1)
        for line in [title,detail] {
            let big=line===title
            line.font=NSFont.monospacedSystemFont(ofSize:big ? 14:12,weight:big ? .bold:.medium)
            line.fontSize=big ? 14:12
            line.foregroundColor=big ? NSColor.systemYellow.cgColor:NSColor.white.cgColor
            line.frame=CGRect(x:12,y:big ? 62:6,width:220,height:big ? 22:54)
            line.contentsScale=2
            panel.addSublayer(line)
        }
        title.string="SLIP   /   SAMPLING"
    }
    private var displayPeriods=[Double](),priorTick=0.0,starts=[Double](),lastStart=0.0,renderCount=0
    func renderer(_ renderer:SCNSceneRenderer,updateAtTime time:TimeInterval){
        lock.lock();defer{lock.unlock()}
        let now=ProcessInfo.processInfo.systemUptime
        if lastStart>0 && now>lastStart && starts.count<512 {starts.append((now-lastStart)*1000)}
        lastStart=now
    }
    func renderer(_ renderer:SCNSceneRenderer,willRenderScene scene:SCNScene,atTime time:TimeInterval){
        lock.lock();start=ProcessInfo.processInfo.systemUptime;lock.unlock()
    }
    func renderer(_ renderer:SCNSceneRenderer,didRenderScene scene:SCNScene,atTime time:TimeInterval){
        let t=ProcessInfo.processInfo.systemUptime
        lock.lock();defer{lock.unlock()}
        if last>0 && t>last && periods.count<512 {
            periods.append((t-last)*1000)
            let begin=start>last ? start:lastStart
            if begin>last && t>=begin {render+=(t-begin)*1000;renderCount+=1}
        }
        last=t
    }
    private func memory()->String {
        var info=task_vm_info_data_t()
        var count=mach_msg_type_number_t(MemoryLayout.size(ofValue:info)/4)
        let capacity=Int(count)
        let result=withUnsafeMutablePointer(to:&info){p in
            p.withMemoryRebound(to:integer_t.self,capacity:capacity){
                task_info(mach_task_self_,task_flavor_t(TASK_VM_INFO),$0,&count)
            }
        }
        return result==KERN_SUCCESS ? String(format:"%.0f MiB",Double(info.phys_footprint)/1048576):"n/a"
    }
    func refresh(_ shell:Shell,_ update:Double){
        let now=CACurrentMediaTime(),dt=now-epoch
        if priorTick>0 {displayPeriods.append((now-priorTick)*1000)}
        priorTick=now
        work+=update*1000;ticks+=1
        guard dt>=0.5 else{return}
        lock.lock()
        let fallback=periods.isEmpty && starts.isEmpty
        let values = fallback ? displayPeriods:(periods.isEmpty ? starts:periods)
        let timing=renderCount>0 ? String(format:"Render %4.1f ms",render/Double(renderCount)):(fallback ? "Display link":"SceneKit")
        renderCount=0;starts=[];displayPeriods=[]
        periods=[];render=0
        lock.unlock()
        let stamp=clock(),usage=100*Double(stamp-cpu)/Double(CLOCKS_PER_SEC)/dt
        let avg=work/Double(ticks)
        epoch=now;cpu=stamp;work=0;ticks=0
        guard !panel.isHidden else{return}
        let map=shell.hud.map
        var right=shell.view.bounds.width-18
        if shell.mode == .play && !map.root.isHidden {
            right=min(right,map.root.convert(CGPoint(x:-map.size/2,y:0),to:shell.view.layer).x-12)
        }
        CATransaction.begin();CATransaction.setDisableActions(true)
        panel.position=CGPoint(x:right,y:shell.view.bounds.height-38)
        if values.isEmpty {
            title.string="WAITING FOR FRAMES";detail.string=""
        } else {
            let n=Double(values.count),mean=values.reduce(0,+)/n
            let p95=values.sorted()[Int(ceil(0.95*n))-1]
            title.string=String(format:fallback ? "%3.0f Hz    %5.1f ms":"%3.0f FPS   %5.1f ms",1000/mean,mean)
            detail.string=String(format:"%@  P95 %4.1f ms\nUpdate %5.1f ms   CPU %3.0f%%\nSLIP %@  ·  ` hide",timing,p95,avg,usage,memory())
        }
        CATransaction.commit()
    }
}
