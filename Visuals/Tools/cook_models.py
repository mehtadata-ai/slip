# Blender headless: gltf scans -> compact indexed meshes for the game. Run from work/art-preview.
import bpy,os,json,random,struct,shutil,math
from mathutils import Vector
random.seed(7)
OUT=os.path.abspath('Visuals/Assets');os.makedirs(OUT+'/tex',exist_ok=True)
# name, source, object filter, target triangles (None = keep), centre pivot, foliage keep fraction
J=[('hydrant','fire_hydrant',lambda n:not n.endswith('aged') and 'chain' not in n,5000,1,None),
 ('bin','metal_trash_can',lambda n:n in('metal_trash_can','metal_trash_can_handle_left','metal_trash_can_handle_right'),2600,1,None),
 ('bench','modular_street_seating',lambda n:n in('arm_rest_01','back_support_l','back_support_r','crossbar','legs_single','seat','seat_back'),4500,1,None),
 ('fireescape','modular_fire_escape',lambda n:True,None,0,None),
 ('aircon','exterior_aircon_unit',lambda n:n=='exterior_aircon_unit_rusted',3000,1,None),
 ('car','covered_car',lambda n:True,7000,1,None),
 ('lifebuoy','lifebuoy',lambda n:True,2600,0,None),
 ('utility','utility_box_02',lambda n:True,2600,1,None),
 ('planter','planter_box_02',lambda n:True,2200,1,None),
 ('shrubA','shrub_02',lambda n:n.endswith('_a'),None,1,None),
 ('shrubB','shrub_02',lambda n:n.endswith('_d'),None,1,None),
 ('barrel','Barrel_01',lambda n:True,1500,1,None),
 ('cafe','outdoor_table_chair_set_01',lambda n:True,4200,1,None),
 ('manhole','water_manhole_cover',lambda n:True,2200,1,None),
 ('barrier','concrete_road_barrier_02',lambda n:True,2500,1,None),
 ('crate','plastic_crate_02',lambda n:True,2200,1,None)]
index=[];blob=bytearray()
for name,src,keep,target,pivot,leaf in J:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(f'src/models/{src}/{src}.gltf'))
    obs=[o for o in bpy.data.objects if o.type=='MESH' and keep(o.name)]
    total=0
    for o in obs:o.data.calc_loop_triangles();total+=len(o.data.loop_triangles)
    groups={};pts=[]
    for o in obs:
        if target and total>target:
            m=o.modifiers.new('d','DECIMATE');m.ratio=max(0.04,target/total)
        dg=bpy.context.evaluated_depsgraph_get();e=o.evaluated_get(dg).to_mesh();e.calc_loop_triangles()
        W=o.matrix_world.copy();N=W.to_3x3().inverted().transposed()
        cn=[c.vector.copy() for c in e.corner_normals]
        uv=e.uv_layers.active.data if e.uv_layers.active else None
        tris=[(t.material_index,tuple(t.loops),tuple(t.vertices)) for t in e.loop_triangles]
        P=[W@v.co for v in e.vertices]
        mats=[m for m in o.data.materials]
        cut={}
        if leaf:
            par=list(range(len(P)))
            def f(a):
                while par[a]!=a:par[a]=par[par[a]];a=par[a]
                return a
            for t in e.polygons:
                r=f(t.vertices[0])
                for q in t.vertices[1:]:par[f(q)]=r
            isl={}
            for i in range(len(P)):isl.setdefault(f(i),[]).append(i)
            leafy=set()
            for mi,l,v in tris:
                mn=(mats[mi].name if mats else '').lower()
                if 'leaf' in mn or 'leaves' in mn or 'flower' in mn or 'branch' in mn:leafy.add(f(v[0]))
            print('@@',name,o.name,[m.name for m in mats],'islands',len(isl),'leafy',len(leafy))
            for r,vs in isl.items():
                if len(vs)<400 and (r in leafy or len(vs)<60):
                    if random.random()>leaf[0]:cut[r]=1
                    else:
                        c=sum((P[i] for i in vs),Vector())/len(vs)
                        for i in vs:P[i]=c+(P[i]-c)*leaf[1]
            tris=[t for t in tris if f(t[2][0]) not in cut]
        for mi,l,v in tris:
            mat=mats[mi] if mats else None
            g=groups.setdefault(mat.name.split('.')[0] if mat else 'x',{'mat':mat,'v':{},'d':[],'i':[]})
            for a,b in zip(l,v):
                p=P[b];n=(N@cn[a]).normalized();u=uv[a].uv if uv else (0,0)
                k=(round(p.x,4),round(p.y,4),round(p.z,4),round(n.x,1),round(n.y,1),round(n.z,1),round(u[0],3),round(u[1],3))
                if k not in g['v']:
                    g['v'][k]=len(g['v']);g['d'].append((p.x,p.z,-p.y,n.x,n.z,-n.y,u[0],1-u[1]));pts.append((p.x,p.z,-p.y))
                g['i'].append(g['v'][k])
    lo=[min(p[i] for p in pts) for i in range(3)];hi=[max(p[i] for p in pts) for i in range(3)]
    off=((lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2) if pivot else (0,0,0)
    parts=[]
    for mn,g in groups.items():
        tex={}
        mat=g['mat'];alpha=False
        if mat and mat.use_nodes:
            for nd in mat.node_tree.nodes:
                if nd.type=='TEX_IMAGE' and nd.image:
                    fn=os.path.basename(nd.image.filepath);low=fn.lower()
                    k='d' if '_diff' in low or '_col' in low else 'n' if '_nor' in low else 'm' if '_arm' in low or '_rough' in low else 'a' if 'alpha' in low or 'opacity' in low or 'mask' in low else None
                    if k:
                        tex[k]=fn;shutil.copy(bpy.path.abspath(nd.image.filepath),OUT+'/tex/'+fn)
        parts.append({'mat':mn,'tex':tex,'vo':len(blob),'vc':len(g['d'])})
        for r in g['d']:blob+=struct.pack('<8f',r[0]-off[0],r[1]-off[1],r[2]-off[2],*r[3:])
        parts[-1]['io']=len(blob);parts[-1]['ic']=len(g['i']);blob+=struct.pack('<%dI'%len(g['i']),*g['i'])
    index.append({'name':name,'size':[round(hi[i]-lo[i],3) for i in range(3)],'parts':parts})
    print('@@',name,index[-1]['size'],[(p['mat'],p['vc'],p['ic']//3,p['tex']) for p in parts])
open(OUT+'/models.bin','wb').write(blob);json.dump(index,open(OUT+'/models.json','w'))
print('@@ bytes',len(blob))
