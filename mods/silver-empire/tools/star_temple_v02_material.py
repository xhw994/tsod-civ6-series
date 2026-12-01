"""Controlled material pass; original mesh, UVs and texture remain preserved."""
import bpy
import bmesh
import json
import hashlib
import struct
import shutil
import sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from star_temple_qc import render_views
OUT=ROOT/'models/star-temple/inspection/v02'
DEST=ROOT/'models/star-temple/blender/star-temple-hull-working-v02.blend'
SNAP=OUT/'pre-material-v02.blend'
assert Path(bpy.data.filepath).resolve()==DEST.resolve()
assert not SNAP.exists(), 'One-time pass: preserve earlier candidate and use another version for a new pass'
shutil.copy2(DEST,SNAP)
ob=bpy.data.objects['GEO-hull'];me=ob.data
original=me.materials[0];original.use_fake_user=True
source=next(n.image for n in original.node_tree.nodes if n.type=='TEX_IMAGE' and n.image)
source.use_fake_user=True
def geometry_hash():
    h=hashlib.sha256()
    for v in me.vertices:h.update(struct.pack('<3f',*v.co))
    for p in me.polygons:
        h.update(struct.pack('<I',len(p.vertices)))
        for i in p.vertices:h.update(struct.pack('<I',i))
    return h.hexdigest()
def uv_hash():
    h=hashlib.sha256()
    for uv in me.uv_layers[0].data:h.update(struct.pack('<2f',*uv.uv))
    return h.hexdigest()
before_geo=geometry_hash();before_uv=uv_hash()
assert before_geo=='28030df9eda195591f5ddec2b5e766e09636ba155440b162c1e8a28f581d16f1'
mat=bpy.data.materials.new('MAT-hull-v02-procedural-source');mat.use_nodes=True;mat.use_fake_user=True
ns=mat.node_tree.nodes;ls=mat.node_tree.links;ns.clear()
def node(typ,name):
    n=ns.new(typ);n.name=name;n.label=name;return n
def inp(n,s,v):
    if hasattr(v,'node'):ls.new(v,n.inputs[s])
    else:n.inputs[s].default_value=v
def mathn(op,*args):
    n=node('ShaderNodeMath',op);n.operation=op
    for i,v in enumerate(args):inp(n,i,v)
    return n.outputs[0]
def add(a,b):return mathn('ADD',a,b)
def sub(a,b):return mathn('SUBTRACT',a,b)
def mul(a,b):return mathn('MULTIPLY',a,b)
def lt(a,b):return mathn('LESS_THAN',a,b)
def gt(a,b):return mathn('GREATER_THAN',a,b)
def absn(a):return mathn('ABSOLUTE',a)
def maxi(a,b):return mathn('MAXIMUM',a,b)
def mini(a,b):return mathn('MINIMUM',a,b)
def band(a,center,width):return lt(absn(sub(a,center)),width/2)
def union(*vals):
    r=vals[0]
    for v in vals[1:]:r=maxi(r,v)
    return r
def inter(*vals):
    r=vals[0]
    for v in vals[1:]:r=mul(r,v)
    return r
def mix(f,a,b,name='Color mix'):
    n=node('ShaderNodeMixRGB',name);n.blend_type='MIX';inp(n,0,f);inp(n,1,a);inp(n,2,b)
    return n.outputs[0]
