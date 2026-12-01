"""Fresh-process reopen, portable GLB round trip, source fingerprints, and assembly interference checks."""
import bpy,bmesh,json,sys,hashlib,struct,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'models/star-temple';COMP=BASE/'components/engine';OUT=COMP/'inspection/v001'
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
prod=json.loads((OUT/'production-report.json').read_text(encoding='utf-8'))
WORK=Path(prod['working_blend']);GLB=Path(prod['export_glb']);ASSEMBLY=Path(prod['assembly_blend'])
HULL=BASE/'blender/star-temple-hull-working-v02.blend';EXPECTED='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
assert not (OUT/'verification.json').exists(), 'Read the existing verification instead of overwriting it'
assert Path(bpy.data.filepath).resolve()==WORK.resolve()
def sha(p):return hashlib.sha256(Path(p).read_bytes()).hexdigest()
def signature(o):
    h=hashlib.sha256()
    for v in o.data.vertices:h.update(struct.pack('<3f',*v.co))
    for p in o.data.polygons:h.update(struct.pack('<I',len(p.vertices)));h.update(struct.pack('<'+'I'*len(p.vertices),*p.vertices))
    return h.hexdigest()
assert len(bpy.context.scene.objects)==1
o=bpy.data.objects['GEO-engine'];source=audit(o);source_geom=signature(o)
assert source['tris']==636 and len(source['components'])==1
assert source['boundary_edges']==source['nonmanifold_edges']==source['inconsistent_manifold_edges']==source['zero_area_faces']==source['loose_vertices']==source['loose_edges']==0
assert source['signed_volume_local']>0 and len(o.data.materials)==1 and len(o.data.uv_layers)==1
assert abs(source['bbox_min'][2])<1e-7
assert all(abs(o.matrix_world[i][j]-(1 if i==j else 0))<1e-7 for i in range(4) for j in range(4))
mat=o.data.materials[0];imgs={n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image}
assert len(imgs)==4 and all(im.packed_file and tuple(im.size)==(2048,2048) for im in imgs)
image_inventory=[{'name':im.name,'packed':bool(im.packed_file),'size':list(im.size),'colorspace':im.colorspace_settings.name,'filepath':im.filepath} for im in imgs]
bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
assert not bs.inputs['Alpha'].is_linked and bs.inputs['Alpha'].default_value==1 and bs.inputs['Emission Strength'].default_value==0
assert all(bs.inputs[n].is_linked for n in ('Base Color','Roughness','Metallic','Normal'))
assert not bpy.data.libraries
uv=o.data.uv_layers.active
uv_zero=0
for t in o.data.loop_triangles:
    a,b,c=[uv.data[li].uv for li in t.loops]
    if abs((b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x))<1e-12:uv_zero+=1

binary=GLB.read_bytes();magic,version,total=struct.unpack_from('<4sII',binary,0)
assert magic==b'glTF' and version==2 and total==len(binary)
length,ctype=struct.unpack_from('<II',binary,12);assert ctype==0x4e4f534a
gltf=json.loads(binary[20:20+length].decode('utf-8'))
assert len(gltf['meshes'])==1 and len(gltf['materials'])==1 and not gltf.get('cameras')
assert len([n for n in gltf['nodes'] if 'mesh' in n])==1
assert all('uri' not in b for b in gltf['buffers'])
assert len(gltf['images'])==3 and all('bufferView' in im and 'uri' not in im for im in gltf['images'])
assert gltf['materials'][0].get('alphaMode','OPAQUE')=='OPAQUE'
assert abs(gltf['materials'][0]['normalTexture'].get('scale',1)-.25)<1e-6
gltf_tris=sum(gltf['accessors'][p['indices']]['count']//3 for m in gltf['meshes'] for p in m['primitives'])
assert gltf_tris==636
for ob in list(bpy.context.scene.objects):bpy.data.objects.remove(ob,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(GLB))
obs=list(bpy.context.scene.objects);assert len(obs)==1 and obs[0].type=='MESH'
rt=obs[0];raw_roundtrip=audit(rt)
assert raw_roundtrip['tris']==636 and len(rt.data.materials)==1
errors=[abs(raw_roundtrip['dimensions'][i]-source['dimensions'][i]) for i in range(3)];assert max(errors)<1e-6
for i in range(4):
    for j in range(4):assert abs(rt.matrix_world[i][j]-(1 if i==j else 0))<1e-6
assert abs(raw_roundtrip['bbox_min'][2])<1e-6
rt_imgs={n.image for n in rt.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image}
assert len(rt_imgs)==3 and all(im.packed_file and tuple(im.size)==(2048,2048) for im in rt_imgs)
# glTF intentionally splits positions at UV/normal seams. Merge only an expendable diagnostic copy.
diag=rt.copy();diag.data=rt.data.copy();bpy.context.scene.collection.objects.link(diag)
bm=bmesh.new();bm.from_mesh(diag.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-8);bm.to_mesh(diag.data);bm.free();diag.data.update()
logical=audit(diag)
assert logical['vertices']==320 and logical['tris']==636 and logical['boundary_edges']==logical['nonmanifold_edges']==logical['zero_area_faces']==0 and logical['signed_volume_local']>0
dm=diag.data;bpy.data.objects.remove(diag,do_unlink=True);bpy.data.meshes.remove(dm)
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'roundtrip-import.blend'))
render([rt],OUT,'roundtrip',views=('front','side','top','bottom','upper'),neutral=False)

