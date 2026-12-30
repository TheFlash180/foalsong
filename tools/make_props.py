#!/usr/bin/env python3
"""Small things for the farm: Poly Haven's CC0 models made light (fewer corners, half-size pictures) -> game/assets/props/<name>.glb
usage: make_props.py [names]"""
import sys,os,glob,subprocess
RAW='/opt/raw/ph/'; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/props/')
WANT={'wooden_bucket_01':1500,'wooden_bucket_02':1500,'wooden_barrels_01':3000,'wicker_basket_01':2200,'wooden_crate_01':1500,'wooden_crate_02':1500,'watering_can_metal_01':1800,'wooden_picnic_table':1800,'ladder_sectioned_01':1800,'wooden_lantern_01':2200,'wooden_broom':1500,'planter_box_01':1200,'planter_pot_clay':900,'wine_barrel_01':1400,'Lantern_01':2200,'rusted_spade_01':1200,'garden_gnome':2400,'rubber_boots':1800,'painted_wooden_bench':1600,'metal_jug':1200,'street_lamp_01':2200,'wooden_stool_01':1000,'hand_truck':2400,'outdoor_table_chair_set_01':3000,'namaqualand_boulder_02':1600,'rock_moss_set_01':3000,'dead_tree_trunk_02':2200,'fern_02':3000}
def one(n,k):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{RAW}{n}/{n}.gltf')
    ms=[o for o in bpy.data.objects if o.type=='MESH']; tot=sum(len(o.data.loop_triangles) or sum(len(p.vertices)-2 for p in o.data.polygons) for o in ms)
    for o in ms:
        if tot>k: m=o.modifiers.new('d','DECIMATE'); m.ratio=k/tot
    for i in bpy.data.images:
        if i.size[0]>512: i.scale(512,512)
    bpy.ops.export_scene.gltf(filepath=O+n+'.glb',export_format='GLB',export_image_format='JPEG',export_jpeg_quality=86,export_apply=True,export_tangents=True); print('MADE',n,tot,'->',k,os.path.getsize(O+n+'.glb')//1000,'KB')
if __name__=='__main__':
    os.makedirs(O,exist_ok=True); a=sys.argv[1:]
    if a and a[0]=='-': 
        for n in a[1:]: one(n,WANT[n])
    else:
        L=a or list(WANT); ps=[subprocess.Popen([sys.executable,__file__,'-']+L[i::4],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True) for i in range(4)]
        for p in ps: print('\n'.join(l for l in p.communicate()[0].split('\n') if l.startswith('MADE') or 'Error' in l))
