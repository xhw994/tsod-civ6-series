import bpy,json,sys
from pathlib import Path
from mathutils import Matrix
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
G=R/'models/star-temple/components/garden';O=G/'inspection/v002';O.mkdir(parents=True,exist_ok=True)
save=G/'blender/star-temple-garden-working-v002.blend';exp=G/'exports/star-temple-garden-v002.glb';assembly=R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend'
assert not save.exists() and not exp.exists() and not assembly.exists()
bpy.ops.wm.open_mainfile(filepath=str(G/'inspection/trial-floor/garden-trial.blend'))
ob=next(o for o in bpy.context.scene.objects if o.type=='MESH');ob.name='GEO-garden';ob.data.name='MESH-garden-v002'
a=audit(ob);assert a['tris']==1832 and not a['boundary_edges'] and not a['nonmanifold_edges'] and not a['zero_area_faces']
bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(save));bpy.ops.export_scene.gltf(filepath=str(exp),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
report={'working':str(save),'export':str(exp),'audit':a,'geometry_changes':'recess concealed inner base deck only, retaining bed overlay, UV topology, material and pavilion; see trial-floor/audit.json','rejected':'trial-plate removed entire bed overlay and degraded colour separation; not selected'}
(O/'export-report.json').write_text(json.dumps(report,indent=2));render([ob],O,'part',views=('upper','top','side','bottom'))
bpy.ops.wm.open_mainfile(filepath=str(R/'models/star-temple/blender/star-temple-assembly-wip-v009.blend'))
with bpy.data.libraries.load(str(save),link=False) as (a,b):
 assert 'GEO-garden' in a.objects
 b.objects=['GEO-garden']
ob=b.objects[0];bpy.context.scene.collection.objects.link(ob);fit=json.loads((G/'inspection/fit-001/fit.json').read_text());ob.matrix_world=Matrix(fit['mount_matrix']);bpy.context.view_layer.update()
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly));report['assembly']=str(assembly);(O/'export-report.json').write_text(json.dumps(report,indent=2))
render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'assembly',views=('upper','top','side','bottom'))
print('GARDEN_FINALIZED',str(assembly),flush=True)
