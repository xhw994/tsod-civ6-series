"""Fit six shared F04 meshes using measured blue-face clearance, with no source edits."""
import bpy,json,sys,hashlib,math
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'models/star-temple';COMP=BASE/'components/engine';OUT=COMP/'inspection/v001'
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_palace_common import audit,render
part=json.loads((OUT/'single-part-export.json').read_text(encoding='utf-8'))
WORK=Path(part['working_blend']);GLB=Path(part['export_glb'])
HULL=BASE/'blender/star-temple-hull-working-v02.blend';EXPECTED='d7ce754b1962ea06b58ccf7bf75ade4cbfabd64abf182c9212045a1f6ec7690c'
assembly_base=BASE/'blender/star-temple-assembly-wip-v003.blend'
assert Path(bpy.data.filepath).resolve()==assembly_base.resolve()
assert hashlib.sha256(HULL.read_bytes()).hexdigest()==EXPECTED
assert not (OUT/'production-report.json').exists(), 'Assembly already made; read its report'
base_hash=hashlib.sha256(assembly_base.read_bytes()).hexdigest()
hull=bpy.data.objects['GEO-hull'];palace=bpy.data.objects['GEO-palace'];hull_before=audit(hull);palace_before=audit(palace)
assert hull_before['tris']==4405 and palace_before['tris']==6130
with bpy.data.libraries.load(str(WORK),link=False) as (src,dst):dst.objects=['GEO-engine']
template=dst.objects[0];template.data.calc_loop_triangles()
col=bpy.data.collections.new('COL_F04_ENGINES_SHARED');bpy.context.scene.collection.children.link(col)
col.objects.link(template);bpy.context.view_layer.update()
spec_path=BASE/'assembly-spec.json';spec=json.loads(spec_path.read_text(encoding='utf-8-sig'));f04=spec['components']['F04']
hinv=hull.matrix_world.inverted()
def bottom(x,y):
    hit,p,n,f=hull.ray_cast(hinv@Vector((x,y,-1)),(hinv.to_3x3()@Vector((0,0,1))).normalized())
    assert hit,'Hull footprint missed'
    return (hull.matrix_world@p).z
def front_height(dx,dy):
    hit,p,n,f=template.ray_cast(Vector((dx,-dy,1)),Vector((0,0,-1)))
    assert hit,'Engine blue-face sample missed'
    return p.z
instances=[];fits=[]
for i,(x,y) in enumerate(f04['provisional_centres_xy']):
    # Largest rear-plane height that keeps the whole sampled blue core exposed.
    limits=[]
    for radius in (0,.020,.035):
        for a in range(1 if radius==0 else 16):
            t=a*2*math.pi/16;dx=radius*math.cos(t);dy=radius*math.sin(t)
            limits.append(bottom(x+dx,y+dy)+front_height(dx,dy))
    rear_z=min(limits)-.004
    inst=template if i==0 else template.copy()
    if i>0:col.objects.link(inst)
    inst.name='GEO-engine-%02d'%(i+1);inst.rotation_mode='XYZ';inst.rotation_euler=(math.pi,0,0);inst.location=(x,y,rear_z)
    bpy.context.view_layer.update()
    assert (inst.matrix_world.to_3x3()@Vector((0,0,1))).dot(Vector((0,0,-1)))>.9999, 'Engine face must point down'
    inv=inst.matrix_world.inverted();samples=[]
    for radius in (0,.020,.035,.055,.072):
        for a in range(1 if radius==0 else 16):
            t=a*2*math.pi/16;px=x+radius*math.cos(t);py=y+radius*math.sin(t)
            hit,p,n,f=inst.ray_cast(inv@Vector((px,py,-1)),(inv.to_3x3()@Vector((0,0,1))).normalized())
            if not hit:continue
            front=(inst.matrix_world@p).z;hz=bottom(px,py)
            samples.append({'radius':radius,'x':px,'y':py,'hull_bottom_z':hz,'engine_front_z':front,'front_clearance':hz-front,'rear_embed':rear_z-hz})
    core=[s for s in samples if s['radius']<=.035001]
    fits.append({'name':inst.name,'matrix_world':[list(r) for r in inst.matrix_world],'centre_surface_z':bottom(x,y),'rear_plane_z':rear_z,'centre_embed':rear_z-bottom(x,y),'core_min_clearance':min(s['front_clearance'] for s in core),'rear_engagement_fraction':sum(s['rear_embed']>0 for s in samples)/len(samples),'front_visible_sample_fraction':sum(s['front_clearance']>0 for s in samples)/len(samples),'samples':samples})
    instances.append(inst)
