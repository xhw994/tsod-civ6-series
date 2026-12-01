"""Independent reopen plus GLB round-trip verification; never save over source."""
import bpy
import bmesh
import json
import hashlib
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'models/star-temple/inspection/v02'
ob=bpy.data.objects['GEO-hull'];me=ob.data;me.calc_loop_triangles()
assert len([o for o in bpy.context.scene.objects if o.type=='MESH'])==1
assert len(bpy.context.scene.objects)==1
h=hashlib.sha256()
for v in me.vertices:h.update(struct.pack('<3f',*v.co))
for p in me.polygons:
    h.update(struct.pack('<I',len(p.vertices)))
    for i in p.vertices:h.update(struct.pack('<I',i))
uvh=hashlib.sha256()
for uv in me.uv_layers[0].data:uvh.update(struct.pack('<2f',*uv.uv))
prior=json.loads((OUT/'material-pass-report.json').read_text(encoding='utf-8'))
assert h.hexdigest()==prior['geometry_sha256']
assert uvh.hexdigest()==prior['uv_sha256']
assert len(me.vertices)==2223 and len(me.loop_triangles)==4405
assert len(me.materials)==1 and me.materials[0].name=='MAT-hull-ivory-silver-v02'
images=[n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
assert len(images)==4 and all(im.packed_file and tuple(im.size)==(2048,2048) for im in images)
bm=bmesh.new();bm.from_mesh(me)
diag={'boundary_edges':sum(e.is_boundary for e in bm.edges),'non_manifold_edges':sum(not e.is_manifold for e in bm.edges),
 'loose_vertices':sum(not v.link_edges for v in bm.verts),'loose_edges':sum(not e.link_faces for e in bm.edges),
 'zero_area_faces':sum(f.calc_area()<1e-12 for f in bm.faces),'signed_volume_open_mesh_estimate':bm.calc_volume(signed=True)}
assert diag['boundary_edges']==49 and diag['non_manifold_edges']==49 and diag['loose_vertices']==0
bm.free()
baseline=json.loads((OUT/'preserved-source-hashes.json').read_text(encoding='utf-8-sig'))
preserved=[]
for entry in baseline:
    actual=hashlib.sha256(Path(entry['Path']).read_bytes()).hexdigest()
    assert actual.lower()==entry['SHA256'].lower(),entry['Path']
    preserved.append({'path':entry['Path'],'sha256_unchanged':True})
expected_dims=list(ob.dimensions)
scene=bpy.data.scenes.new('QC-GLB-roundtrip')
bpy.context.window.scene=scene
glb=ROOT/'models/star-temple/exports/star-temple-hull-v02.glb'
bpy.ops.import_scene.gltf(filepath=str(glb))
imported=[o for o in scene.objects if o.type=='MESH'];assert len(imported)==1
rt=imported[0];rt.data.calc_loop_triangles()
assert len(rt.data.loop_triangles)==4405
assert max(abs(a-b) for a,b in zip(expected_dims,rt.dimensions))<1e-6
assert len(rt.data.materials)==1
rt_images=[n.image for n in rt.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
assert rt_images and all(tuple(im.size)==(2048,2048) for im in rt_images)
report={'status':'passed','independently_reopened':True,'object':'GEO-hull','vertices':2223,'triangles':4405,
 'dimensions_xyz':expected_dims,'geometry_sha256':h.hexdigest(),'uv_sha256':uvh.hexdigest(),
 'geometry_uv_unchanged':True,'used_materials':1,'packed_used_maps':4,'map_size':[2048,2048],
 'diagnostics':diag,'preserved_sources':preserved,
 'glb_roundtrip':{'passed':True,'triangles':4405,'dimension_tolerance':1e-6,'materials':1,'texture_nodes':len(rt_images)},
 'limitations':['49 localized boundary edges remain; not watertight','Normalized imported units; actual meter scale unresolved',
 'No Civ6 CN6/FGX/SDK conversion or game test','Other components remain image references; no Studio credits spent in this pass']}
(OUT/'final-verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print('HEADLESS '+json.dumps({'status':'passed','report':str(OUT/'final-verification.json'),'boundary_edges_remaining':49,'glb_roundtrip':True}))
