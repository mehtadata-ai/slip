import SceneKit
/// Metal source for every surface and the post chain. Compiled at launch, so build.sh needs no metallib step.
enum Shaders{
    static let common="""
    static inline float h21(float2 p){p=fract(p*float2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
    static inline float vn(float2 p){float2 i=floor(p),f=fract(p);f=f*f*(3-2*f);
      return mix(mix(h21(i),h21(i+float2(1,0)),f.x),mix(h21(i+float2(0,1)),h21(i+float2(1,1)),f.x),f.y);}
    static inline float2 eq(float3 d,float rot){return float2(atan2(d.x,-d.z)/6.2831853+0.5+rot,acos(clamp(abs(d.y),0.004,1.0))/3.14159265);}
    static inline float3 envAt(texture2d<float> t,float3 d,float rot,float lod){
      constexpr sampler s(filter::linear,mip_filter::linear,s_address::repeat,t_address::clamp_to_edge);
      float3 c=t.sample(s,eq(d,rot),level(lod)).rgb;return d.y<0?c*mix(1.0,0.35,saturate(-d.y*4)):c;}
    static inline float ggx(float nh,float r){float a=r*r,a2=a*a,d=nh*nh*(a2-1)+1;return a2/(3.14159*d*d+1e-6);}
    static inline float vis(float nl,float nv,float r){float k=(r+1)*(r+1)/8;return 0.25/((nl*(1-k)+k)*(nv*(1-k)+k));}
    """
    static let geometry="""
    #pragma varyings
    float4 bake;
    float3 wpos;
    float3 lpos;
    float3 wnor;
    float2 tuv;
    #pragma body
    out.bake=_geometry.color;
    out.lpos=_geometry.position.xyz;
    out.wpos=(scn_node.modelTransform*float4(_geometry.position.xyz,1)).xyz;
    out.wnor=(scn_node.modelTransform*float4(_geometry.normal,0)).xyz;
    out.tuv=_geometry.texcoords[0];
    """
    static let args="""
    #pragma arguments
    texture2d<float> tD;
    texture2d<float> tN;
    texture2d<float> tM;
    texture2d<float> tEnv;
    float4 pA;
    float4 pB;
    float4 pC;
    float4 pD;
    float4 pE;
    float4 pS;

    """
    /// pA tint+scale, pB rough metal bump wet, pC kind litFraction envLum skyRotation, pD glow, pE seed
    static let surface=args+"#pragma declaration\n"+common+"\n"+"""
    #pragma body
    constexpr sampler sm(filter::linear,mip_filter::linear,address::repeat,max_anisotropy(6));
    float2 uv=in.tuv*pA.w;
    float4 tx=tD.sample(sm,uv);
    float3 arm=tM.sample(sm,uv).rgb;
    float3 Ng=normalize(in.wnor);
    float3 cam=scn_frame.inverseViewTransform[3].xyz;
    float3 V=normalize(cam-in.wpos);
    if(pC.x==2&&dot(Ng,V)<0) Ng=-Ng;
    float3 px=dfdx(in.wpos),py=dfdy(in.wpos);float2 ux=dfdx(uv),uy=dfdy(uv);
    float3 p2=cross(py,Ng),p1=cross(Ng,px);
    float3 T=p2*ux.x+p1*uy.x,B=p2*ux.y+p1*uy.y;
    float im=rsqrt(max(max(dot(T,T),dot(B,B)),1e-12));
    float3 tn=tN.sample(sm,uv).rgb*2-1;tn.xy*=pB.z;tn.y=-tn.y;
    float3 N=normalize(T*im*tn.x+B*im*tn.y+Ng*max(tn.z,0.2));
    float3 alb=tx.rgb*pA.rgb;
    float rough=clamp(arm.g*pB.x,0.05,1.0),metal=saturate(arm.b*pB.y);
    float3 E=in.bake.rgb;
    float broad=vn(in.lpos.xz*0.7+in.lpos.y*0.31+pE.x)*0.6+vn(in.lpos.xz*2.9+in.lpos.y*2.1)*0.4;
    // Weathering: large scale tone shifts, runoff streaks, splash-back grime near the ground.
    alb*=0.80+0.40*broad;
    float side=1-saturate(abs(Ng.y)*1.4);
    float along=dot(in.lpos,float3(-Ng.z,0,Ng.x));
    float streak=vn(float2(along*7,in.lpos.y*0.35+pE.x));
    alb*=1-side*0.28*smoothstep(0.5,0.9,streak);
    alb*=1-side*0.35*(1-smoothstep(0.0,0.9,in.lpos.y+broad*0.4));
    float w=pB.w*smoothstep(0.55,0.95,Ng.y)*smoothstep(0.25,0.62,broad);
    w=max(w,pB.w*side*0.45*(1-smoothstep(0.0,0.7,in.lpos.y+broad*0.3)));
    alb*=mix(1.0,0.58,w);rough=mix(rough,0.13,w);N=normalize(mix(N,Ng,w*0.8));
    float3 F0=mix(float3(0.04),alb,metal);
    float3 em=float3(0);
    float nv=saturate(dot(N,V))+1e-4;
    float occ=saturate(dot(E,float3(0.33))/max(pC.z,1e-4)*1.15);
    if(pC.x==1){
      // Window glass with a traced interior: every pane is a room with walls, floor, ceiling and its own light.
      N=normalize(Ng+0.004*(float3(vn(in.lpos.zy*1.3),vn(in.lpos.xz*1.7+3),vn(in.lpos.yz*1.1+9))-0.5));
      rough=0.045;metal=0;alb=float3(0.012);F0=float3(0.055);
      float3 tg=normalize(cross(float3(0,1,0),Ng));
      float2 q=float2(dot(in.lpos,tg),in.lpos.y+0.05);
      float3 rd=-V;float3 r=float3(dot(rd,tg),rd.y,max(dot(rd,-Ng),0.02));
      float3 room=float3(3.6,3.2,4.6);
      float2 id=floor(q/room.xy);float2 f=fract(q/room.xy)*room.xy;
      float2 tw=float2(r.x>0?(room.x-f.x)/r.x:f.x/max(-r.x,1e-4),r.y>0?(room.y-f.y)/r.y:f.y/max(-r.y,1e-4));
      float tb=room.z/r.z,t=min(tb,min(tw.x,tw.y));
      float3 h=float3(f,0)+r*t;
      float s=h21(id+floor(pE.x*7)+3.1),s2=h21(id*1.7+8.3+pE.x);
      float3 wall=mix(float3(0.62,0.50,0.38),float3(0.36,0.45,0.52),step(0.62,s2));
      if(t==tw.y) wall=r.y>0?float3(0.7):float3(0.22,0.14,0.09);
      if(t==tb){wall*=0.8+0.2*step(0.5,fract(h.x*0.9));if(h.y<1.1&&fract(h.x*0.37+s)>0.35) wall*=0.28;if(h.y>1.5&&h.y<2.2&&fract(h.x*0.55+s2)>0.6) wall=mix(wall,float3(0.75,0.3,0.12),0.6);}
      float on=step(s,pC.y);
      float3 lc=mix(float3(1.0,0.62,0.30),float3(0.72,0.88,1.0),step(0.78,s2));
      float3 lp=float3(room.x*0.5,room.y-0.35,room.z*0.45);float3 dl=h-lp;
      float3 inside=wall*lc*(1.0/(0.7+dot(dl,dl)*0.55))*on*pD.x;
      if(t==tw.y&&r.y>0&&abs(h.x-room.x*0.5)<0.9&&abs(h.z-room.z*0.45)<0.12) inside+=lc*2.4*on*pD.x;
      float blind=step(0.72,h21(id+21.7))*step(room.y*(0.45+0.4*s2),f.y);
      inside=mix(inside,lc*0.16*on*pD.x+E*0.25,blind);
      em+=inside+wall*E*0.10;occ=max(occ,0.75);
    }
    if(pC.x==2){if(tx.a<0.42) discard_fragment();rough=max(rough,0.5);N=normalize(mix(N,Ng,0.4));em+=alb*E*0.35;}
    if(pC.x==3){if(tx.a<0.06) discard_fragment();em+=tx.rgb*pD.rgb;}else if(pC.x!=1){em+=pD.rgb*tx.rgb;}
    nv=saturate(dot(N,V))+1e-4;
    float3 F=F0+(max(float3(1-rough),F0)-F0)*pow(1-nv,5.0);
    float3 env=envAt(tEnv,reflect(-V,N),pC.w,0.6+rough*7.4);
    em+=alb*(1-metal)*E*mix(1.0,arm.r,0.7)+env*F*occ*mix(1.0,0.55,rough);
    _surface.diffuse=float4(alb*(1-metal),1);
    _surface.normal=normalize((scn_frame.viewTransform*float4(N,0)).xyz);
    _surface.specular=float4(F0,1);
    _surface.shininess=rough;
    _surface.emission=float4(em,1);
    _surface.ambient=float4(normalize((scn_frame.viewTransform*float4(pS.xyz,0)).xyz),1);
    """
    static let lighting="""
    float3 L=normalize(_light.direction),N=_surface.normal,V=normalize(_surface.view);
    float nl=saturate(dot(N,L)),r=clamp(_surface.shininess,0.09,1.0);
    float3 H=normalize(L+V);float nh=saturate(dot(N,H)),nv2=saturate(dot(N,V))+1e-4,vh=saturate(dot(V,H));
    float3 sun=_light.intensity.rgb*SUNVIS*step(0.9995,dot(L,_surface.ambient.rgb));
    float a=r*r,a2=a*a,d=nh*nh*(a2-1)+1,k=(r+1)*(r+1)/8;
    float D=a2/(3.14159*d*d+1e-6),G=0.25/((nl*(1-k)+k)*(nv2*(1-k)+k));
    float f=pow(1-vh,5.0);
    _lightingContribution.diffuse+=sun*(nl+WRAP);
    _lightingContribution.specular+=sun*min(D*G*3.14159*nl,24.0)*(1+f*8);
    """
    static func light(_ sun:String,_ wrap:String="0.0")->String{lighting.replacingOccurrences(of:"SUNVIS",with:sun).replacingOccurrences(of:"WRAP",with:wrap)}
    /// The skate surface. Alpha above 1 carries wetness to the reflection pass.
    static let ground=args.replacingOccurrences(of:"texture2d<float> tEnv;",with:"texture2d<float> tEnv;\ntexture2d<float> tL;\nfloat4 pG;\ntexture2d<float> tP;\ntexture2d<float> tK;")+"#pragma declaration\n"+common+"\n"+"""
    #pragma body
    constexpr sampler sm(filter::linear,mip_filter::linear,address::repeat,max_anisotropy(8));
    constexpr sampler sl(filter::linear,s_address::clamp_to_edge,t_address::repeat);
    constexpr sampler sk(filter::linear,mip_filter::linear,address::clamp_to_zero,max_anisotropy(8));
    float2 q=in.lpos.xz+float2(0,pE.x);
    float3 cam=scn_frame.inverseViewTransform[3].xyz;float3 V=normalize(cam-in.wpos);
    float dist=length(cam-in.wpos);
    // Texture frequencies snap to whole repeats of the venue length, so every loop is seamless.
    float PZ=pG.x,fA=round(0.3125*PZ)/PZ,fB=round(0.1160714*PZ)/PZ,fC=round(1.25*PZ)/PZ,fP=round(PZ/16.0)/PZ;
    float4 lm=tL.sample(sl,float2((in.lpos.x+5.6)/11.2,q.y/PZ));
    float4 p=tP.sample(sm,q*fP);
    float3 a1=tD.sample(sm,q*fA).rgb,a2=tD.sample(sm,q.yx*fB+0.37).rgb;
    float3 alb=a1*(0.55+0.9*dot(a2,float3(0.33))/0.42)*pA.rgb;
    float rough=clamp(tM.sample(sm,q*fA).g*1.05,0.3,1.0);
    float3 n1=tN.sample(sm,q*fA).rgb*2-1,n2=tN.sample(sm,q*fC).rgb*2-1;
    float2 nn=(n1.xy*0.8+n2.xy*0.45*saturate(1.6-dist*0.16))*pB.z;
    alb*=0.72+0.56*p.g;
    // Saw-cut slabs, slightly mismatched in tone like separate pours.
    float2 g=(q+float2(1.25,0))/float2(2.5,4.0);float2 gi=floor(g),gf=abs(fract(g)-0.5);
    alb*=0.88+0.24*h21(gi+3.7);
    float2 aw=max(fwidth(g),1e-4);
    float2 e2=(0.5-gf)*float2(2.5,4.0);float2 fw=aw*float2(2.5,4.0);
    float joint=max((1-smoothstep(0.007,0.013+fw.x,e2.x))*saturate(0.02/fw.x),(1-smoothstep(0.007,0.013+fw.y,e2.y))*saturate(0.02/fw.y));
    // Hairline cracks and wheel-polished lines down the run.
    float ck=abs(p.a-0.5);float crack=(1-smoothstep(0.0,0.012+0.02*dist*0.05,ck))*smoothstep(0.52,0.7,p.g)*saturate(1.2-dist*0.06);
    float polish=exp(-pow(abs(in.lpos.x)-0.55,2.0)*3.0)*0.25;
    float rub=smoothstep(0.62,0.8,vn(float2(q.x*26,q.y*0.7)))*smoothstep(0.45,0.7,p.b);
    alb*=1-0.75*joint-0.5*crack-0.35*rub;
    // Worn paint: edge lines and stencils.
    float worn=smoothstep(0.30,0.62,p.g*0.55+a1.r*0.5+p.a*0.2);
    float ln=1-smoothstep(0.045,0.055+fw.x,abs(abs(in.lpos.x)-4.55));
    alb=mix(alb,float3(0.62,0.60,0.54),ln*worn*0.8);
    if(pE.y>0){float4 k=tK.sample(sk,float2((in.lpos.x+2.0)/4.0,(in.lpos.z-pE.z+2.0)/4.0));alb=mix(alb,k.rgb,k.a*worn*0.85);}
    // Water collects where the slab dips and along the joints.
    float dip=p.r+joint*0.05-polish*0.06+smoothstep(3.6,4.9,abs(in.lpos.x))*0.10;
    float pud=smoothstep(pB.x,pB.x+0.035,dip);
    float damp=saturate(smoothstep(pB.x-0.30,pB.x+0.02,dip)*0.85+pB.y+0.10*(p.a-0.5));
    float wet=max(pud,damp*0.66);
    alb*=mix(1.0,0.42,saturate(damp*0.75+pud*0.4));
    nn*=mix(1.0,0.0,pud)*mix(1.0,0.55,damp);
    rough=mix(rough,0.34,damp);rough=mix(rough,0.05,pud);
    float3 N=normalize(float3(nn.x,1,-nn.y));
    float3 E=lm.rgb;
    float nv=saturate(dot(N,V))+1e-4;
    float3 F=float3(0.02+(max(1-rough,0.02)-0.02)*pow(1-nv,5.0));
    float occ=saturate(dot(E,float3(0.33))/max(pC.z,1e-4));
    float3 env=envAt(tEnv,reflect(-V,N),pC.w,1.0+rough*7.0);
    // Dry patches keep a diffuse sheen here. Wet ones get true mirrored geometry in the composite.
    float3 em=alb*E+env*F*occ*0.5*(1-wet);
    _surface.diffuse=float4(alb,1);
    _surface.normal=normalize((scn_frame.viewTransform*float4(N,0)).xyz);
    _surface.specular=float4(float3(0.028),1);
    _surface.shininess=max(rough,0.12);
    _surface.emission=float4(em,1);
    _surface.ambient=float4(normalize((scn_frame.viewTransform*float4(pS.xyz,0)).xyz),1);
    _surface.ambient.a=lm.a;_surface.ambientOcclusion=saturate(wet);
    """
    static let sky=args+"#pragma declaration\n"+common+"\n"+"""
    #pragma body
    float3 cam=scn_frame.inverseViewTransform[3].xyz;
    float3 d=normalize(in.wpos-cam);
    constexpr sampler s(filter::linear,s_address::repeat,t_address::clamp_to_edge);
    float2 u=eq(d,pC.w);u.y=min(u.y,0.4975);
    float3 c=tEnv.sample(s,u,level(0)).rgb;
    _surface.emission=float4(c*pA.rgb,1);_surface.diffuse=float4(0,0,0,1);
    """
    static let water=args+"#pragma declaration\n"+common+"\n"+"""
    #pragma body
    float3 cam=scn_frame.inverseViewTransform[3].xyz;float3 V=normalize(cam-in.wpos);
    float foam=smoothstep(0.80,0.95,vn(in.wpos.xz*float2(1.9,0.5)+scn_frame.time*0.06)*0.6+vn(in.wpos.xz*7+scn_frame.time*0.1)*0.4);
    _surface.emission=float4(pA.rgb*(0.7+0.3*V.y)+pD.rgb*foam*0.10,1);_surface.diffuse=float4(0,0,0,1);
    """
    static var post:String{"""
    #include <metal_stdlib>
    using namespace metal;
    struct VI{float4 p [[attribute(0)]];};
    struct VO{float4 pos [[position]];float2 uv;};
    struct Sy{float3 cR;float3 cU;float3 cF;float3 cP;float3 fogA;float3 fogB;float3 sunD;float3 sunC;float3 vel;float3 look;float3 tintA;float3 tintB;float2 nf;float tanH;float fogD;float time;float expo;float bloom;float flash;};
    static inline Sy un(texture2d<float> t){Sy s;
      #define R3(k) t.read(uint2(k,0)).rgb
      #define R1(k) t.read(uint2(k,0)).r
      s.cR=R3(0);s.cU=R3(1);s.cF=R3(2);s.cP=R3(3);s.fogA=R3(4);s.fogB=R3(5);s.sunD=R3(6);s.sunC=R3(7);s.vel=R3(8);s.look=R3(9);s.tintA=R3(10);s.tintB=R3(11);
      s.tanH=R1(12);s.fogD=R1(13);s.time=R1(14);s.expo=R1(15);s.bloom=R1(16);s.flash=R1(17);s.nf=t.read(uint2(18,0)).rg;return s;}
    vertex VO qv(VI in [[stage_in]]){VO o;o.pos=float4(in.p.xy,0,1);o.uv=float2(in.p.x*.5+.5,.5-in.p.y*.5);return o;}
    constexpr sampler S(filter::linear,address::clamp_to_edge);
    constexpr sampler P(filter::nearest,address::clamp_to_edge);
    \(common)
    static inline float lz(float d,float2 nf){return nf.x*nf.y/(d*(nf.y-nf.x)+nf.x);}
    static inline float3 ray(float2 uv,thread const Sy& s,float asp){float2 n=float2(uv.x*2-1,1-uv.y*2)*s.tanH;return s.cF+s.cR*n.x*asp+s.cU*n.y;}
    // Contact occlusion from depth, half resolution. Covers what the static bake cannot: the board, ledges and gates.
    fragment float4 aoF(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],depth2d<float> dep [[texture(0)]]){Sy sy=un(uni);
      float asp=float(dep.get_width())/dep.get_height();
      float z=lz(dep.sample(P,i.uv),sy.nf);if(z>16) return float4(1,z,0,1);
      float3 p=ray(i.uv,sy,asp)*z;
      float2 px=1.0/float2(dep.get_width(),dep.get_height());
      float2 dx=float2(px.x*1.5,0),dy=float2(0,px.y*1.5);
      float zl=lz(dep.sample(P,i.uv-dx),sy.nf),zr=lz(dep.sample(P,i.uv+dx),sy.nf),zu=lz(dep.sample(P,i.uv-dy),sy.nf),zd=lz(dep.sample(P,i.uv+dy),sy.nf);
      float3 a=abs(zl-z)<abs(zr-z)?p-ray(i.uv-dx,sy,asp)*zl:ray(i.uv+dx,sy,asp)*zr-p;
      float3 b=abs(zu-z)<abs(zd-z)?p-ray(i.uv-dy,sy,asp)*zu:ray(i.uv+dy,sy,asp)*zd-p;
      float3 n=normalize(cross(b,a));if(dot(n,p)>0) n=-n;
      float r0=h21(i.pos.xy)*6.283,occ=0;float R=0.16;
      float2 rs=R/(z*sy.tanH*2)*float2(1/asp,1);rs=min(rs,float2(0.14));
      for(int k=0;k<10;k++){float t=(k+0.5)/10;float an=r0+k*2.4;float2 o=float2(cos(an),sin(an))*sqrt(t);
        float2 u=i.uv+o*rs;float zz=lz(dep.sample(P,u),sy.nf);float3 v=ray(u,sy,asp)*zz-p;float d2=dot(v,v);
        occ+=max(0.0,dot(v,n)-0.006)/(d2+0.0012)*max(0.0,1-d2/(R*R))*R*0.55;}
      return float4(saturate(1-occ/10*2.6),z,0,1);}
    fragment float4 rblur(VO i [[stage_in]],texture2d<float> refl [[texture(0)]]){
      float2 px=1.0/float2(refl.get_width(),refl.get_height());float3 c=0;float w=0;
      for(int k=-6;k<=6;k++)for(int j=-1;j<=1;j++){float g=exp(-k*k*0.05-j*j*0.5);c+=min(refl.sample(S,i.uv+px*float2(j*2.0,k*6.0)).rgb,float3(14))*g;w+=g;}
      return float4(c/w,1);}
    fragment float4 comp(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],texture2d<float> scene [[texture(0)]],texture2d<float> refl [[texture(1)]],texture2d<float> reflB [[texture(2)]],texture2d<float> aoT [[texture(3)]],depth2d<float> dep [[texture(4)]]){Sy sy=un(uni);
      float4 c=scene.sample(P,i.uv);float asp=float(scene.get_width())/scene.get_height();
      float z=lz(dep.sample(P,i.uv),sy.nf);float3 r=ray(i.uv,sy,asp),w=sy.cP+r*z,V=-normalize(r);
      float2 ap=1.0/float2(aoT.get_width(),aoT.get_height());float ao=0,aw=1e-4;
      for(int k=0;k<9;k++){float2 s=aoT.sample(P,i.uv+(float2(k%3,k/3)-1)*ap).rg;float g=exp(-abs(s.y-z)*14/max(z*0.25,0.4));ao+=s.x*g;aw+=g;}
      ao/=aw;if(aw<0.01) ao=1;
      c.rgb*=mix(1.0,ao,saturate(1-z/16));
      float2 m=float2(i.uv.x,1-i.uv.y);
      if(c.a>3.0){
        float t=sy.time;float2 q=w.xz;float fd=saturate(20/z);
        float2 n=(float2(vn(q*float2(1.1,2.3)+float2(t*0.5,t*0.8)),vn(q*float2(1.3,2.0)+float2(9-t*0.6,t*0.5)))-0.5)*0.10
                +(float2(vn(q*4.7+t*1.1),vn(q*5.1-t*0.9+7))-0.5)*0.06*fd;
        float F=0.02+0.98*pow(1-saturate(V.y+0.02),5.0);
        float2 u=m+float2(n.x*0.35,(n.y*0.9-0.012)*mix(0.55,1.0,fd));
        float3 R=mix(reflB.sample(S,u).rgb,refl.sample(S,u).rgb,0.55);
        float3 Rw=reflect(-V,normalize(float3(n.x*2.2,1,n.y*2.2)));
        float gl=pow(saturate(dot(Rw,sy.sunD)),420.0);
        c.rgb=mix(c.rgb,R,F)+sy.sunC*gl*3.0;
      }else if(c.a>1.004){
        float wet=saturate(c.a-1);float t=sy.time;float pud=smoothstep(0.66,0.95,wet);
        float2 q=w.xz;float nr=saturate(1.4-z*0.09);
        float2 n=(float2(vn(q*5.3+t*0.8),vn(q*5.9-t*0.7+4))-0.5)*0.012*pud*nr+(float2(vn(q*21),vn(q*23+5))-0.5)*0.05*(1-pud)*nr;
        float F=0.022+0.978*pow(1-saturate(V.y),5.0);
        float2 u=clamp(m+n*float2(0.6,1),0.002,0.998);
        float3 Rb=reflB.sample(S,u).rgb;float3 R=mix(Rb,refl.sample(S,u).rgb,pud);
        float k=mix(F*1.25+0.02,F*1.1+0.07,pud)*smoothstep(0.02,0.5,wet);
        c.rgb=mix(c.rgb,R*mix(1.0,ao,0.6),saturate(k));
      }
      if(z<900){
        float3 vd=-V;float s=pow(saturate(dot(vd,sy.sunD)),5.0);
        float hgt=max(w.y,0.0);float f=1-exp(-max(z-5,0.0)*sy.fogD*exp(-hgt*0.018));
        c.rgb=mix(c.rgb,mix(sy.fogA,sy.fogB,s),f);
      }
      return float4(max(c.rgb,0),c.a<0.75?0:z);}
    fragment float4 bright(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],texture2d<float> src [[texture(0)]]){Sy sy=un(uni);
      float2 px=1.0/float2(src.get_width(),src.get_height());float3 c=0;
      for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){float3 s=src.sample(S,i.uv+px*float2(x,y)*2).rgb*sy.expo;s=min(s,float3(14));float l=max(s.r,max(s.g,s.b));c+=s*smoothstep(0.75,2.2,l);}
      return float4(c/9,1);}
    fragment float4 blurH(VO i [[stage_in]],texture2d<float> src [[texture(0)]]){float px=1.0/src.get_width();float3 c=0;float w=0;for(int k=-7;k<=7;k++){float g=exp(-k*k*0.05);c+=src.sample(S,i.uv+float2(px*k*1.6,0)).rgb*g;w+=g;}return float4(c/w,1);}
    fragment float4 blurV(VO i [[stage_in]],texture2d<float> src [[texture(0)]]){float px=1.0/src.get_height();float3 c=0;float w=0;for(int k=-7;k<=7;k++){float g=exp(-k*k*0.05);c+=src.sample(S,i.uv+float2(0,px*k*1.6)).rgb*g;w+=g;}return float4(c/w,1);}
    // Second, wider bloom plus light shafts toward the sun.
    fragment float4 wideF(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],texture2d<float> src [[texture(0)]]){Sy sy=un(uni);
      float asp=float(src.get_width())/src.get_height();float2 px=1.0/float2(src.get_width(),src.get_height());float3 c=0;float w=0;
      for(int k=0;k<20;k++){float a=k*2.399,r=sqrt((k+0.5)/20);float2 o=float2(cos(a),sin(a))*r;float g=1-r*0.7;c+=src.sample(S,i.uv+o*px*26).rgb*g;w+=g;}
      c/=w;float3 sh=0;float f=dot(sy.sunD,sy.cF);
      if(f>0.05){float2 sp=float2(dot(sy.sunD,sy.cR)/asp,-dot(sy.sunD,sy.cU))/(f*sy.tanH)*0.5+0.5;float2 d=(sp-i.uv)*0.07;float2 u=i.uv+d*h21(i.pos.xy);float g=1;
        for(int k=0;k<12;k++){sh+=src.sample(S,u).rgb*g;u+=d;g*=0.91;}sh/=12;}
      return float4(c+sh*0.55,1);}
    static inline float3 aces(float3 x){return saturate((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14));}
    fragment float4 grade(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],texture2d<float> src [[texture(0)]],texture2d<float> blm [[texture(1)]],texture2d<float> wide [[texture(2)]]){Sy sy=un(uni);
      float asp=float(src.get_width())/src.get_height();float4 c0=src.sample(P,i.uv);float3 c=c0.rgb;
      // Motion blur by camera travel. The board rides with the camera, so it stays sharp.
      if(c0.a>0){float3 w=ray(i.uv,sy,asp)*c0.a-sy.vel;float zf=dot(w,sy.cF);
        if(zf>0.05){float2 q=float2(dot(w,sy.cR)/asp,-dot(w,sy.cU))/(zf*sy.tanH)*0.5+0.5;float2 v=clamp(q-i.uv,-0.028,0.028);
          float n=1;float j=h21(i.pos.xy)-0.5;
          if(length(v)>0.0006)for(int k=-6;k<=6;k++){if(k==0)continue;float4 s=src.sample(S,i.uv+v*(k+j)/6.5);if(s.a>0.02){c+=s.rgb;n+=1;}}
          c/=n;}}
      c=c*sy.expo+(blm.sample(S,i.uv).rgb*0.55+wide.sample(S,i.uv).rgb*0.75)*sy.bloom;
      float2 d=(i.uv-0.5)*float2(1.05,1);c*=1-(0.45+0.35*sy.look.z)*smoothstep(0.14-0.06*sy.look.z,0.66-0.2*sy.look.z,dot(d,d));c*=mix(float3(1),float3(0.90,1.03,1.08),sy.look.z);
      c+=sy.flash*0.02;
      c=aces(c*0.82);float l=dot(c,float3(0.2126,0.7152,0.0722));
      c=mix(float3(l),c,sy.look.x);c=0.18*pow(max(c,1e-5)/0.18,float3(sy.look.y));
      c*=mix(sy.tintA,sy.tintB,smoothstep(0.0,0.75,l));
      c=pow(saturate(c),float3(1/2.2));
      return float4(c,dot(c,float3(0.299,0.587,0.114)));}
    fragment float4 finalF(VO i [[stage_in]],texture2d<float> uni [[texture(9)]],texture2d<float> src [[texture(0)]]){Sy sy=un(uni);
      float2 px=1.0/float2(src.get_width(),src.get_height());float2 u=i.uv;
      float m=src.sample(S,u).a,nw=src.sample(S,u-px*0.75).a,se=src.sample(S,u+px*0.75).a,ne=src.sample(S,u+px*float2(0.75,-0.75)).a,sw=src.sample(S,u+px*float2(-0.75,0.75)).a;
      float lo=min(m,min(min(nw,ne),min(sw,se))),hi=max(m,max(max(nw,ne),max(sw,se)));float3 c;
      if(hi-lo>max(0.035,hi*0.09)){
        float2 d=float2(-((nw+ne)-(sw+se)),(nw+sw)-(ne+se));float rd=max((nw+ne+sw+se)*0.03,0.008);
        d=clamp(d/(min(abs(d.x),abs(d.y))+rd),-6.0,6.0)*px;
        float4 a=0.5*(src.sample(S,u-d*0.1667)+src.sample(S,u+d*0.1667)),b=a*0.5+0.25*(src.sample(S,u-d*0.5)+src.sample(S,u+d*0.5));
        c=(b.a<lo||b.a>hi)?a.rgb:b.rgb;
      }else{float3 s=src.sample(S,u).rgb;float3 bl=(src.sample(S,u+float2(px.x,0)).rgb+src.sample(S,u-float2(px.x,0)).rgb+src.sample(S,u+float2(0,px.y)).rgb+src.sample(S,u-float2(0,px.y)).rgb)*0.25;c=s+(s-bl)*0.38;}
      c+=(h21(i.pos.xy+fract(sy.time)*61)-0.5)*0.018;
      c=saturate(c);c=mix(c/12.92,pow((c+0.055)/1.055,float3(2.4)),step(0.04045,c));
      return float4(c,1);}
    """}
}
