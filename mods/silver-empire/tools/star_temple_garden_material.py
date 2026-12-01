import bpy,json,math,sys,itertools,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
from mathutils.kdtree import KDTree
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render,bounds
G=R/'models/star-temple/components/garden';O=G/'inspection/v001';O.mkdir(parents=True,exist_ok=True);T=G/'textures/v001';T.mkdir(parents=True,exist_ok=True)
save=G/'blender/star-temple-garden-working-v001.blend';save.parent.mkdir(parents=True,exist_ok=True);exp=G/'exports/star-temple-garden-v001.glb';exp.parent.mkdir(parents=True,exist_ok=True);assert not save.exists() and not exp.exists()
raw=G/'raw/candidate-001/pbr001'
for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(raw/'garden-studio-pbr.glb'));srcs=[o for o in bpy.data.objects if o.type=='MESH'];assert len(srcs)==1;src=srcs[0];src_report=audit(src)
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(raw/'studio-returned.blend'))
assert src_report['tris']==1832
with bpy.data.libraries.load(str(G/'inspection/prepared-003/garden-prepared.blend'),link=False) as (a,b):b.objects=['GEO-garden']
target=b.objects[0];bpy.context.scene.collection.objects.link(target);target.name='GEO-garden';bpy.context.view_layer.update()
points=[target.matrix_world@v.co for v in target.data.vertices];lo,hi=bounds(target);tc=(Vector(lo)+Vector(hi))/2
sp=[src.matrix_world@v.co for v in src.data.vertices];slo=Vector([min(v[i] for v in sp) for i in range(3)]);shi=Vector([max(v[i] for v in sp) for i in range(3)]);sc=(slo+shi)/2;scale=max(Vector(hi)-Vector(lo))/max(shi-slo)
kd=KDTree(len(points))
for i,p in enumerate(points):kd.insert(p,i)
kd.balance();best=None
for perm in itertools.permutations(range(3)):
 for signs in itertools.product((-1,1),repeat=3):
  rot=Matrix([[signs[i] if j==perm[i] else 0 for j in range(3)] for i in range(3)])
  if rot.determinant()<.5:continue
  near=[kd.find(rot@((p-sc)*scale)+tc) for p in sp];err=sum(n[2]**2 for n in near)/len(near)
  if best is None or err<best[0]:best=(err,rot,near)
err,rot,near=best;maxerr=max(n[2] for n in near);assert maxerr<1.6e-5,maxerr
def pkey(i):return tuple(round(float(c),7) for c in points[i])
skeys={i:pkey(n[1]) for i,n in enumerate(near)};tkeys={i:pkey(i) for i in range(len(points))}
src.data.calc_loop_triangles();target.data.calc_loop_triangles();assert src.data.uv_layers.active
us=src.data.uv_layers.active;ut=target.data.uv_layers.active;mapping={};deltas=[]
for tri in src.data.loop_triangles:
 keys=[skeys[i] for i in tri.vertices];assert len(set(keys))==3
 mapping.setdefault(tuple(sorted(keys)),[]).append({k:tuple(us.data[li].uv) for k,li in zip(keys,tri.loops)})
for tri in target.data.loop_triangles:
 keys=[tkeys[i] for i in tri.vertices];bucket=mapping[tuple(sorted(keys))]
 index=min(range(len(bucket)),key=lambda j:sum((ut.data[li].uv-Vector(bucket[j][k])).length_squared for k,li in zip(keys,tri.loops)))
 values=bucket.pop(index)
 for k,li in zip(keys,tri.loops):deltas.append((ut.data[li].uv-Vector(values[k])).length);ut.data[li].uv=values[k]
