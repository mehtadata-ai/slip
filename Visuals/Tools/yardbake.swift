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
 for(uint i=0;i<n;i++){for(int w=-1;w<=1;w++){float3 q=L[i].p.xyz+float3(0,0,w*period);float3 d=q-p;float d2=dot(d,d);if(d2>2000) continue;float wn=1-d2*d2/4e6;wn*=wn;
  float nl=dot(N,d)*rsqrt(d2);if(nl<=0) continue;float k=nl/(d2+0.12)*wn;float g=k*max(L[i].c.x,max(L[i].c.y,L[i].c.z));if(g<=1e-6) continue;W+=g;if(r.n()*W<g){pick=q;pw=g;pc=L[i].c.rgb*k;}}}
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
   if(u.lamps>0){float3 b2=lamp(as,L,u.lamps,u.period,p,n,r);float mb=max(b2.r,max(b2.g,b2.b));E+=T*b2*min(1.0,1.2/max(mb,1e-4));}   // bounced lamp light is capped, which removes sparkle
  }}
 float3 e=E/u.spp;out[q]+=float4(select(e,float3(0),isnan(e)),sv/u.spp);}
"""
struct U{var sun:V3,key:V3,gate:V3,rot:Float,spp:UInt32,seed:UInt32,lamps:UInt32,base:UInt32,period:Float,reach:Float,direct:UInt32}
let dev=Assets.device,queue=Assets.queue
let passes=CommandLine.arguments.count>1 ? Int(CommandLine.arguments[1])!:4
guard Assets.ready else{fatalError("no assets")}
// yardbake <samples x32> <location 0-3>
let yard=Yard(Venue(rawValue:CommandLine.arguments.count>2 ? Int(CommandLine.arguments[2])!:1)!),place=yard.venue,period:Float=4000
let meshes=yard.meshes
var P=[Float](),N=[Float](),V=[Float](),I=[UInt32](),M=[UInt32](),A=[SIMD4<Float>]()
var ids=[String:UInt32]()
func matID(_ k:String,_ a:V3)->UInt32{if let i=ids[k]{return i};let i=UInt32(A.count);A.append(SIMD4(a,1));ids[k]=i;return i}
func push(_ a:inout [Float],_ v:V3){a.append(v.x);a.append(v.y);a.append(v.z)}
let all=meshes.flatMap{$0.lamps}
func solid(_ m:Mesh){for k in m.keys{
    let g=m.m[k]!,id=matID(k,Mesh.mats[k]!.albedo)
    for t in stride(from:0,to:g.i.count,by:3){
        var a=g.p[Int(g.i[t])],b=g.p[Int(g.i[t+1])],e=g.p[Int(g.i[t+2])]
        if k=="leaf"{let q=(a+b+e)/3;a=q+(a-q)*0.6;b=q+(b-q)*0.6;e=q+(e-q)*0.6}
        let o=UInt32(V.count/3);push(&V,a);push(&V,b);push(&V,e);I += [o,o+1,o+2];M.append(id)}
}}
for m in meshes{for k in m.keys{let g=m.m[k]!;for v in g.p{push(&P,v)};for n in g.n{push(&N,normalize(n))}};solid(m)}
let vertCount=P.count/3
do{ // floor and harbour, for bounce light
    Mesh.mats["ground"]=Mat(id:"ground",albedo:yard.plan.albedo);Mesh.mats["water"]=Mat(id:"water",albedo:V3(0.03,0.05,0.06))
    let g=Mesh();g.ring("ground",[V2(0.001,0),V2(33.2,0)],0,360,step:3,cell:40);if place.water{g.ring("water",[V2(33.4,-1.5),V2(1300,-1.5)],place == .slipway ? 209:187,place == .slipway ? 351:379,step:60,cell:2000)};solid(g)
}
let texels=(0..<Yard.lightSize*Yard.lightSize).filter{length(Yard.texel($0))<33.4}
for i in texels{let q=Yard.texel(i),r=length(q),c=r>33.1 ? q*33.1/r:q;push(&P,V3(c.x,0,c.y));push(&N,V3(0,1,0))}
print("vertices",vertCount,"triangles",M.count,"lamps",all.count,"floor texels",texels.count)
func buf<T>(_ a:[T])->MTLBuffer{a.withUnsafeBytes{dev.makeBuffer(bytes:$0.baseAddress!,length:max(16,$0.count),options:.storageModeShared)!}}
let bP=buf(P),bN=buf(N),bV=buf(V),bA=buf(A)
func build(_ d:MTLAccelerationStructureDescriptor)->MTLAccelerationStructure{
    let s=dev.accelerationStructureSizes(descriptor:d),a=dev.makeAccelerationStructure(size:s.accelerationStructureSize)!
    let sc=dev.makeBuffer(length:s.buildScratchBufferSize,options:.storageModePrivate)!,c=queue.makeCommandBuffer()!,e=c.makeAccelerationStructureCommandEncoder()!
    e.build(accelerationStructure:a,descriptor:d,scratchBuffer:sc,scratchBufferOffset:0);e.endEncoding();c.commit();c.waitUntilCompleted();return a
}
func scene()->(MTLAccelerationStructure,MTLAccelerationStructure,MTLBuffer,MTLBuffer){
    let bi=buf(I),bm=buf(M),geo=MTLAccelerationStructureTriangleGeometryDescriptor()
    geo.vertexBuffer=bV;geo.vertexStride=12;geo.indexBuffer=bi;geo.indexType = .uint32;geo.triangleCount=M.count;geo.opaque=true
    let pd=MTLPrimitiveAccelerationStructureDescriptor();pd.geometryDescriptors=[geo];let blas=build(pd)
    var d=MTLAccelerationStructureInstanceDescriptor();d.mask=0xFF;d.options = .opaque;d.accelerationStructureIndex=0
    d.transformationMatrix=MTLPackedFloat4x3(columns:(MTLPackedFloat3Make(1,0,0),MTLPackedFloat3Make(0,1,0),MTLPackedFloat3Make(0,0,1),MTLPackedFloat3Make(0,0,0)))
    let id=MTLInstanceAccelerationStructureDescriptor();id.instancedAccelerationStructures=[blas];id.instanceCount=1;id.instanceDescriptorBuffer=buf([d]);return(build(id),blas,bi,bm)
}
let sc=scene()
let lib=try! dev.makeLibrary(source:src,options:nil),pipe=try! dev.makeComputePipelineState(function:lib.makeFunction(name:"bake")!)
try? FileManager.default.createDirectory(at:Assets.url("bake"),withIntermediateDirectories:true)
let total=P.count/3
for mood in Mood.allCases{
    let t0=Date(),look=Look.at(mood),sky=look.load(),gate=place.look(mood).sun
    let out=dev.makeBuffer(length:total*16,options:.storageModeShared)!;memset(out.contents(),0,total*16)
    let on=all.filter{let c=$0.c[mood.rawValue];return max(c.x,max(c.y,c.z))>0}
    var L=[SIMD4<Float>]();for l in on{L.append(SIMD4(l.p,l.r));L.append(SIMD4(l.c[mood.rawValue],0))}
    let bL=buf(L.isEmpty ? [SIMD4<Float>.zero]:L)
    var tries=0
    for s in 0..<passes{
        var base=0
        while base<total{
            let n=min(16384,total-base)
            var u=U(sun:look.sun,key:look.key,gate:gate,rot:sky.rot,spp:32,seed:UInt32(s+1),lamps:UInt32(on.count),base:UInt32(base),period:period,reach:place.indoor ? 6.0:400,direct:place.indoor ? 1:0)
            let c=queue.makeCommandBuffer()!,e=c.makeComputeCommandEncoder()!
            e.setComputePipelineState(pipe);e.setBytes(&u,length:MemoryLayout<U>.stride,index:0)
            for (i,b) in [bP,bN,out,bV,sc.2,sc.3,bA,bL].enumerated(){e.setBuffer(b,offset:0,index:i+1)}
            e.setAccelerationStructure(sc.0,bufferIndex:9);e.useResource(sc.1,usage:.read);e.setTexture(sky.tex,index:0)
            e.dispatchThreads(MTLSize(width:n,height:1,depth:1),threadsPerThreadgroup:MTLSize(width:64,height:1,depth:1));e.endEncoding();c.commit();c.waitUntilCompleted()
            if let x=c.error{tries+=1;if tries>200{fatalError("\(x)")};usleep(200000);continue}   // the system pauses long jobs while other apps draw
            base+=n
        }
    }
    let r=UnsafeBufferPointer(start:out.contents().bindMemory(to:SIMD4<Float>.self,capacity:total),count:total),k=1/Float(passes)
    var h=[Float16]();h.reserveCapacity((vertCount+Yard.lightSize*Yard.lightSize)*4)
    for i in 0..<vertCount{let v=r[i]*k;h += [Float16(v.x),Float16(v.y),Float16(v.z),Float16(v.w)]}
    // A light 3x3 filter clears leftover noise without softening shadow edges much.
    let W=Yard.lightSize;var img=[SIMD4<Float>](repeating:SIMD4(0,0,0,-1),count:W*W);for (j,i) in texels.enumerated(){img[i]=r[vertCount+j]*k}
    var fin=[Float16](repeating:0,count:W*W*4)
    fin.withUnsafeMutableBufferPointer{f in let f=f;img.withUnsafeBufferPointer{img in DispatchQueue.concurrentPerform(iterations:W){y in for x in 0..<W where img[y*W+x].w>=0{
        var a=SIMD4<Float>.zero,w:Float=0
        for j in -1...1{for i in -1...1{let X=x+i,Y=y+j;guard X>=0,Y>=0,X<W,Y<W else{continue};let q=img[Y*W+X];guard q.w>=0 else{continue};let g:Float=(i==0 ? 2:1)*(j==0 ? 2:1);a+=q*g;w+=g}}
        a/=w;let o=(y*W+x)*4;f[o]=Float16(a.x);f[o+1]=Float16(a.y);f[o+2]=Float16(a.z);f[o+3]=Float16(a.w)}}}}
    var d=Data();withUnsafeBytes(of:UInt32(vertCount) &+ Yard.stamp(yard.map)){d.append(contentsOf:$0)}
    h.withUnsafeBytes{d.append(contentsOf:$0)};fin.withUnsafeBytes{d.append(contentsOf:$0)}
    try! ((d as NSData).compressed(using:.lzfse) as Data).write(to:Assets.url(Yard.file(place,mood)))
    var avg=SIMD4<Float>.zero;for i in vertCount..<total{avg+=r[i]*k};avg/=Float(total-vertCount)
    print(mood.name,String(format:"%.1fs",Date().timeIntervalSince(t0)),"lamps",on.count,"sky mean",sky.mean,"ground mean",avg)
}
