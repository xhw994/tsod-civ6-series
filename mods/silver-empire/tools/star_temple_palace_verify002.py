"""Fresh-process reopen, GLB round trip and assembly contact validation."""
import bpy,bmesh,json,sys,hashlib,struct
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
BASE=ROOT/'models/star-temple';COMP=BASE/'components/palace';OUT=COMP/'inspection/v002/verification';OUT.mkdir(parents=True,exist_ok=True)
production=json.loads((COMP/'inspection/v002/production-report.json').read_text())
WORK=Path(production['working_blend']);GLB=Path(production['export_glb']);ASSEMBLY=Path(production['assembly_blend'])
assert Path(bpy.data.filepath).resolve()==WORK.resolve() and len(bpy.context.scene.objects)==1
ob=bpy.data.objects['GEO-palace'];source=audit(ob)
assert source['tris']==6130 and len(source['components'])==1 and len(ob.data.materials)==1 and len(ob.data.uv_layers)==1
CHECKS=('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges')
for k in CHECKS:assert source[k]==0,k
assert max(abs(ob.matrix_world[i][j]-(1 if i==j else 0)) for i in range(4) for j in range(4))<1e-8
def shape_hash(obj):
    me=obj.data;me.calc_loop_triangles();tris=[]
    for t in me.loop_triangles:tris.append(sorted(tuple(round(float(x),6) for x in obj.matrix_world@me.vertices[i].co) for i in t.vertices))
    return hashlib.sha256(json.dumps(sorted(tris),separators=(',',':')).encode()).hexdigest()
def channels(obj):
    mat=obj.data.materials[0];p=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    def images(socket,seen=None):
        seen=set() if seen is None else seen;found=set()
        for link in socket.links:
            n=link.from_node
            if n in seen:continue
            seen.add(n)
            if n.type=='TEX_IMAGE' and n.image:found.add(n.image.name)
            else:
                for inp in n.inputs:found.update(images(inp,seen))
        return found
    result={name:sorted(images(p.inputs[name])) for name in ('Base Color','Roughness','Metallic','Normal')}
    assert all(result.values()),result
    return result
