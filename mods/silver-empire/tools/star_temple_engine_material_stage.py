"""Match the returned Studio mesh, transfer its UV/material to canonical closed geometry, and inspect."""
import bpy,json,math,sys,itertools,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
from mathutils.kdtree import KDTree
ROOT=Path(__file__).resolve().parents[1]
COMP=ROOT/'models/star-temple/components/engine'
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render,bounds
cfg=json.loads((COMP/'jobs/material-stage-request.json').read_text(encoding='utf-8-sig'))
stage=cfg['stage'];out=COMP/'inspection'/stage;out.mkdir(parents=True,exist_ok=True)
save=COMP/'blender'/('star-temple-engine-'+stage+'.blend')
assert not save.exists(), 'Never overwrite an inspected material stage'
src=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.get('stage')==stage)
src_report=audit(src)
with bpy.data.libraries.load(str(COMP/'blender/star-temple-engine-geometry-v001.blend'),link=False) as (a,b):b.objects=['GEO-engine']
target=b.objects[0];bpy.context.scene.collection.objects.link(target)
target.name='GEO-engine';bpy.context.view_layer.update()
points=[target.matrix_world@v.co for v in target.data.vertices]
lo,hi=bounds(target);tc=(Vector(lo)+Vector(hi))/2
sp=[src.matrix_world@v.co for v in src.data.vertices]
slo=Vector([min(v[i] for v in sp) for i in range(3)]);shi=Vector([max(v[i] for v in sp) for i in range(3)])
sc=(slo+shi)/2;scale=max(Vector(hi)-Vector(lo))/max(shi-slo)
kd=KDTree(len(points))
for i,p in enumerate(points):kd.insert(p,i)
kd.balance();best=None
for perm in itertools.permutations(range(3)):
    for signs in itertools.product((-1,1),repeat=3):
        R=Matrix([[signs[i] if j==perm[i] else 0 for j in range(3)] for i in range(3)])
        if R.determinant()<.5:continue
        transformed=[R@((p-sc)*scale)+tc for p in sp]
        near=[kd.find(p) for p in transformed]
        err=sum(r[2]**2 for r in near)/len(near)
        if best is None or err<best[0]:best=(err,R,near)
err,R,near=best;max_error=max(n[2] for n in near)
assert max_error<1.6e-5, 'Studio geometry differs from canonical source; inspect before transfer'
vmap={i:n[1] for i,n in enumerate(near)}
src.data.calc_loop_triangles();target.data.calc_loop_triangles()
assert len(src.data.loop_triangles)==len(target.data.loop_triangles)==636
assert src.data.uv_layers.active is not None
uvsrc=src.data.uv_layers.active;mapping={}
for tri in src.data.loop_triangles:
    ids=[vmap[v] for v in tri.vertices];key=tuple(sorted(ids))
    assert len(set(ids))==3 and key not in mapping
    mapping[key]=({vi:tuple(uvsrc.data[li].uv) for vi,li in zip(ids,tri.loops)},tri.material_index)
uv=target.data.uv_layers.active
uv_deltas=[]
for tri in target.data.loop_triangles:
    key=tuple(sorted(tri.vertices));values,mi=mapping.pop(key)
    for vi,li in zip(tri.vertices,tri.loops):
        uv_deltas.append((uv.data[li].uv-Vector(values[vi])).length)
        uv.data[li].uv=values[vi]
    target.data.polygons[tri.polygon_index].material_index=mi
assert not mapping
target.data.materials.clear()
for mat in src.data.materials:
    cp=mat.copy();cp.name='MAT-engine-Studio-'+stage
    target.data.materials.append(cp)
    if cp.use_nodes:
        for n in cp.node_tree.nodes:
            if n.type=='BSDF_PRINCIPLED':
                for lk in list(n.inputs['Alpha'].links):cp.node_tree.links.remove(lk)
                n.inputs['Alpha'].default_value=1
                n.inputs['Emission Strength'].default_value=0
target['source_task']='9825b045-e6b7-458b-91c0-4488e31f7f50'
target['texture_asset']='faaa1863-fc74-48c7-92c5-836350f3742d'
target['studio_stage']=stage
for o in list(bpy.context.scene.objects):
    if o!=target:bpy.data.objects.remove(o,do_unlink=True)
bpy.context.view_layer.objects.active=target;target.select_set(True)
bpy.ops.file.pack_all()
result=audit(target)
assert result['tris']==636 and result['boundary_edges']==0 and result['nonmanifold_edges']==0
report={'stage':stage,'returned':src_report,'canonical':result,'alignment':{'rotation':[list(row) for row in R],'uniform_scale':scale,'rms_vertex_error':math.sqrt(err),'max_vertex_error':max_error,'matched_triangles':636},'uv_max_delta_from_prepared':max(uv_deltas),'material_policy':'Studio material, alpha forced opaque and emission disabled as specified; no fabricated PBR maps','blend':str(save)}
(out/'material-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(save))
render([target],out,'material',views=('front','side','top','bottom','upper'),neutral=False)
print('F04_MATERIAL '+json.dumps({'stage':stage,'tris':result['tris'],'matched_triangles':636,'max_error':max_error,'blend':str(save)}))