assert all(not x for x in mapping.values())
sm=src.data.materials[0];p=next(n for n in sm.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
def image_for(socket):
 n=socket.links[0].from_node
 if n.type=='TEX_IMAGE':return n.image
 if n.type=='NORMAL_MAP':return image_for(n.inputs['Color'])
 if n.type in ('SEPRGB','SEPARATE_COLOR'):return image_for(n.inputs[0])
 raise AssertionError('Unexpected source shader node '+n.type)
base=image_for(p.inputs['Base Color']);normal=image_for(p.inputs['Normal']);rm=image_for(p.inputs['Roughness']);assert rm==image_for(p.inputs['Metallic'])
assert min(base.size)==min(normal.size)==min(rm.size)==2048
source_images=[]
for role,im in [('basecolor',base),('normal',normal),('studio-metallic-roughness',rm)]:
 suffix='.jpg' if im.file_format=='JPEG' else '.png';dest=T/('garden-'+role+'-source'+suffix)
 assert im.packed_file;dest.write_bytes(bytes(im.packed_file.data));source_images.append({'role':role,'file':str(dest),'image':im.name,'size':list(im.size)})
data=np.empty(len(rm.pixels),dtype=np.float32);rm.pixels.foreach_get(data);data=data.reshape((-1,4))
def scalar_image(name,values):
 im=bpy.data.images.new(name,width=rm.size[0],height=rm.size[1],alpha=True);im.colorspace_settings.name='Non-Color';a=np.ones_like(data);a[:,:3]=values[:,None];im.pixels.foreach_set(a.ravel());im.filepath_raw=str(T/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
rough=scalar_image('garden-roughness-v001',np.maximum(data[:,1],.65));metal=scalar_image('garden-metallic-v001',data[:,2]*.12)
mat=bpy.data.materials.new('MAT-garden-ivory-green-v001');mat.use_nodes=True;nodes=mat.node_tree.nodes;links=mat.node_tree.links;pr=nodes.get('Principled BSDF');pr.inputs['Alpha'].default_value=1;pr.inputs['Emission Strength'].default_value=0
for role,im,dest in [('BaseColor',base,'Base Color'),('Roughness',rough,'Roughness'),('Metallic',metal,'Metallic')]:
 n=nodes.new('ShaderNodeTexImage');n.name='IMG-'+role;n.image=im;links.new(n.outputs['Color'],pr.inputs[dest])
nn=nodes.new('ShaderNodeTexImage');nn.name='IMG-Normal';nn.image=normal;nm=nodes.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.3;links.new(nn.outputs['Color'],nm.inputs['Color']);links.new(nm.outputs['Normal'],pr.inputs['Normal'])
target.data.materials.clear();target.data.materials.append(mat)
for o in list(bpy.data.objects):
 if o!=target:bpy.data.objects.remove(o,do_unlink=True)
bpy.context.view_layer.objects.active=target;target.select_set(True);bpy.ops.file.pack_all();a=audit(target);assert a['tris']==1832 and not a['boundary_edges'] and not a['nonmanifold_edges']
target['geometry_task']='4b9facc2-b8cf-4780-8c81-41bcbfb1c939';target['texture_asset']='900ded6e-3351-40bf-a654-3d18f56b6190'
bpy.ops.wm.save_as_mainfile(filepath=str(save));bpy.ops.export_scene.gltf(filepath=str(exp),export_format='GLB',use_selection=True,export_cameras=False,export_lights=False)
report={'source':src_report,'canonical':a,'alignment':{'rotation':[list(r) for r in rot],'uniform_scale':scale,'max_vertex_error':maxerr,'rms_vertex_error':math.sqrt(err),'triangles_matched':1832,'uv_max_delta':max(deltas)},'source_images':source_images,'policy':'Opaque, emission off; Studio G roughness floored at .65, B metallic multiplied by .12, Studio normal strength .3; original source maps retained','working':str(save),'export':str(exp)}
(O/'material-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8');render([target],O,'part',views=('upper','top','bottom','side','front'))
bpy.ops.wm.open_mainfile(filepath=str(R/'models/star-temple/blender/star-temple-assembly-wip-v009.blend'))
with bpy.data.libraries.load(str(save),link=False) as (a,b):b.objects=['GEO-garden']
target=b.objects[0];bpy.context.scene.collection.objects.link(target);fit=json.loads((G/'inspection/fit-001/fit.json').read_text());target.matrix_world=Matrix(fit['mount_matrix']);bpy.context.view_layer.update()
assembly=R/'models/star-temple/blender/star-temple-assembly-wip-v010.blend';assert not assembly.exists();bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly));report['assembly']=str(assembly);(O/'material-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
render([o for o in bpy.context.scene.objects if o.type=='MESH'],O,'assembly',views=('upper','top','side','bottom'))
print('GARDEN_MATERIAL_EXPORTED',json.dumps({'tris':a if isinstance(a,int) else 1832,'working':str(save),'assembly':str(assembly),'max_error':maxerr}),flush=True)