used={n.image for n in ob.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image}
assert len(used)==3 and all(im.packed_file and tuple(im.size)==(2048,2048) for im in used)
source_hash=shape_hash(ob);source_channels=channels(ob)
render([ob],OUT,'blend-reopen',views=('top','upper'))
data=GLB.read_bytes();magic,version,length=struct.unpack_from('<III',data,0);assert magic==0x46546c67 and version==2 and length==len(data)
size,typ=struct.unpack_from('<II',data,12);assert typ==0x4e4f534a
gltf=json.loads(data[20:20+size].decode())
assert len(gltf['meshes'])==1 and len(gltf['materials'])==1 and len(gltf.get('nodes',[]))==1
assert all('uri' not in b for b in gltf.get('buffers',[])) and all('bufferView' in i and 'uri' not in i for i in gltf['images'])
assert not gltf.get('animations') and not gltf.get('cameras') and not gltf.get('skins')
triangles=sum(gltf['accessors'][p['indices']]['count']//3 for m in gltf['meshes'] for p in m['primitives']);assert triangles==6130
normal_scale=gltf['materials'][0]['normalTexture'].get('scale',1);assert abs(normal_scale-.18)<1e-6
for old in list(bpy.data.objects):bpy.data.objects.remove(old,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(GLB),merge_vertices=True)
obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(obs)==1 and len(bpy.context.scene.objects)==1
rt=obs[0];roundtrip=audit(rt);assert roundtrip['tris']==source['tris']
assert max(abs(a-b) for a,b in zip(source['dimensions'],roundtrip['dimensions']))<1e-6
assert shape_hash(rt)==source_hash
# glTF may split vertices at UV or hard-normal corners. Check geometric closure
# on an unsaved diagnostic copy, without changing exported normals or UV seams.
for k in ('zero_area_faces','loose_vertices','loose_edges'):assert roundtrip[k]==0,k
diag=rt.copy();diag.data=rt.data.copy();bpy.context.scene.collection.objects.link(diag)
bm=bmesh.new();bm.from_mesh(diag.data)
boundary_verts={v for e in bm.edges if e.is_boundary for v in e.verts}
before_count=len(bm.verts)
bmesh.ops.remove_doubles(bm,verts=list(boundary_verts),dist=1e-7)
merged=before_count-len(bm.verts)
bm.to_mesh(diag.data);bm.free();diag.data.update()
geometric_roundtrip=audit(diag)
for k in CHECKS:assert geometric_roundtrip[k]==0,('geometric_roundtrip',k)
assert len(geometric_roundtrip['components'])==1 and geometric_roundtrip['tris']==6130
diag_mesh=diag.data;bpy.data.objects.remove(diag,do_unlink=True);bpy.data.meshes.remove(diag_mesh)
rt_channels=channels(rt);rt_images={n.image for m in rt.data.materials for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image}
assert len(rt_images)==3 and all(im.packed_file and tuple(im.size)==(2048,2048) for im in rt_images)
render([rt],OUT,'glb-reimport',views=('top','upper'))
bpy.ops.wm.open_mainfile(filepath=str(ASSEMBLY));assert len(bpy.context.scene.objects)==2
pal=bpy.data.objects['GEO-palace'];hull=bpy.data.objects['GEO-hull'];pa=audit(pal);hu=audit(hull)
assert pa['tris']==6130 and hu['tris']==4405 and hu['boundary_edges']==49
assert abs(pal.location.z-.1631248207092285)<1e-7
samples=[];inv=hull.matrix_world.inverted()
for x in [-.18,-.10,0,.10,.18]:
    for y in [-.17,-.08,0,.08,.17]:
        hit,p,n,face=hull.ray_cast(inv@Vector((x,y,2)),(inv.to_3x3()@Vector((0,0,-1))).normalized());assert hit
        z=(hull.matrix_world@p).z;samples.append({'x':x,'y':y,'deck_z':z,'embed':z-pal.location.z})
assert min(s['embed'] for s in samples)>0, 'Contact plane floats above deck'
hull_source=BASE/'blender/star-temple-hull-working-v02.blend';hull_hash=hashlib.sha256(hull_source.read_bytes()).hexdigest()
assert hull_hash=='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
report={'status':'passed','independent_process':True,'blend_reopen':source,'blend_channels':source_channels,'glb_roundtrip':roundtrip,'glb_channels':rt_channels,
        'glb_geometric_closure':{'method':'Unsaved diagnostic copy only: merge exported coincident boundary corners within 1e-7 normalized units. Actual GLB and its UV/normal seams unchanged.','merged_corners':merged,'audit':geometric_roundtrip},
        'geometry_shape_sha256':source_hash,'shape_matches_roundtrip':True,
        'glb_structure':{'meshes':1,'materials':1,'nodes':1,'triangles':triangles,'embedded_images':len(gltf['images']),'normal_scale':normal_scale,'external_dependencies':[]},
        'assembly':{'file':str(ASSEMBLY),'objects':2,'palace':pa,'hull':hu,'total_tris':10535,'deck_contact_samples':samples,'embed_min':min(s['embed'] for s in samples),'embed_max':max(s['embed'] for s in samples)},
        'hull_source_sha256_unchanged':hull_hash,'file_hashes':{str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in (WORK,GLB,ASSEMBLY)},
        'limitations':['Approved hull retains its 49 localized boundary edges.','Relative units; bow/stern and metric scale not assigned.','Civ6 host skeleton, CN6/FGX and game validation remain outside this stage.']}
(OUT/'final-verification.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_VERIFIED '+json.dumps({'status':'passed','tris':6130,'assembly_tris':10535,'images':3,'hull_unchanged':True}))
