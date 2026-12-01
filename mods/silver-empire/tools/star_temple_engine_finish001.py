"""Finalize the current F04 material, export a single part, and fit six linked copies to read-only hull."""
import bpy,bmesh,json,sys,hashlib,math
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'models/star-temple';COMP=BASE/'components/engine';OUT=COMP/'inspection/v001';TEX=COMP/'textures/v001'
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render,bounds
HULL=BASE/'blender/star-temple-hull-working-v02.blend'
EXPECTED='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
WORK=COMP/'blender/star-temple-engine-working-v001.blend';GLB=COMP/'exports/star-temple-engine-v001.glb'
assert hashlib.sha256(HULL.read_bytes()).hexdigest()==EXPECTED
assert not WORK.exists() and not GLB.exists(), 'Never overwrite a delivery'
OUT.mkdir(parents=True,exist_ok=True);TEX.mkdir(parents=True,exist_ok=True);(TEX/'source').mkdir(exist_ok=True)
o=bpy.data.objects['GEO-engine'];before=audit(o)
mat=o.data.materials[0];bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
base=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and 'basecolor' in n.image.name.lower())
normal=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and 'normal' in n.image.name.lower())
rm=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and '_rm.' in n.image.name.lower())
assert all(tuple(im.size)==(2048,2048) for im in (base,normal,rm))
textures=[]
for im,rel,provenance in [(base,'engine-basecolor-studio.jpg','Tripo Texture 2K, Remove Lighting on'),(normal,'engine-normal-studio.jpg','Tripo PBR 2K'),(rm,'source/engine-rm-studio.png','Tripo PBR packed Roughness G / Metallic B')]:
    p=TEX/rel;assert im.packed_file
    p.write_bytes(bytes(im.packed_file.data));textures.append({'file':str(p),'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'provenance':provenance})
raw=np.empty(2048*2048*4,dtype=np.float32);rm.pixels.foreach_get(raw);raw=raw.reshape(-1,4)
def channel_image(name,values,path):
    im=bpy.data.images.new(name,width=2048,height=2048,alpha=False,float_buffer=False)
    im.colorspace_settings.name='Non-Color';rgba=np.ones((2048*2048,4),dtype=np.float32);rgba[:,:3]=values[:,None]
    im.pixels.foreach_set(rgba.ravel());im.file_format='PNG';im.filepath_raw=str(path);im.save();im.pack()
    textures.append({'file':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'provenance':'Derived numerically from Studio RM image, no texture regeneration'})
    return im
rough=channel_image('engine-roughness-v001',np.maximum(raw[:,1],.62),TEX/'engine-roughness-v001.png')
metal=channel_image('engine-metallic-v001',raw[:,2]*.18,TEX/'engine-metallic-v001.png')
final=bpy.data.materials.new('MAT-engine-ivory-silver-v001');final.use_nodes=True
nt=final.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');p=nt.nodes.new('ShaderNodeBsdfPrincipled');nt.links.new(p.outputs['BSDF'],out.inputs['Surface'])
p.inputs['Alpha'].default_value=1;p.inputs['Emission Strength'].default_value=0
def tex(im,label):
    n=nt.nodes.new('ShaderNodeTexImage');n.image=im;n.label=label;return n
nt.links.new(tex(base,'Studio BaseColor').outputs['Color'],p.inputs['Base Color'])
nt.links.new(tex(rough,'Studio roughness with minimum 0.62').outputs['Color'],p.inputs['Roughness'])
nt.links.new(tex(metal,'Studio metallic x 0.18').outputs['Color'],p.inputs['Metallic'])
nmap=nt.nodes.new('ShaderNodeNormalMap');nmap.inputs['Strength'].default_value=.25
nt.links.new(tex(normal,'Studio Normal, strength 0.25').outputs['Color'],nmap.inputs['Color']);nt.links.new(nmap.outputs['Normal'],p.inputs['Normal'])
base.filepath='//../textures/v001/engine-basecolor-studio.jpg';normal.filepath='//../textures/v001/engine-normal-studio.jpg'
rough.filepath='//../textures/v001/engine-roughness-v001.png';metal.filepath='//../textures/v001/engine-metallic-v001.png'
o.data.materials.clear();o.data.materials.append(final)
for m in list(bpy.data.materials):
    if m!=final and m.users==0:bpy.data.materials.remove(m)
used={base,normal,rough,metal}
for im in list(bpy.data.images):
    if im not in used and im.users==0 and im.type!='RENDER_RESULT':bpy.data.images.remove(im)
after=audit(o)
assert before['tris']==after['tris']==636 and before['uv_layers']==after['uv_layers']
assert after['boundary_edges']==after['nonmanifold_edges']==after['zero_area_faces']==0
assert max(abs(x) for x in o.location)<1e-7 and max(abs(x-1) for x in o.scale)<1e-7
for ob in bpy.context.scene.objects:ob.select_set(ob==o)
bpy.context.view_layer.objects.active=o
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(WORK))
bpy.ops.export_scene.gltf(filepath=str(GLB),export_format='GLB',use_selection=True,export_yup=True,export_apply=False)
render([o],OUT,'part',views=('front','side','top','bottom','upper'),neutral=False)
(OUT/'single-part-export.json').write_text(json.dumps({'working_blend':str(WORK),'export_glb':str(GLB),'part':after,'textures':textures},indent=2),encoding='utf-8')

# The existing default palace assembly is read, and a new free version is saved.
assembly_base=BASE/'blender/star-temple-assembly-wip-v003.blend'
base_hash=hashlib.sha256(assembly_base.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(assembly_base))
hull=bpy.data.objects['GEO-hull'];palace=bpy.data.objects['GEO-palace'];hull_before=audit(hull);palace_before=audit(palace)
assert hull_before['tris']==4405 and palace_before['tris']==6130
with bpy.data.libraries.load(str(WORK),link=False) as (src,dst):dst.objects=['GEO-engine']
template=dst.objects[0]
template.data.calc_loop_triangles()
col=bpy.data.collections.new('COL_F04_ENGINES_SHARED');bpy.context.scene.collection.children.link(col)
spec_path=BASE/'assembly-spec.json';spec=json.loads(spec_path.read_text(encoding='utf-8-sig'));f04=spec['components']['F04']
hinv=hull.matrix_world.inverted()
def bottom(x,y):
    hit,point,n,face=hull.ray_cast(hinv@Vector((x,y,-1)),(hinv.to_3x3()@Vector((0,0,1))).normalized())
    assert hit,'Hull footprint ray missed'
    return (hull.matrix_world@point).z
instances=[];fits=[]
for i,(x,y) in enumerate(f04['provisional_centres_xy']):
    inst=template if i==0 else template.copy()
    col.objects.link(inst);inst.name='GEO-engine-%02d'%(i+1)
    inst.rotation_euler=(math.pi,0,0)
    centre_surface=bottom(x,y);embed=.026
    inst.location=(x,y,centre_surface+embed);bpy.context.view_layer.update()
    inv=inst.matrix_world.inverted();samples=[]
    for radius in (0,.020,.035,.055,.072):
        for a in range(1 if radius==0 else 16):
            t=a*2*math.pi/16;px=x+radius*math.cos(t);py=y+radius*math.sin(t)
            hit,point,n,face=inst.ray_cast(inv@Vector((px,py,-1)),(inv.to_3x3()@Vector((0,0,1))).normalized())
            if not hit:continue
            front=(inst.matrix_world@point).z;hz=bottom(px,py)
            samples.append({'radius':radius,'x':px,'y':py,'hull_bottom_z':hz,'engine_front_z':front,'front_clearance':hz-front,'rear_embed':inst.location.z-hz})
    core=[s for s in samples if s['radius']<=.020001]
    assert min(s['front_clearance'] for s in core)>.001,'Blue core penetrates hull'
    assert sum(s['rear_embed']>0 for s in samples)>len(samples)*.20,'Insufficient central mounting engagement'
    fit={'name':inst.name,'matrix_world':[list(r) for r in inst.matrix_world],'centre_surface_z':centre_surface,'rear_plane_z':inst.location.z,'centre_embed':embed,'core_min_clearance':min(s['front_clearance'] for s in core),'rear_engagement_fraction':sum(s['rear_embed']>0 for s in samples)/len(samples),'front_visible_sample_fraction':sum(s['front_clearance']>0 for s in samples)/len(samples),'samples':samples}
    fits.append(fit);instances.append(inst)
assert len({o.data.as_pointer() for o in instances})==1
assert sum(len(o.data.loop_triangles) for o in instances)==3816
min_gap=min((instances[i].location.xy-instances[j].location.xy).length-.16 for i in range(6) for j in range(i))
assert min_gap>.009
for i in range(1,1000):
    assembly=BASE/('blender/star-temple-assembly-wip-v%03d.blend'%i)
    if not assembly.exists():break
else:raise RuntimeError('No free assembly version')
f04['instances']=[{k:v for k,v in f.items() if k!='samples'} for f in fits]
f04['actual_single_xyz']=after['dimensions'];f04['actual_single_tris']=636;f04['actual_six_tris']=3816
f04['minimum_between_engine_envelope_gap']=min_gap
f04['overlap_whitelist']={'engines_vs_hull':'Intentional rear housing embed into the existing bulges; each centre embed 0.026. Blue core clearance tested independently; perimeter overhang is allowed.'}
f04['status']='candidate_fitted_pending_independent_verification'
spec_path.write_text(json.dumps(spec,ensure_ascii=False,indent=2),encoding='utf-8')
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
all_mesh=[hull,palace]+instances
render(all_mesh,OUT,'assembly',views=('front','side','top','bottom','upper'),neutral=False)
# Same camera infrastructure, with a lower three-quarter view to expose all engine faces.
scene=bpy.context.scene
# The common bottom view is fixed and reveals all six disks without perspective occlusion.
assert audit(hull)['uv_layers']==hull_before['uv_layers'] and audit(hull)['tris']==4405
assert audit(palace)['uv_layers']==palace_before['uv_layers'] and audit(palace)['tris']==6130
assert hashlib.sha256(HULL.read_bytes()).hexdigest()==EXPECTED
assert hashlib.sha256(assembly_base.read_bytes()).hexdigest()==base_hash
report={'status':'exported_pending_independent_verification','working_blend':str(WORK),'export_glb':str(GLB),'assembly_blend':str(assembly),'assembly_base':str(assembly_base),'assembly_base_sha256':base_hash,'hull_sha256':EXPECTED,'part':after,'textures':textures,'material_tuning':{'normal_strength':.25,'roughness_minimum':.62,'metallic_multiplier':.18,'alpha':1,'emission_strength':0,'reason':'Original Studio PBR had strong metallic wrinkles and mirror highlights on blue disk; retain the source maps and damp the response locally.'},'assembly_total_tris':14351,'six_engine_tris':3816,'shared_mesh_count':1,'instance_count':6,'minimum_envelope_gap':min_gap,'mount_fits':fits,'hull_before':hull_before,'palace_before':palace_before,'limitations':['Hull source keeps its known 49 boundary edges unchanged.','Normalized relative units; no physical metre scale or Civ6 host conversion assigned.','PBR is AI-derived; original map files are retained.','DCC handshakes reached the installed bridge but immediately disconnected; transport used standard Studio exports as allowed.']}
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F04_EXPORTED '+json.dumps({'work':str(WORK),'glb':str(GLB),'assembly':str(assembly),'tris':636,'six_tris':3816,'assembly_tris':14351,'credits_total':115}))
