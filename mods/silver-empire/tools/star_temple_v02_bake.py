"""Refine observed mask ends, bake existing UVs, save a portable one-material hull."""
import bpy
import json
import hashlib
import shutil
import sys
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_qc import render_views
OUT=ROOT/'models/star-temple/inspection/v02'
TEX=ROOT/'models/star-temple/textures/v02';TEX.mkdir(parents=True,exist_ok=True)
DEST=ROOT/'models/star-temple/blender/star-temple-hull-working-v02.blend'
PROC=OUT/'procedural-source-v02.blend'
assert not PROC.exists() and not (TEX/'hull-basecolor-v02.png').exists(), 'Do not overwrite a previous bake'
ob=bpy.data.objects['GEO-hull'];me=ob.data;mat=me.materials[0]
assert mat.name=='MAT-hull-v02-procedural-source'
ns=mat.node_tree.nodes;ls=mat.node_tree.links
def connect(n,k,val):
    if hasattr(val,'node'):ls.new(val,n.inputs[k])
    else:n.inputs[k].default_value=val
def m(op,*args):
    n=ns.new('ShaderNodeMath');n.operation=op
    for i,v in enumerate(args):connect(n,i,v)
    return n.outputs[0]
def band(v,c,w):return m('LESS_THAN',m('ABSOLUTE',m('SUBTRACT',v,c)),w/2)
x,y,z=[ns['Normalized hull axes'].outputs[i] for i in range(3)]
# Fixed-camera inspection exposed small clipped fragments at tapered stripe ends.
# Stop side inlays cleanly inside the broad center deck, with a longer center inlay.
side_window=m('MULTIPLY',m('GREATER_THAN',y,-0.335),m('LESS_THAN',y,0.270))
center_window=m('MULTIPLY',band(x,0,0.040),m('MULTIPLY',m('GREATER_THAN',y,-0.412),m('LESS_THAN',y,0.360)))
window=m('MAXIMUM',side_window,center_window)
old_strip=ns['MASK-Green'].inputs[0].links[0].from_socket
strip=m('MULTIPLY',old_strip,window)
for name in ['Three narrow forest green inlays','Inlay satin roughness','Inlay metallic']:
    ls.new(strip,ns[name].inputs[0])
ls.new(strip,ns['MASK-Green'].inputs[0])
edge=ns['Inlay narrow silver edging'];edge_old=edge.inputs[0].links[0].from_socket
ls.new(m('MULTIPLY',edge_old,window),edge.inputs[0])
ns['Three narrow forest green inlays'].inputs[2].default_value=(0.008,0.042,0.022,1)
ns['Ivory armor / silver underside'].inputs[2].default_value=(0.30,0.34,0.38,1)
ns['Roughness zones'].inputs[2].default_value=(0.55,0.55,0.55,1)
ns['Alloy metallic zones'].inputs[2].default_value=(0.48,0.48,0.48,1)
# Keep one actual central cross-brace station; remove the tape-like projected end stripes.
brace=m('MULTIPLY',m('LESS_THAN',z,0.128),m('MULTIPLY',band(y,-0.02,0.032),m('GREATER_THAN',z,0.045)))
ls.new(brace,ns['Broad underside cross braces'].inputs[0])
bpy.ops.wm.save_as_mainfile(filepath=str(PROC),copy=True)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16
scene.render.bake.use_selected_to_active=False;scene.render.bake.margin=12
scene.render.bake.use_clear=True
for o in bpy.context.view_layer.objects:o.select_set(o==ob)
bpy.context.view_layer.objects.active=ob
target=ns.new('ShaderNodeTexImage');target.name='BAKE-TARGET';ns.active=target
emit=ns.new('ShaderNodeEmission');emit.inputs['Strength'].default_value=1
output=ns['Material Output'];surface=ns['Hull surface']
maps={}
def bake_map(key,filename,channel,colorspace):
    image=bpy.data.images.new('hull-'+key+'-v02',width=2048,height=2048,alpha=False)
    image.colorspace_settings.name=colorspace
    target.image=image;ns.active=target
    ls.new(ns[channel].outputs[0],emit.inputs['Color']);ls.new(emit.outputs[0],output.inputs['Surface'])
    bpy.ops.object.bake(type='EMIT')
    image.filepath_raw=str(TEX/filename);image.file_format='PNG';image.save();image.pack()
    maps[key]=image
    print('BAKE_DONE '+key,flush=True)