bpy.ops.wm.open_mainfile(filepath=str(ASSEMBLY))
meshes=[ob for ob in bpy.context.scene.objects if ob.type=='MESH'];assert len(meshes)==8 and len(bpy.context.scene.objects)==8
hull=bpy.data.objects['GEO-hull'];palace=bpy.data.objects['GEO-palace'];engines=[bpy.data.objects['GEO-engine-%02d'%i] for i in range(1,7)]
assert len({e.data.as_pointer() for e in engines})==1 and all(e.data==engines[0].data for e in engines)
assert all(e.data.materials[0]==engines[0].data.materials[0] for e in engines)
assert all(signature(e)==source_geom for e in engines)
assert all((e.matrix_world.to_3x3()@Vector((0,0,1))).dot(Vector((0,0,-1)))>.9999 for e in engines)
counts=[audit(ob)['tris'] for ob in meshes];assert sum(counts)==14351
assert sum(audit(e)['tris'] for e in engines)==3816
with bpy.data.libraries.load(str(HULL),link=False) as (src,dst):dst.objects=['GEO-hull']
href=dst.objects[0]
assert signature(hull)==signature(href) and audit(hull)['uv_layers']==audit(href)['uv_layers']
with bpy.data.libraries.load(prod['assembly_base'],link=False) as (src,dst):dst.objects=['GEO-palace']
pref=dst.objects[0]
assert signature(palace)==signature(pref) and audit(palace)['uv_layers']==audit(pref)['uv_layers']
assert audit(hull)['boundary_edges']==49
def bvh(ob):
    ob.data.calc_loop_triangles()
    return BVHTree.FromPolygons([ob.matrix_world@v.co for v in ob.data.vertices],[list(t.vertices) for t in ob.data.loop_triangles],all_triangles=True)
trees={ob.name:bvh(ob) for ob in meshes};pair_results=[]
for i,a in enumerate(engines):
    for b in engines[:i]:
        n=len(trees[a.name].overlap(trees[b.name]));assert n==0
        pair_results.append({'a':a.name,'b':b.name,'triangle_intersections':n})
    assert not trees[a.name].overlap(trees[palace.name])
hinv=hull.matrix_world.inverted();contacts=[]
for e,fit in zip(engines,prod['mount_fits']):
    for i in range(4):
        for j in range(4):assert abs(e.matrix_world[i][j]-fit['matrix_world'][i][j])<1e-7
    inv=e.matrix_world.inverted();clears=[]
    for s in fit['samples']:
        if s['radius']>.035001:continue
        x,y=s['x'],s['y']
        ok,hp,hn,hf=hull.ray_cast(hinv@Vector((x,y,-1)),(hinv.to_3x3()@Vector((0,0,1))).normalized());assert ok
        ok,ep,en,ef=e.ray_cast(inv@Vector((x,y,-1)),(inv.to_3x3()@Vector((0,0,1))).normalized());assert ok
        clears.append((hull.matrix_world@hp).z-(e.matrix_world@ep).z)
    assert min(clears)>.0035
    contacts.append({'name':e.name,'core_min_clearance':min(clears),'centre_embed':fit['centre_embed'],'hull_triangle_intersections':len(trees[e.name].overlap(trees[hull.name])),'intersection_policy':'intentional rear housing installation; blue face independently outside hull'})
render(meshes,OUT,'assembly-reopened',views=('bottom','upper'),neutral=False)
# Fixed lower three-quarter view for assembly installation inspection.
scene=bpy.context.scene;qc=bpy.data.collections.new('QC_LOWER_TEMP');scene.collection.children.link(qc)
target=Vector((0,0,.18))
for name,loc,power,size in [('lower-key',(.7,-.8,-1.3),80,1.0),('upper-fill',(-.8,.4,1.4),45,1.1)]:
    d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size
    ob=bpy.data.objects.new(name,d);qc.objects.link(ob);ob.location=loc;ob.rotation_euler=(target-ob.location).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('lower-qc');cd.type='ORTHO';cd.ortho_scale=1.30
cam=bpy.data.objects.new('lower-qc',cd);qc.objects.link(cam);cam.location=(1.1,-1.45,-1.1);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();scene.camera=cam
scene.render.filepath=str(OUT/'assembly-lower.png');bpy.ops.render.render(write_still=True)
for ob in list(qc.objects):bpy.data.objects.remove(ob,do_unlink=True)
bpy.data.collections.remove(qc);scene.camera=None
assert sha(HULL)==EXPECTED and sha(prod['assembly_base'])==prod['assembly_base_sha256']
files=[WORK,GLB,ASSEMBLY]+[Path(t['file']) for t in prod['textures']]
result={'status':'passed','part':source,'part_geometry_sha256':source_geom,'uv_zero_area_triangles':uv_zero,'used_images':image_inventory,'external_libraries':0,'working_images_packed':True,'glb':{'triangles':gltf_tris,'meshes':1,'materials':1,'embedded_images':gltf['images'],'external_uris':0,'normal_scale':.25,'alpha_mode':'OPAQUE'},'roundtrip':{'raw_import':raw_roundtrip,'diagnostic_exact_position_merge_tolerance':1e-8,'logical_mesh':logical,'axis_dimension_errors':errors,'actual_used_images':3,'preview_prefix':'roundtrip'},'assembly':{'file':str(ASSEMBLY),'mesh_objects':8,'engine_instances':6,'shared_engine_meshes':1,'six_engine_tris':3816,'total_tris':14351,'engine_pair_tests':pair_results,'mount_contacts':contacts,'hull_geometry_sha256':signature(hull),'hull_matches_readonly_source':True,'hull_boundary_edges_unchanged':49,'palace_matches_existing_default':True},'hull_source_sha256_after':EXPECTED,'delivery_sha256':{str(p):sha(p) for p in files}}
(OUT/'verification.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
print('F04_VERIFIED '+json.dumps({'status':'passed','tris':636,'six_tris':3816,'assembly_tris':14351,'glb_images':3,'hull_unchanged':True,'min_core_clearance':min(c['core_min_clearance'] for c in contacts)}))
