# Downloads the CC0 source scans from Poly Haven (https://polyhaven.com/license)
import json,os,subprocess
from concurrent.futures import ThreadPoolExecutor
def get(u,o,size):
    os.makedirs(os.path.dirname(o),exist_ok=True)
    if not os.path.exists(o) or os.path.getsize(o)!=size: subprocess.run(['curl','-sS','-f','-m','240','-A','slip-dev',u,'-o',o],check=True)
def files(a): return json.loads(subprocess.check_output(['curl','-sS','-m','40','-A','slip-dev','https://api.polyhaven.com/files/'+a]))
T={'concrete_floor_worn_001':'2k','square_concrete_pavers':'1k','red_brick_03':'1k','factory_brick':'1k','concrete_slab_wall_02':'1k','painted_plaster_wall':'1k','rusty_painted_metal':'1k','corrugated_iron_02':'1k','weathered_planks':'1k','green_metal_rust':'1k','concrete_wall_007':'1k'}
M=['fire_hydrant','metal_trash_can','modular_street_seating','modular_fire_escape','exterior_aircon_unit','covered_car','lifebuoy','utility_box_02','planter_box_02','shrub_02','Barrel_01','outdoor_table_chair_set_01','water_manhole_cover','concrete_road_barrier_02','pachira_aquatica_01','plastic_crate_02']
H={'qwantani_sunset_puresky':'4k','belfast_sunset_puresky':'4k','the_sky_is_on_fire':'4k','shanghai_bund':'4k','industrial_sunset_02_puresky':'4k'}
jobs=[]
for a,r in T.items():
    d=files(a)
    for k,n in (('Diffuse','d'),('nor_gl','n'),('arm','m')):
        jobs.append((d[k][r]['jpg']['url'],f'src/tex/{a}_{n}.jpg',d[k][r]['jpg']['size']))
for a in M:
    g=files(a)['gltf']['1k']['gltf'];jobs.append((g['url'],f'src/models/{a}/{a}.gltf',g['size']))
    for p,v in g['include'].items(): jobs.append((v['url'],f'src/models/{a}/{p}',v['size']))
for a,r in H.items():
    x=files(a)['hdri'][r]['hdr'];jobs.append((x['url'],f'src/hdri/{a}.hdr',x['size']))
with ThreadPoolExecutor(8) as p: list(p.map(lambda j:get(*j),jobs))
print('done',len(jobs))