for key,filename,channel,cs in [('BaseColor','hull-basecolor-v02.png','BAKE-BaseColor','sRGB'),
 ('Roughness','hull-roughness-v02.png','BAKE-Roughness','Non-Color'),
 ('Metallic','hull-metallic-v02.png','BAKE-Metallic','Non-Color')]:bake_map(key,filename,channel,cs)
ls.new(surface.outputs[0],output.inputs['Surface'])
normal=bpy.data.images.new('hull-Normal-v02',width=2048,height=2048,alpha=False)
normal.colorspace_settings.name='Non-Color';target.image=normal;ns.active=target
scene.render.bake.normal_space='TANGENT';bpy.ops.object.bake(type='NORMAL')
normal.filepath_raw=str(TEX/'hull-normal-v02.png');normal.file_format='PNG';normal.save();normal.pack();maps['Normal']=normal
ns.remove(target);ns.remove(emit)
mat.use_fake_user=True
final=bpy.data.materials.new('MAT-hull-ivory-silver-v02');final.use_nodes=True
fn=final.node_tree.nodes;fl=final.node_tree.links;bs=fn.get('Principled BSDF')
for i,(key,im) in enumerate(maps.items()):
    n=fn.new('ShaderNodeTexImage');n.name='Hull '+key+' 2K';n.image=im;n.location=(-500,300-i*270)
    n.interpolation='Linear';n.extension='EXTEND'
    if key=='Normal':
        nm=fn.new('ShaderNodeNormalMap');nm.uv_map=me.uv_layers.active.name;nm.inputs['Strength'].default_value=1
        fl.new(n.outputs['Color'],nm.inputs['Color']);fl.new(nm.outputs['Normal'],bs.inputs['Normal'])
    else:fl.new(n.outputs['Color'],bs.inputs[key if key!='BaseColor' else 'Base Color'])
final.diffuse_color=(0.72,0.705,0.65,1)
me.materials.clear();me.materials.append(final)
ob['texture_provenance']='Blender v02 procedural masks baked on original UVMap; BaseColor, Roughness, Metallic, tangent Normal. Original packed Tripo color retained.'
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
EXPORT=ROOT/'models/star-temple/exports';EXPORT.mkdir(exist_ok=True)
glb=EXPORT/'star-temple-hull-v02.glb';assert not glb.exists()
bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_yup=True)
data=glb.read_bytes();chunk_size,chunk_type=struct.unpack_from('<II',data,12)
gltf=json.loads(data[20:20+chunk_size].decode('utf-8'))
tris=sum(gltf['accessors'][p['indices']]['count']//3 for m in gltf['meshes'] for p in m['primitives'])
assert tris==4405 and all('bufferView' in i for i in gltf['images'])
report={'blend':str(DEST),'procedural_source_snapshot':str(PROC),'maps':{
 key:{'path':im.filepath_raw,'size':list(im.size),'packed':bool(im.packed_file),'colorspace':im.colorspace_settings.name,
 'sha256':hashlib.sha256(Path(im.filepath_raw).read_bytes()).hexdigest()} for key,im in maps.items()},
 'export':{'path':str(glb),'triangles':tris,'embedded_images':len(gltf['images']),'materials':len(gltf['materials']),
 'sha256':hashlib.sha256(data).hexdigest()},'map_provenance':'Generated and baked in Blender; not claimed as recovered Tripo PBR maps',
 'civ6_status':'Not converted or tested in Civ6'}
(OUT/'bake-export-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
render_views(OUT,'after')
print('HEADLESS '+json.dumps({'saved':str(DEST),'maps':list(maps),'triangles':tris,'export':str(glb)}))
