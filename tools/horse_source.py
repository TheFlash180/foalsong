import sys;sys.path.insert(0,'/opt/bpy');import bpy,numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath='72506539.glb')
for a in bpy.data.objects:
    if a.type=='ARMATURE': a.data.pose_position='REST'
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
o={}
for n in('BASE LOW_0','Sphere_0'):
    a=bpy.data.objects[n];e=a.evaluated_get(dg);m=e.to_mesh();m.calc_loop_triangles()
    o[n+'_v']=np.array([a.matrix_world@v.co for v in m.vertices],np.float32)
    o[n+'_t']=np.array([t.vertices[:] for t in m.loop_triangles],np.int32)
    uv=np.zeros((len(m.vertices),2),np.float32)
    for l in m.loops: uv[l.vertex_index]=m.uv_layers[0].data[l.index].uv
    o[n+'_uv']=uv
    # weights to the eye bones / names
    if n!='x':
        w=np.zeros((len(a.data.vertices),len(a.vertex_groups)),np.float32)
        for v in a.data.vertices:
            for g in v.groups: w[v.index,g.group]=g.weight
        o[n+'_w']=w;o[n+'_g']=np.array([g.name for g in a.vertex_groups])
np.savez('horse_src.npz',**o)
for i in bpy.data.images: 
    i.filepath_raw=f'/opt/raw/obj/h_{i.name}.png';i.file_format='PNG';i.save()
w=o['Sphere_0_w'];print([ (o['Sphere_0_g'][k],w[:,k].max()) for k in np.where(w.max(0)>.1)[0]])
