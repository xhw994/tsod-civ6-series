"""Selected F03: preserve source UVs, flatten hidden interface, normalize, export."""
import bpy,json,sys,hashlib,struct,os
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,bounds,render
BASE=ROOT/'models/star-temple';COMP=BASE/'components/palace';RAW=COMP/'raw/candidate-002/pbr-001'
OUT=COMP/'inspection/v001';TEX=COMP/'textures/v001';WORK=COMP/'blender/star-temple-palace-working-v001.blend';GLB=COMP/'exports/star-temple-palace-v001.glb'
for p in (OUT,TEX,WORK.parent,GLB.parent):p.mkdir(parents=True,exist_ok=True)
assert not WORK.exists() and not GLB.exists(), 'Do not overwrite a delivery version'
for ob in list(bpy.data.objects):bpy.data.objects.remove(ob,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(RAW/'studio-pbr.glb'),merge_vertices=True)
obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1
ob=obs[0];ob.name='GEO-palace';ob.data.name='MESH-palace-v001'
coll=bpy.data.collections.new('COL_Geo-Palace');bpy.context.scene.collection.children.link(coll)
for c in list(ob.users_collection):c.objects.unlink(ob)
coll.objects.link(ob)
report={'source':str(RAW/'studio-pbr.glb'),'source_sha256':hashlib.sha256((RAW/'studio-pbr.glb').read_bytes()).hexdigest(),
        'import_options':{'merge_vertices':True,'purpose':'glTF vertices split by UV seams reunited by importer; UV corners retained'},'before':audit(ob)}
assert report['before']['tris']==6130
assert report['before']['boundary_edges']==0 and report['before']['nonmanifold_edges']==0
assert len(ob.data.uv_layers)==1
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'before-interface.blend'))
me=ob.data;mw=ob.matrix_world.copy()
for v in me.vertices:v.co=mw@v.co
ob.matrix_world=Matrix.Identity(4);me.update();bpy.context.view_layer.update()
lo,hi=bounds(ob)
floor={i for p in me.polygons if p.normal.z<-.9 and p.center.z<lo[2]+.02 for i in p.vertices}
move={i:me.vertices[i].co.z-lo[2] for i in floor}
for i in floor:me.vertices[i].co.z=lo[2]
me.update()
spec=json.loads((BASE/'assembly-spec.json').read_text())['components']['F03']
lo,hi=bounds(ob);dims=Vector(hi)-Vector(lo)
s=min(spec['target_xyz'][i]/dims[i] for i in range(3));center=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]))
for v in me.vertices:v.co=(v.co-center)*s
me.update();bpy.context.view_layer.update()
ob['source_studio_model_id']='dd2c7f2f-2d6c-4779-9737-65c79101ccff'
ob['candidate']='candidate-002';ob['component']='F03';ob['units']='hull-normalized'
ob['assembly_mount_xyz']=spec['mount_origin_world']
report['interface']={'floor_vertices_projected':len(floor),'max_source_move':max(move.values()),'max_normalized_move':max(move.values())*s,
                     'floor_z':0,'floor_flatness':max(me.vertices[i].co.z for i in floor)-min(me.vertices[i].co.z for i in floor),
                     'uniform_scale':s,'source_bbox_centre_bottom':list(center),'mount_origin_world':spec['mount_origin_world'],
                     'assembly_matrix':[[1,0,0,spec['mount_origin_world'][0]],[0,1,0,spec['mount_origin_world'][1]],[0,0,1,spec['mount_origin_world'][2]],[0,0,0,1]]}
report['after']=audit(ob)
assert report['after']['uv_layers']==report['before']['uv_layers'], 'UVs changed during interface normalization'
for key in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges'):assert report['after'][key]==0,(key,report['after'][key])
assert len(report['after']['components'])==1 and report['after']['signed_volume_local']>0
assert report['after']['tris']==6130
report['textures']=[]
used_images={n.image for mat in me.materials if mat and mat.use_nodes for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image}
for im in sorted(used_images,key=lambda i:i.name):
    assert im.packed_file and tuple(im.size)==(2048,2048),(im.name,list(im.size))
    raw=bytes(im.packed_file.data)
    suffix='.png' if raw.startswith(b'\x89PNG') else '.jpg' if raw.startswith(b'\xff\xd8') else Path(im.filepath).suffix
    p=TEX/(Path(im.name).stem+suffix);p.write_bytes(raw)
    im.filepath='//'+os.path.relpath(p,WORK.parent).replace('\\','/')
    report['textures'].append({'image':im.name,'path':str(p),'sha256':hashlib.sha256(raw).hexdigest(),'size':list(im.size),'source':'Tripo Studio PBR/Texture','packed':True})
assert len(used_images)>=3, 'PBR maps must be real linked image nodes'
for mat in me.materials:
    if mat:mat.name='MAT-palace-ivory-green-v001'
# Remove inactive data from earlier received scenes; active images stay packed.
for collection in (bpy.data.meshes,bpy.data.materials,bpy.data.images):
    for item in list(collection):
        if item.users==0:collection.remove(item)
for a in bpy.context.screen.areas if bpy.context.screen else []:
    if a.type=='VIEW_3D':
        a.spaces.active.shading.type='MATERIAL';a.spaces.active.region_3d.view_distance=.8
        a.spaces.active.region_3d.view_location=Vector((0,0,.13))
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(WORK))
props=set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys());assert {'filepath','export_format','use_selection'}<=props
for o in bpy.context.view_layer.objects:o.select_set(o==ob)
bpy.context.view_layer.objects.active=ob
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True)
report['working_blend']=str(WORK);report['export_glb']=str(GLB)
render([ob],OUT,'material',views=('top','bottom','front','side','upper'))
render([ob],OUT,'neutral',views=('top','bottom','front','side','upper'),neutral=True)
with bpy.data.libraries.load(str(BASE/'blender/star-temple-hull-working-v02.blend'),link=False) as (src,dst):dst.objects=['GEO-hull']
hull=dst.objects[0];ref=bpy.data.collections.new('COL_Reference-Hull-v02-READONLY');bpy.context.scene.collection.children.link(ref);ref.objects.link(hull)
hull['readonly_reference']=True;ref['source_sha256']='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
ob.location=spec['mount_origin_world'];bpy.context.view_layer.update()
report['assembly_palace']=audit(ob);report['assembly_hull']=audit(hull)
assert report['assembly_hull']['tris']==4405 and report['assembly_hull']['boundary_edges']==49
for i in range(1,1000):
    assembly=BASE/('blender/star-temple-assembly-wip-v%03d.blend'%i)
    if not assembly.exists():break
assert not assembly.exists()
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
report['assembly_blend']=str(assembly);report['assembly_total_tris']=6130+4405
render([ob,hull],OUT,'assembly-material',views=('top','front','side','upper'))
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_FINISH '+json.dumps({'tris':6130,'images':len(used_images),'work':str(WORK),'assembly':str(assembly),'glb':str(GLB)}))
