import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Matrix
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
BASE=R/'models/star-temple';O=BASE/'inspection/cleanup-v003';ASSEMBLY=BASE/'blender/star-temple-assembly-wip-v009.blend'
assert not (O/'exports.json').exists()
rows=[]
for slug,name,version in [('hull','GEO-hull','v03'),('palace','GEO-palace','v005'),('engine','GEO-engine-01','v002')]:
 bpy.ops.wm.open_mainfile(filepath=str(ASSEMBLY));ob=bpy.data.objects[name]
 for o in list(bpy.data.objects):
  if o!=ob:bpy.data.objects.remove(o,do_unlink=True)
 ob.matrix_world=Matrix.Identity(4);ob.hide_render=False;ob.hide_set(False);ob.name='GEO-'+slug
 d=BASE if slug=='hull' else BASE/'components'/slug
 work=d/'blender'/('star-temple-'+slug+'-working-'+version+'.blend');exp=d/'exports'/('star-temple-'+slug+'-'+version+'.glb');tex=d/'textures'/version
 work.parent.mkdir(parents=True,exist_ok=True);exp.parent.mkdir(parents=True,exist_ok=True);tex.mkdir(parents=True,exist_ok=True)
 assert not work.exists() and not exp.exists()
 images=set(n.image for m in ob.data.materials if m and m.use_nodes for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
 extracted=[]
 for im in images:
  suffix=Path(im.filepath).suffix or '.png';p=tex/(im.name.replace('/','_').replace('\\','_')+suffix)
  if im.packed_file:p.write_bytes(bytes(im.packed_file.data))
  else:im.save_render(str(p))
  extracted.append(str(p))
 bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(work))
 bpy.ops.export_scene.gltf(filepath=str(exp),export_format='GLB',use_selection=True,export_apply=True,export_cameras=False,export_lights=False)
 rows.append({'slug':slug,'working':str(work),'export':str(exp),'textures':extracted,'audit':audit(ob),'sha256':{str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in (work,exp)}})
 if slug=='engine':render([ob],O,'engine',views=('bottom','upper','side'))
(O/'exports.json').write_text(json.dumps({'assembly':str(ASSEMBLY),'parts':rows,'credits':0},indent=2),encoding='utf-8')
print('EXPORTED_CLEANUP',json.dumps([{'slug':x['slug'],'tris':x['audit']['tris']} for x in rows]),flush=True)
