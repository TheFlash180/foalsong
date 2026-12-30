"""Downloads the CC0 source pictures and models from Poly Haven into $RAW (default /opt/raw). They are not kept in the repo; see docs/ASSETS.md."""
import json,os,sys,urllib.request,concurrent.futures as cf
RAW=os.environ.get('RAW','/opt/raw')+'/ph'
TEX={'2k':['leafy_grass','dirt','playground_sand','forest_leaves_03','rock_face_03','gravel_road','grass_path_3','forrest_ground_01','sparse_grass'],
 '1k':['white_planks_clean','brown_planks_09','rustic_stone_wall_02','grey_roof_tiles_02','corrugated_iron_02','white_rough_plaster','cobblestone_floor_08','red_brick_03','bark_brown_02','tree_bark_03','pine_bark','bark_willow','wood_planks_grey','clay_roof_tiles_02','oak_wood_planks']}
MODELS={'1k':['jacaranda_tree','island_tree_01','island_tree_02','tree_small_02','fir_tree_01','pine_tree_01','shrub_01','shrub_02','shrub_03','shrub_04','grass_medium_01','dandelion_01','celandine_01','periwinkle_plant','nettle_plant','fern_02','flower_gazania','flower_ursinia','flower_heliophila','flower_empodium','namaqualand_boulder_02','rock_moss_set_01','dead_tree_trunk_02',
 'wooden_bucket_01','wooden_bucket_02','wooden_barrels_01','wicker_basket_01','wooden_crate_01','wooden_crate_02','watering_can_metal_01','wooden_picnic_table','ladder_sectioned_01','wooden_lantern_01','wooden_broom','planter_box_01','planter_pot_clay','wine_barrel_01','Lantern_01','rusted_spade_01','garden_gnome','rubber_boots','painted_wooden_bench','metal_jug','horse_head','street_lamp_01','wooden_stool_01','hand_truck','outdoor_table_chair_set_01']}
def get(u,p=None,tries=4):
    for i in range(tries):
        try:
            d=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'asset-fetch/1.0'}),timeout=180).read()
            if p is None: return d
            os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(d); return
        except Exception as e:
            if i==tries-1: print('FAILED',u,e)
def plan(a,res,model):
    f=json.loads(get('https://api.polyhaven.com/files/'+a)); out=[]
    if model:
        g=f['gltf'][res]['gltf']; out.append((g['url'],f'{RAW}/{a}/{a}.gltf',g['size']))
        for k,v in g['include'].items(): out.append((v['url'],f'{RAW}/{a}/{k}',v['size']))
        print(a,round(sum(x[2] for x in out)/1e6,1),'MB')
        if sum(x[2] for x in out)>170e6: return []
    else:
        for m in ('Diffuse','nor_gl','arm','Displacement'):
            if m in f and res in f[m]: out.append((f[m][res]['jpg']['url'],f'{RAW}/tex/{a}_{m}.jpg',0))
    return out
if __name__=='__main__':
    jobs=[]
    with cf.ThreadPoolExecutor(8) as ex:
        for x in [ex.submit(plan,a,r,False) for r,l in TEX.items() for a in l]+[ex.submit(plan,a,r,True) for r,l in MODELS.items() for a in l]:
            try: jobs+=x.result()
            except Exception as e: print('plan failed',e)
        jobs=[j for j in jobs if not os.path.exists(j[1])]; print(len(jobs),'files'); list(ex.map(lambda j:get(j[0],j[1]),jobs)); print('done')
