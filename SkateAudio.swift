import AudioToolbox
import Foundation

// Queue callbacks run on the same serial queue as the simulation.
final class SkateAudio {
    private var queue:AudioQueueRef?
    private var failed=false,prev:Ride?
    private let clips=(0..<10).map(SkateAudio.samples)
    private var phase=0.0,rate=1.0
    private var gains=[Float](repeating:0,count:5)
    private var surface=0,volume:Float=0
    private var hits=[(id:Int,index:Int,gain:Float)]()
    static func samples(_ id:Int)->[Float] {
        let texture=id<5
        let count=texture ? 44100:15435
        var seed=UInt32(id+31),low=0.0,last=0.0
        var out=[Float]()
        out.reserveCapacity(count)
        for i in 0..<count {
            seed=1664525 &* seed &+ 1013904223
            let n=Double(seed)/2147483648-1,t=Double(i)/44100
            low+=([0.11,0.065,0.16,0.49,0.32,0.2,0.3,0.07,0.26,0.08][id])*(n-low)
            let edge=n-last
            last=n
            var v=0.0
            if texture {
                let pulse=exp(-95*(t.truncatingRemainder(dividingBy:id==2 ? 0.125:0.25)))
                v=low*(0.65+0.18*sin(t*2*Double.pi*33))
                if id==1 || id==2 {v+=pulse*(low+0.2*sin(t*883))}
                if id==3 {v+=0.13*edge+0.08*sin(7560*t+low)}
                if id==4 {v+=0.19*edge+0.09*sin(4910*t+sin(132*t))}
            } else {
                let f=[0.0,0,0,0,0,295,510,103,149,78][id]
                let hit=exp(-t*(id==9 ? 13:32))
                v=hit*(0.52*sin(6.283*t*f)+low)+0.35*edge*exp(-t*140)
                if id==9 || id==7 {
                    let delay=id==9 ? 0.13:0.038
                    if t>delay {v+=exp(-(t-delay)*31)*(0.38*sin(917*(t-delay))+n*0.43)}
                }
            }
            let fade=min(1,Double(min(i,count-1-i))/(texture ? 64:8))
            out.append(Float(tanh(v)*fade))
        }
        return out
    }

    func mix(_ out:UnsafeMutableBufferPointer<Float>){
        for i in out.indices {
            var sample:Float=0
            let j=Int(phase),frac=Float(phase-Double(j))
            for k in 0..<5 {
                gains[k]+=((surface==k ? volume:0)-gains[k])*0.008
                if gains[k]>0.00001 {
                    let x=clips[k][j],y=clips[k][(j+1)%44100]
                    sample+=gains[k]*(x+frac*(y-x))
                }
            }
            phase+=rate
            if phase>=44100 {phase-=44100}
            for k in hits.indices {
                let hit=hits[k]
                if hit.index<clips[hit.id].count {
                    sample+=clips[hit.id][hit.index]*hit.gain
                    hits[k].index+=1
                }
            }
            out[i]=tanh(sample)
        }
        hits.removeAll{$0.index>=clips[$0.id].count}
    }
    private func fill(_ q:AudioQueueRef,_ b:AudioQueueBufferRef){
        guard queue==q else{return}
        let data=b.pointee.mAudioData.assumingMemoryBound(to:Float.self)
        mix(UnsafeMutableBufferPointer(start:data,count:1024))
        b.pointee.mAudioDataByteSize=4096
        AudioQueueEnqueueBuffer(q,b,0,nil)
    }
    private func start(){
        var f=AudioStreamBasicDescription(mSampleRate:44100,mFormatID:kAudioFormatLinearPCM,mFormatFlags:kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,mBytesPerPacket:4,mFramesPerPacket:1,mBytesPerFrame:4,mChannelsPerFrame:1,mBitsPerChannel:32,mReserved:0)
        var result:AudioQueueRef?
        let err=AudioQueueNewOutputWithDispatchQueue(&result,&f,0,.main){[weak self] q,b in self?.fill(q,b)}
        guard err==0,let q=result else{failed=true;return}
        queue=q
        for _ in 0..<3 {
            var b:AudioQueueBufferRef?
            guard AudioQueueAllocateBuffer(q,4096,&b)==0,let buffer=b else {failed=true;stop();return}
            fill(q,buffer)
        }
        if AudioQueueStart(q,nil) != 0 {failed=true;stop()}
    }
    // Disposal can wait for pending buffer callbacks on the main queue.
    // Detach first so those callbacks exit without touching the new mix.
    private static let cleanup=DispatchQueue(label:"studio.jmv.Slip.audio.cleanup")
    private struct RetiredQueue: @unchecked Sendable {
        let handle:AudioQueueRef
        func dispose(){AudioQueueDispose(handle,true)}
    }
    func stop(){
        if let q=queue {
            queue=nil
            let retired=RetiredQueue(handle:q)
            Self.cleanup.async {retired.dispose()}
        }
        if prev != nil {prev=nil;hits.removeAll();gains=Array(repeating:0,count:5);volume=0}
    }
    func play(_ a:Ride,_ volume:Double){
        guard volume>0,a.started,!a.finished,!failed else {stop();return}
        events(a,volume)
        if queue==nil {start()}
    }
    func events(_ a:Ride,_ volume:Double){
        surface=a.load.sliding ? 4:a.terrain.rawValue
        rate=min(1.75,0.56+a.speed*0.069)
        self.volume=a.air==0 && a.recovery<=0 ? Float(volume*min(1,a.speed/8)*(surface>=3 ? 0.29:0.38)):0
        defer {prev=a}
        guard let p=prev else{return}
        func hit(_ i:Int,_ gain:Double){
            if hits.count>=8 {hits.removeFirst()}
            hits.append((i,0,Float(gain*volume)))
        }
        if a.recovery>0 && p.recovery<=0 {hit(9,0.8)}
        else if a.balance.locked && !p.balance.locked {hit(6,0.56)}
        else if a.air>0 && p.air==0 {hit(5,a.rampAir ? 0.2:a.flight.initial/6)}
        else if a.air==0 && p.air>0 {hit(7,a.load.cushioned ? 0.28:a.landing == .rough ? 0.78:0.52)}
        else if a.flight.caught && !p.flight.caught {hit(6,0.3)}
        else if a.kicks>p.kicks || (a.incline != 0 && p.incline==0) {hit(8,0.32)}
    }
}