(OUT/'assembly-fit-measurements.json').write_text(json.dumps(fits,indent=2),encoding='utf-8')
assert all(f['core_min_clearance']>.0035 for f in fits), 'Blue core clearance failed'
assert all(f['centre_embed']>0 for f in fits), 'No central mounting intersection'
assert all(f['rear_engagement_fraction']>.20 for f in fits), 'Insufficient mounting engagement'
assert len({o.data.as_pointer() for o in instances})==1
assert sum(len(o.data.loop_triangles) for o in instances)==3816
min_gap=min((instances[i].location.xy-instances[j].location.xy).length-.16 for i in range(6) for j in range(i))
assert min_gap>.009
for i in range(1,1000):
    assembly=BASE/('blender/star-temple-assembly-wip-v%03d.blend'%i)
    if not assembly.exists():break
else:raise RuntimeError('No free assembly version')
f04['instances']=[{k:v for k,v in f.items() if k!='samples'} for f in fits]
f04['actual_single_xyz']=part['part']['dimensions'];f04['actual_single_tris']=636;f04['actual_six_tris']=3816
f04['minimum_between_engine_envelope_gap']=min_gap
f04['overlap_whitelist']={'engines_vs_hull':'Intentional rear housing engagement into existing bulges; individual embedding is measured. Blue core clearance is at least 0.004 normalized units. Perimeter overhang is intentional.'}
f04['status']='candidate_fitted_pending_independent_verification'
spec_path.write_text(json.dumps(spec,ensure_ascii=False,indent=2),encoding='utf-8')
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(assembly))
render([hull,palace]+instances,OUT,'assembly',views=('front','side','top','bottom','upper'),neutral=False)
assert audit(hull)['uv_layers']==hull_before['uv_layers'] and audit(hull)['tris']==4405
assert audit(palace)['uv_layers']==palace_before['uv_layers'] and audit(palace)['tris']==6130
assert hashlib.sha256(HULL.read_bytes()).hexdigest()==EXPECTED
assert hashlib.sha256(assembly_base.read_bytes()).hexdigest()==base_hash
report={'status':'exported_pending_independent_verification','working_blend':str(WORK),'export_glb':str(GLB),'assembly_blend':str(assembly),'assembly_base':str(assembly_base),'assembly_base_sha256':base_hash,'hull_sha256':EXPECTED,'part':part['part'],'textures':part['textures'],'material_tuning':{'normal_strength':.25,'roughness_minimum':.62,'metallic_multiplier':.18,'alpha':1,'emission_strength':0},'assembly_total_tris':14351,'six_engine_tris':3816,'shared_mesh_count':1,'instance_count':6,'minimum_envelope_gap':min_gap,'mount_fits':fits,'hull_before':hull_before,'palace_before':palace_before,'limitations':['Hull source retains its known 49 boundary edges unchanged.','Relative normalized units; no metre scale or Civ6 host conversion assigned.','Studio PBR source maps are retained alongside the tuned derivatives.','DCC handshakes reach the bridge and immediately close; normal Studio export fallback was used.']}
(OUT/'production-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('F04_ASSEMBLED '+json.dumps({'assembly':str(assembly),'tris':636,'six_tris':3816,'assembly_tris':14351,'min_core_clearance':min(f['core_min_clearance'] for f in fits),'min_mount_engagement':min(f['rear_engagement_fraction'] for f in fits)}))