geo=node('ShaderNodeNewGeometry','Surface coordinates')
pos=node('ShaderNodeSeparateXYZ','Normalized hull axes');ls.new(geo.outputs['Position'],pos.inputs[0])
x,y,z=[pos.outputs[i] for i in range(3)]
norm=node('ShaderNodeSeparateXYZ','Surface direction');ls.new(geo.outputs['Normal'],norm.inputs[0]);nz=norm.outputs[2]
tex=node('ShaderNodeTexImage','Original Tripo color: region reference only');tex.image=source
rgb=node('ShaderNodeSeparateColor','Original green region');rgb.mode='RGB';ls.new(tex.outputs['Color'],rgb.inputs['Color'])
green_ref=gt(sub(rgb.outputs['Green'],rgb.outputs['Red']),0.018)
bw=node('ShaderNodeRGBToBW','Original recess signal');ls.new(tex.outputs['Color'],bw.inputs[0])
deck=inter(gt(z,0.153),lt(z,0.180),gt(nz,0.60),green_ref)
under=lt(z,0.128)
ivory=(0.72,0.705,0.65,1);deck_ivory=(0.67,0.66,0.60,1)
silver=(0.28,0.335,0.39,1);slate=(0.075,0.105,0.14,1)
green=(0.022,0.09,0.053,1);seam=(0.23,0.26,0.25,1)
color=mix(under,ivory,silver,'Ivory armor / silver underside')
# Recessed belly tiers: actual height zones, with ivory structural braces.
recess=inter(under,gt(z,0.073),lt(z,0.115))
color=mix(recess,color,slate,'Dark underside recess tiers')
brace=inter(under,union(band(y,-0.02,0.044),band(y,-0.33,0.035),band(y,0.32,0.035)),lt(absn(x),0.255))
color=mix(brace,color,(0.53,0.55,0.53,1),'Broad underside cross braces')
keel=inter(under,band(x,0,0.052),gt(y,-0.25),lt(y,0.30),lt(z,0.086))
color=mix(keel,color,(0.36,0.40,0.43,1),'Central keel')
# Restrained ribs align to existing rib stations rather than introducing micro panels.
ribs=inter(gt(z,0.12),union(band(y,-0.18,0.013),band(y,0.18,0.013),band(y,0.42,0.012)),lt(nz,0.70))
color=mix(ribs,color,(0.35,0.39,0.41,1),'Silver structural ribs')
dark_slots=inter(gt(z,0.115),lt(z,0.166),lt(bw.outputs[0],0.055),lt(nz,0.70))
color=mix(dark_slots,color,(0.035,0.055,0.055,1),'Retain existing dark side openings')
color=mix(deck,color,deck_ivory,'Ivory deck field')
strips=union(band(x,-0.17,0.028),band(x,0,0.028),band(x,0.17,0.028))
outline=union(band(x,-0.17,0.033),band(x,0,0.033),band(x,0.17,0.033))
cross=union(band(y,-0.25,0.027),band(y,0.035,0.027),band(y,0.285,0.027))
strips=inter(deck,strips,sub(1,cross),gt(y,-0.427),lt(y,0.402))
outline=inter(deck,outline,sub(1,cross),gt(y,-0.430),lt(y,0.405))
color=mix(outline,color,(0.36,0.40,0.37,1),'Inlay narrow silver edging')
color=mix(strips,color,green,'Three narrow forest green inlays')
color=mix(inter(deck,cross),color,ivory,'Broad transverse ivory divisions')
seams=inter(deck,union(band(x,-0.085,0.0013),band(x,0.085,0.0013),band(y,-0.36,0.0013),band(y,-0.11,0.0013),band(y,0.16,0.0013),band(y,0.385,0.0013)),sub(1,outline),sub(1,cross))
color=mix(seams,color,seam,'Medium-scale panel seams')
# A quiet offset edge at each cross strip reads at map scale without a grid of tiny plates.
cross_seams=inter(deck,union(band(y,-0.265,0.0013),band(y,-0.235,0.0013),band(y,0.020,0.0013),band(y,0.050,0.0013),band(y,0.270,0.0013),band(y,0.300,0.0013)))
color=mix(cross_seams,color,(0.32,0.35,0.32,1),'Cross division seams')
rough=mix(under,(0.40,)*3+(1,),(0.43,)*3+(1,),'Roughness zones')
rough=mix(strips,rough,(0.49,)*3+(1,),'Inlay satin roughness')
metal=mix(under,(0.24,)*3+(1,),(0.68,)*3+(1,),'Alloy metallic zones')
metal=mix(strips,metal,(0.12,)*3+(1,),'Inlay metallic')
bs=node('ShaderNodeBsdfPrincipled','Hull surface');inp(bs,'Base Color',color);inp(bs,'Roughness',rough);inp(bs,'Metallic',metal)
bump=node('ShaderNodeBump','Shallow texture panel relief');inp(bump,'Height',sub(1,union(seams,cross_seams,outline)))
bump.inputs['Strength'].default_value=0.25;bump.inputs['Distance'].default_value=0.00022
ls.new(bump.outputs['Normal'],bs.inputs['Normal'])
out=node('ShaderNodeOutputMaterial','Material Output');ls.new(bs.outputs[0],out.inputs['Surface'])
# Named reroutes make the four intended bake channels explicit and reproducible.
for name,socket in [('BAKE-BaseColor',color),('BAKE-Roughness',rough),('BAKE-Metallic',metal),('MASK-Deck',deck),('MASK-Green',strips)]:
    n=node('NodeReroute',name);ls.new(socket,n.inputs[0])
for i,n in enumerate(ns):n.location=((i%8)*210,-(i//8)*150)
me.materials.clear();me.materials.append(mat)
mat.diffuse_color=ivory
ob['material_pass']='v02: ivory panels / three narrow green inlays / silver underside'
ob['boundary_status']='49 boundary edges in four localized regions; inspected, no blind repairs'
ob['units_note']='Received normalized units; no real-world meter scale assigned'
assert geometry_hash()==before_geo and uv_hash()==before_uv
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
bm=bmesh.new();bm.from_mesh(me)
report={'version':'v02','geometry_sha256':before_geo,'uv_sha256':before_uv,
 'geometry_and_uv_unchanged':True,'vertices':len(me.vertices),'triangles':sum(len(p.vertices)-2 for p in me.polygons),
 'dimensions':list(ob.dimensions),'boundary_edges':sum(e.is_boundary for e in bm.edges),
 'non_manifold_edges':sum(not e.is_manifold for e in bm.edges),'loose_vertices':sum(not v.link_edges for v in bm.verts),
 'materials':[mat.name],'original_material_preserved':original.name,'original_image_preserved':source.name,
 'normal_source':'Procedural shallow panel relief; not a recovered Tripo normal map',
 'open_boundary_policy':'No topology repair: 15-edge side seam, branching 20-edge side region, and two 7-edge rim openings. No coincident seam pairs under 0.002 normalized units.',
 'scope':'Material pass only; not Civ6 conversion or in-game validation'}
bm.free();(OUT/'material-pass-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
render_views(OUT,'candidate')
print('HEADLESS '+json.dumps({'saved':str(DEST),'geometry_unchanged':True,'report':str(OUT/'material-pass-report.json')}))
