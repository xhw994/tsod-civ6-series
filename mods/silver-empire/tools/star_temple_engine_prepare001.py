"""Close one rear opening and two diagnosed tiny brace slits, then orient/UV only F04."""
import bpy,bmesh,json,math,sys,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
COMP=ROOT/'models/star-temple/components/engine'
OUT=COMP/'inspection/geometry-v001';OUT.mkdir(parents=True,exist_ok=True)
BLEND=COMP/'blender/star-temple-engine-geometry-v001.blend'
GLB=COMP/'raw/candidate-001/engine-prepared-for-studio-texture.glb'
assert not BLEND.exists() and not GLB.exists(), 'Prepared candidate exists; do not overwrite'
o=next(o for o in bpy.context.scene.objects if o.type=='MESH' and o.get('component')=='F04')
before=audit(o)
bm=bmesh.new();bm.from_mesh(o.data)
edges=[e for e in bm.edges if e.is_boundary]
vs={v for e in edges for v in e.verts}
assert len(edges)==46 and len(vs)==46
assert all(sum(e.is_boundary for e in v.link_edges)==2 for v in vs), 'Boundary must be a simple cycle'
remaining=set(edges);loops=[]
while remaining:
    seed=next(iter(remaining));group={seed};todo=[seed]
    while todo:
        edge=todo.pop()
        for v in edge.verts:
            for other in v.link_edges:
                if other in remaining and other not in group:
                    group.add(other);todo.append(other)
    remaining-=group;loops.append(list(group))
loops.sort(key=len,reverse=True)
assert [len(g) for g in loops]==[38,4,4], 'Unexpected opening structure: review diagnosis first'
rear_vs={v for e in loops[0] for v in e.verts}
ys=[v.co.y for v in rear_vs]
assert max(ys)-min(ys)<1e-6, 'Only the planar rear opening may be capped'
back_y=sum(ys)/len(ys)
assert back_y>0 and all(v.co.y<=back_y+1e-6 for v in bm.verts)
for group in loops:
    new=bmesh.ops.holes_fill(bm,edges=group,sides=0)['faces']
    assert len(new)==1
    bmesh.ops.triangulate(bm,faces=new,ngon_method='BEAUTY')
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(o.data);bm.free();o.data.update()
for p in o.data.polygons:
    if p.normal.y>.99:p.use_smooth=False
diameter=before['dimensions'][0]
s=.160/diameter
centre_z=(before['bbox_min'][2]+before['bbox_max'][2])/2
for v in o.data.vertices:
    x,y,z=v.co
    v.co=(x*s,(z-centre_z)*s,(back_y-y)*s)
o.matrix_world=Matrix.Identity(4);o.name='GEO-engine'
o.data.name='MESH-engine-tripo001-rear-cap-uv001'
for other in list(bpy.context.scene.objects):
    if other!=o:bpy.data.objects.remove(other,do_unlink=True)
bpy.context.view_layer.objects.active=o;o.select_set(True)
# No source UV existed. A single, explicit unwrap is done before Studio texturing.
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.025)
bpy.ops.object.mode_set(mode='OBJECT')
assert len(o.data.uv_layers)==1
o.data.uv_layers.active.name='UVMap'
after=audit(o)
assert after['boundary_edges']==0 and after['nonmanifold_edges']==0
assert after['zero_area_faces']==0 and after['loose_vertices']==0 and after['loose_edges']==0
assert after['signed_volume_local']>0 and 500<=after['tris']<=650
assert len(after['components'])==1
o['source_task']='9825b045-e6b7-458b-91c0-4488e31f7f50'
o['modifications']='One planar rear cap and two local four-edge brace slits; rigid orientation, uniform scale and first UV unwrap'
o['local_axes']='XY disk plane; +Z outward face; origin closed rear plane centre'
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True,export_yup=True)
report={'before':before,'after':after,'rear_boundary_edges':38,'local_brace_slits':[4,4],'rear_planarity_error':max(ys)-min(ys),'source_to_local':'x=X*s, y=(Z-centre_z)*s, z=(back_y-Y)*s','source_to_local_scale':s,'source_back_y':back_y,'source_centre_z':centre_z,'geometry_changes':'Filled one verified planar rear opening and two separately traced four-edge brace slits; all original 596 triangles and vertices retained','uv_source':'New Blender smart projection; no source UV existed','blend':str(BLEND),'glb':str(GLB),'glb_sha256':hashlib.sha256(GLB.read_bytes()).hexdigest()}
(OUT/'preparation-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
render([o],OUT,'prepared',views=('front','side','top','bottom','upper'),neutral=True)
print('F04_PREPARED '+json.dumps({'tris':after['tris'],'boundary':after['boundary_edges'],'dimensions':after['dimensions'],'blend':str(BLEND),'texture_input':str(GLB)}))
