"""Directed material correction only: matte ivory, restrained normal detail."""
import bpy,json,sys,hashlib,shutil
import numpy as np
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
BASE=ROOT/'models/star-temple';COMP=BASE/'components/palace';OUT=COMP/'inspection/v002';TEX=COMP/'textures/v002'
WORK=COMP/'blender/star-temple-palace-working-v002.blend';GLB=COMP/'exports/star-temple-palace-v002.glb'
OUT.mkdir(parents=True,exist_ok=True);TEX.mkdir(parents=True,exist_ok=True)
assert not WORK.exists() and not GLB.exists()
ob=bpy.data.objects['GEO-palace'];before=audit(ob);mat=ob.data.materials[0]
nodes=mat.node_tree.nodes;rm=next(n for n in nodes if n.type=='TEX_IMAGE' and n.image and '_rm' in n.image.name)
src=rm.image;w,h=src.size;pixels=np.empty(w*h*4,dtype=np.float32);src.pixels.foreach_get(pixels);arr=pixels.reshape(h,w,4)
new=arr.copy();new[:,:,1]=np.clip(.68+.25*(arr[:,:,1]-.5),.56,.78);new[:,:,2]=np.clip(arr[:,:,2]*.25,0,.25)
def save_img(name,rgba,path):
    im=bpy.data.images.new(name,width=w,height=h,alpha=True);im.colorspace_settings.name='Non-Color'
    im.pixels.foreach_set(np.ascontiguousarray(rgba,dtype=np.float32).ravel());im.filepath_raw=str(path);im.file_format='PNG';im.save();im.pack();return im
newrm=save_img('palace-rm-v002',new,TEX/'palace-rm-v002.png');rm.image=newrm
for channel,name in [(1,'roughness'),(2,'metallic')]:
    rgba=np.ones_like(new);rgba[:,:,:3]=new[:,:,channel:channel+1]
    save_img('palace-'+name+'-v002',rgba,TEX/('palace-'+name+'-v002.png'))
normal_nodes=[n for n in nodes if n.type=='NORMAL_MAP']
assert normal_nodes
for n in normal_nodes:n.inputs['Strength'].default_value=.18
for n in nodes:
    if n.type=='TEX_IMAGE' and n.image and n.image!=newrm:
        im=n.image;raw=bytes(im.packed_file.data);ext='.png' if raw.startswith(b'\x89PNG') else '.jpg'
        role='basecolor' if 'basecolor' in im.name.lower() else 'normal'
        p=TEX/('palace-'+role+'-source'+ext);p.write_bytes(raw);im.filepath=str(p);im.pack()
mat.name='MAT-palace-ivory-green-v002'
after=audit(ob);assert after['uv_layers']==before['uv_layers']
assert after['tris']==before['tris']==6130
for k in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_vertices','loose_edges'):assert after[k]==0
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(WORK))
for o in bpy.context.scene.objects:o.select_set(o==ob)
bpy.context.view_layer.objects.active=ob
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True)
render([ob],OUT,'material',views=('top','bottom','front','side','upper'))
for view in ('top','bottom','front','side','upper'):shutil.copy2(COMP/'inspection/v001'/('neutral-'+view+'.png'),OUT/('neutral-'+view+'.png'))
with bpy.data.libraries.load(str(BASE/'blender/star-temple-hull-working-v02.blend'),link=False) as (src,dst):dst.objects=['GEO-hull']
hull=dst.objects[0];ref=bpy.data.collections.new('COL_Reference-Hull-v02-READONLY');bpy.context.scene.collection.children.link(ref);ref.objects.link(hull)
ref['source_sha256']='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c';hull['readonly_reference']=True
spec=json.loads((BASE/'assembly-spec.json').read_text())['components']['F03'];ob.location=spec['mount_origin_world'];bpy.context.view_layer.update()
for i in range(1,1000):
    assembly=BASE/('blender/star-temple-assembly-wip-v%03d.blend'%i)
    if not assembly.exists():break
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
render([ob,hull],OUT,'assembly-material',views=('top','front','side','upper'))
report={'status':'exported_pending_independent_verification','working_blend':str(WORK),'export_glb':str(GLB),'assembly_blend':str(assembly),
        'before':before,'after':after,'geometry_and_uv_unchanged_from_v001':True,'changes':{'roughness':'clip(.68 + .25*(source-.5), .56, .78)','metallic':'clip(source*.25, 0, .25)','normal_strength':.18},
        'rm_source':'Original Tripo packed RM preserved in raw/candidate-002/pbr-001 and textures/v001; v002 RM is a Blender-derived correction.',
        'texture_files':[{'path':str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(TEX.iterdir()) if p.is_file()],
        'assembly_palace':audit(ob),'assembly_hull':audit(hull),'assembly_total_tris':10535,'additional_credits':0}
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F03_MATERIAL002 '+json.dumps({'work':str(WORK),'assembly':str(assembly),'tris':6130}))
