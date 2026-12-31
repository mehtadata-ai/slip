import Foundation
import Metal
import simd
// Offline path tracer: Metal ray queries, cosine-weighted hemisphere, three bounces, next-event estimation to sun and lamps.
let src="""
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal;using namespace raytracing;
struct U{float3 sun;float3 key;float3 gate;float rot;uint spp;uint seed;uint lamps;uint base;float period;float reach;uint direct;};
struct Lp{float4 p;float4 c;};
struct Rn{uint s;float n(){s^=s<<13;s^=s>>17;s^=s<<5;return float(s>>8)*(1.0/16777216.0);}};
static uint hs(uint a){a=(a^61)^(a>>16);a*=9;a^=a>>4;a*=0x27d4eb2d;return a^(a>>15);}
static float3 sky(texture2d<float> t,float3 d,float rot){constexpr sampler s(filter::linear,mip_filter::linear,s_address::repeat,t_address::clamp_to_edge);
 float3 c=t.sample(s,float2(atan2(d.x,-d.z)/6.2831853+0.5+rot,acos(clamp(abs(d.y),0.004,1.0))/3.14159265),level(3)).rgb;return d.y<0?c*0.35:c;}
static float3 cosd(float3 n,thread Rn& r){float u=r.n(),a=r.n()*6.2831853;float z=1-2*u;float q=sqrt(max(0.0,1-z*z));return normalize(n+float3(q*cos(a),q*sin(a),z)*0.999);}
static bool clear(instance_acceleration_structure as,float3 o,float3 d,float t){intersector<triangle_data,instancing> i;i.accept_any_intersection(true);i.assume_geometry_type(geometry_type::triangle);ray r;r.origin=o;r.direction=d;r.min_distance=0.002;r.max_distance=t;return i.intersect(r,as,0xFF).type==intersection_type::none;}
static float3 lamp(instance_acceleration_structure as,constant Lp* L,uint n,float period,float3 p,float3 N,thread Rn& r){
 float W=0;float3 pick=0;float pw=0;float3 pc=0;
 for(uint i=0;i<n;i++){for(int w=-1;w<=1;w++){float3 q=L[i].p.xyz+float3(0,0,w*period);float3 d=q-p;float d2=dot(d,d);if(d2>900) continue;
  float nl=dot(N,d)*rsqrt(d2);if(nl<=0) continue;float k=nl/(d2+0.12);float g=k*max(L[i].c.x,max(L[i].c.y,L[i].c.z));if(g<=1e-6) continue;W+=g;if(r.n()*W<g){pick=q;pw=g;pc=L[i].c.rgb*k;}}}
 if(W<=0) return 0;float3 j=float3(r.n(),r.n(),r.n())-0.5;float3 d=pick+j*0.3-p;float l=length(d);
 return clear(as,p,d/l,l-0.12)?pc*(W/pw):float3(0);}
kernel void bake(uint id [[thread_position_in_grid]],constant U& u [[buffer(0)]],device const packed_float3* P [[buffer(1)]],device const packed_float3* N [[buffer(2)]],device float4* out [[buffer(3)]],
 device const packed_float3* V [[buffer(4)]],device const uint* I [[buffer(5)]],device const uint* M [[buffer(6)]],constant float4* A [[buffer(7)]],constant Lp* L [[buffer(8)]],
 instance_acceleration_structure as [[buffer(9)]],texture2d<float> env [[texture(0)]]){
 uint q=id+u.base;Rn r;r.s=hs(q*1973+u.seed*9277+1)|1;for(int k=0;k<4;k++) r.n();
 float3 n0=N[q],p0=float3(P[q])+n0*0.025;float3 E=0;float sv=0;
 intersector<triangle_data,instancing> it;it.assume_geometry_type(geometry_type::triangle);
 for(uint s=0;s<u.spp;s++){
  float3 jt=(float3(r.n(),r.n(),r.n())-0.5)*(u.direct?0.30:0.035);sv+=clear(as,p0,normalize(u.gate+jt),u.reach)?1:0;
  if(u.direct){float3 sd=normalize(u.sun+(float3(r.n(),r.n(),r.n())-0.5)*0.03);float nl0=dot(n0,sd);if(nl0>0&&clear(as,p0,sd,400)) E+=u.key*nl0;}
  if(u.lamps>0) E+=lamp(as,L,u.lamps,u.period,p0,n0,r);
  float3 T=1,p=p0,n=n0;
  for(int b=0;b<3;b++){
   ray y;y.origin=p;y.direction=cosd(n,r);y.min_distance=0.002;y.max_distance=600;
   auto h=it.intersect(y,as,0xFF);
   if(h.type==intersection_type::none){E+=T*sky(env,y.direction,u.rot);break;}
   uint t=h.primitive_id;float3 a=V[I[t*3]],bb=V[I[t*3+1]],c=V[I[t*3+2]];float3 g=normalize(cross(bb-a,c-a));if(dot(g,y.direction)>0) g=-g;
   p=y.origin+y.direction*h.distance+g*0.004;n=g;T*=A[M[t]].rgb;
   float nl=dot(n,u.sun);if(nl>0&&clear(as,p,u.sun,400)) E+=T*u.key*nl;
   if(u.lamps>0) E+=T*lamp(as,L,u.lamps,u.period,p,n,r);
  }}
 float3 e=E/u.spp;out[q]+=float4(select(e,float3(0),isnan(e)),sv/u.spp);}
"""
struct U{var sun:V3,key:V3,gate:V3,rot:Float,spp:UInt32,seed:UInt32,lamps:UInt32,base:UInt32,period:Float,reach:Float,direct:UInt32}
let dev=Assets.device,queue=Assets.queue
let passes=CommandLine.arguments.count>1 ? Int(CommandLine.arguments[1])!:4
guard Assets.ready else{fatalError("no assets")}
// bake <samples x32> <venue 0-3>. Course venues include the obstacles; downtown also stores ground light without them.
let place=Venue(rawValue:CommandLine.arguments.count>2 ? Int(CommandLine.arguments[2])!:0)!,period=place.period
let chunks=(0..<place.count).map(place.build),course=place.course ? [Course.build(place),Course.rail(place)]:[]
let meshes=chunks+course,layers=place == .downtown ? 2:1,rows=Bake.rows(place)
var P=[Float](),N=[Float](),V=[Float](),I=[UInt32](),M=[UInt32](),A=[SIMD4<Float>](),lamps=[[Lamp]]()
var ids=[String:UInt32]()
func matID(_ k:String,_ a:V3)->UInt32{if let i=ids[k]{return i};let i=UInt32(A.count);A.append(SIMD4(a,1));ids[k]=i;return i}
func push(_ a:inout [Float],_ v:V3){a.append(v.x);a.append(v.y);a.append(v.z)}
var all=[Lamp]()
for (c,m) in meshes.enumerated(){
    let off=V3(0,0,c<place.count ? -Float(c)*place.chunk:c==place.count ? 0:-Float(Park.rail))
    for l in m.lamps{var l=l;l.p+=off;all.append(l)}
    for k in m.keys{
        let g=m.m[k]!,mat=Mesh.mats[k]!,id=matID(k,mat.albedo)
        for v in g.p{push(&P,v+off)};for n in g.n{push(&N,normalize(n))}
        for t in stride(from:0,to:g.i.count,by:3){
            var a=g.p[Int(g.i[t])]+off,b=g.p[Int(g.i[t+1])]+off,e=g.p[Int(g.i[t+2])]+off
            if k=="leaf"{let q=(a+b+e)/3;a=q+(a-q)*0.6;b=q+(b-q)*0.6;e=q+(e-q)*0.6}
            let o=UInt32(V.count/3);push(&V,a);push(&V,b);push(&V,e);I += [o,o+1,o+2];M.append(id)
        }
    }
}
let vertCount=P.count/3
var open=0;do{var n=0;for m in chunks{for k in m.keys{n+=m.m[k]!.i.count/3}};open=n}
let courseEnd=M.count
do{ // ground and harbour, for bounce light
    let id=matID("ground",place == .downtown ? V3(0.08,0.08,0.085):place == .quay ? V3(0.15,0.15,0.15):V3(0.22,0.21,0.2)),wa=matID("water",V3(0.03,0.05,0.06)),far=matID("beyond",V3(0.12,0.12,0.12))
    let z0=place.chunk/2,z1=z0-period
    for (x0,x1,y,i) in [(Float(-5.05),Float(5.05),Float(0),id),(-120,place.water ? -8.3:-8.4,place.water ? -1.5:-0.03,place.water ? wa:far),(8.4,90,place == .quay ? 0.0:-0.03,place == .quay ? id:far)]{
        let o=UInt32(V.count/3);for v in [V3(x0,y,z0),V3(x1,y,z0),V3(x1,y,z1),V3(x0,y,z1)]{push(&V,v)}
        I += [o,o+1,o+2,o,o+2,o+3];M += [i,i]
    }
}
for y in 0..<rows{for x in 0..<Bake.gw{
    let px=max(-4.985,min(4.985,(Float(x)+0.5)/Float(Bake.gw)*11.2-5.6))
    var pz=(Float(y)+0.5)/Float(rows)*period;if pz>place.chunk/2{pz-=period}
    push(&P,V3(px,0.0,pz));push(&N,V3(0,1,0))
}}
print("vertices",vertCount,"triangles",M.count,"lamps",all.count)
func buf<T>(_ a:[T])->MTLBuffer{a.withUnsafeBytes{dev.makeBuffer(bytes:$0.baseAddress!,length:max(16,$0.count),options:.storageModeShared)!}}
let bP=buf(P),bN=buf(N),bV=buf(V),bA=buf(A)
func build(_ d:MTLAccelerationStructureDescriptor)->MTLAccelerationStructure{
    let s=dev.accelerationStructureSizes(descriptor:d),a=dev.makeAccelerationStructure(size:s.accelerationStructureSize)!
    let sc=dev.makeBuffer(length:s.buildScratchBufferSize,options:.storageModePrivate)!,c=queue.makeCommandBuffer()!,e=c.makeAccelerationStructureCommandEncoder()!
    e.build(accelerationStructure:a,descriptor:d,scratchBuffer:sc,scratchBufferOffset:0);e.endEncoding();c.commit();c.waitUntilCompleted();return a
}
func scene(_ keep:(Int)->Bool)->(MTLAccelerationStructure,MTLAccelerationStructure,MTLBuffer,MTLBuffer){
    var idx=[UInt32](),mat=[UInt32]();for t in 0..<M.count where keep(t){idx += I[(t*3)..<(t*3+3)];mat.append(M[t])}
    let bi=buf(idx),bm=buf(mat)
    let geo=MTLAccelerationStructureTriangleGeometryDescriptor()
    geo.vertexBuffer=bV;geo.vertexStride=12;geo.indexBuffer=bi;geo.indexType = .uint32;geo.triangleCount=mat.count;geo.opaque=true
    let pd=MTLPrimitiveAccelerationStructureDescriptor();pd.geometryDescriptors=[geo];let blas=build(pd)
    var inst=[MTLAccelerationStructureInstanceDescriptor]()
    for k in -1...1{
        var d=MTLAccelerationStructureInstanceDescriptor();d.mask=0xFF;d.options = .opaque;d.accelerationStructureIndex=0
        d.transformationMatrix=MTLPackedFloat4x3(columns:(MTLPackedFloat3Make(1,0,0),MTLPackedFloat3Make(0,1,0),MTLPackedFloat3Make(0,0,1),MTLPackedFloat3Make(0,0,Float(k)*period)));inst.append(d)
    }
    let id=MTLInstanceAccelerationStructureDescriptor();id.instancedAccelerationStructures=[blas];id.instanceCount=3;id.instanceDescriptorBuffer=buf(inst)
    return(build(id),blas,bi,bm)
}
let full=scene{_ in true},bare=layers>1 ? scene{$0<open || $0>=courseEnd}:full
let lib=try! dev.makeLibrary(source:src,options:nil),pipe=try! dev.makeComputePipelineState(function:lib.makeFunction(name:"bake")!)
try? FileManager.default.createDirectory(at:Assets.url("bake"),withIntermediateDirectories:true)
let total=P.count/3
for mood in Mood.allCases{
    let t0=Date(),look=Look.at(mood),sky=look.load(),gate=place.look(mood).sun
    let out=dev.makeBuffer(length:total*16,options:.storageModeShared)!;memset(out.contents(),0,total*16)
    let on=all.filter{let c=$0.c[mood.rawValue];return max(c.x,max(c.y,c.z))>0}
    var L=[SIMD4<Float>]();for l in on{L.append(SIMD4(l.p,l.r));L.append(SIMD4(l.c[mood.rawValue],0))}
    let bL=buf(L.isEmpty ? [SIMD4<Float>.zero]:L)
    var layersOut=[[SIMD4<Float>]]()
    let scenes=layers>1 ? [full,bare]:[full]
    for li in 0..<scenes.count{let sc=scenes[li]
    memset(out.contents(),0,total*16)
    for s in 0..<passes{
        var base=li==0 ? 0:vertCount
        while base<total{
            let n=min(65536,total-base)
            var u=U(sun:look.sun,key:look.key,gate:gate,rot:sky.rot,spp:32,seed:UInt32(s+1),lamps:UInt32(on.count),base:UInt32(base),period:period,reach:place.indoor ? 4.6:400,direct:place.indoor ? 1:0)
            let c=queue.makeCommandBuffer()!,e=c.makeComputeCommandEncoder()!
            e.setComputePipelineState(pipe);e.setBytes(&u,length:MemoryLayout<U>.stride,index:0)
            for (i,b) in [bP,bN,out,bV,sc.2,sc.3,bA,bL].enumerated(){e.setBuffer(b,offset:0,index:i+1)}
            e.setAccelerationStructure(sc.0,bufferIndex:9);e.useResource(sc.1,usage:.read);e.setTexture(sky.tex,index:0)
            e.dispatchThreads(MTLSize(width:n,height:1,depth:1),threadsPerThreadgroup:MTLSize(width:64,height:1,depth:1));e.endEncoding();c.commit();c.waitUntilCompleted()
            if let x=c.error{fatalError("\(x)")}
            base+=n
        }
    }
    layersOut.append(Array(UnsafeBufferPointer(start:out.contents().bindMemory(to:SIMD4<Float>.self,capacity:total),count:total)))
    }
    let k=1/Float(passes);var r=layersOut[0]
    var d=Data();withUnsafeBytes(of:UInt32(vertCount) &+ (place.course ? Layout.live.stamp:0)){d.append(contentsOf:$0)}
    var h=[Float16]();h.reserveCapacity(total*4)
    for i in 0..<vertCount{let v=r[i]*k;h += [Float16(v.x),Float16(v.y),Float16(v.z),Float16(v.w)]}
    // Light 3x3 filter on the ground removes leftover sampling noise without softening shadow edges much.
    let W=Bake.gw,H=rows
    for li in 0..<layers{r=layersOut[li]
    for y in 0..<H{for x in 0..<W{
        var a=SIMD4<Float>.zero,w:Float=0
        for j in -1...1{for i in -1...1{let gi:Float=i==0 ? 2:1,gj:Float=j==0 ? 2:1,g=gi*gj;let row=(y+j+H)%H,col=min(W-1,max(0,x+i));let q:SIMD4<Float>=r[vertCount+row*W+col];a+=q*g;w+=g}}
        a*=k/w;h += [Float16(a.x),Float16(a.y),Float16(a.z),Float16(a.w)]
    }}}
    r=layersOut[0]
    h.withUnsafeBytes{d.append(contentsOf:$0)}
    try! d.write(to:Assets.url("bake/"+(place == .quay ? "":place.name+"-")+mood.name+".bin"))
    var avg=SIMD4<Float>.zero;for i in vertCount..<total{avg+=r[i]*k};avg/=Float(total-vertCount)
    print(mood.name,String(format:"%.1fs",Date().timeIntervalSince(t0)),"lamps",on.count,"sky mean",sky.mean,"ground mean",avg)
}
