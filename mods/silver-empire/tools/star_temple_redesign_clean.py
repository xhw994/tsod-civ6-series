"""Rebuild the shell and the forecourt platform as closed, portable Blender geometry."""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT/'tools'))
from star_temple_palace_common import audit, bounds, render

ROOT = PROJECT/'models/star-temple'
OUT = ROOT/'redesign-v01/assembly-v016'
DEST = ROOT/'blender/star-temple-assembly-wip-v016.blend'
assert not DEST.exists() and Path(bpy.data.filepath).stem.endswith('v015')
OUT.mkdir(exist_ok=True)
scene = bpy.context.scene
fore = bpy.data.collections['F06 Forecourt and planting']
for obj in list(scene.objects):
    if obj.name in ('GEO-hull','GEO-raised-deck') or obj.name.startswith(('F06 Forecourt','F06 Arcade')):
        bpy.data.objects.remove(obj, do_unlink=True)


def make_material(name, rgb, metal, rough, emits=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.diffuse_color = (*rgb,1)
    p = mat.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value = (*rgb,1)
    p.inputs['Metallic'].default_value = metal
    p.inputs['Roughness'].default_value = rough
    p.inputs['Emission Color'].default_value = (*rgb,1)
    p.inputs['Emission Strength'].default_value = emits
    return mat


ivory = make_material('Redesign ivory armor',(.72,.663,.553),.34,.37)
base = make_material('Redesign silver underside',(.33,.35,.36),.52,.43)
jade = make_material('Redesign recessed jade',(.023,.071,.057),.40,.47)
gold = make_material('Redesign pale gold',(.55,.397,.225),.56,.36)
light = make_material('Redesign pale blue conduit',(.075,.34,.49),.20,.36,.28)
paving = make_material('Redesign light ivory paving',(.58,.53,.448),.12,.66)
arcade = make_material('Redesign carved arcade alloy',(.71,.632,.494),.20,.51)


def build(name, verts, faces, indices, materials, collection, smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for material in materials:
        mesh.materials.append(material)
    for p, idx in zip(mesh.polygons,indices):
        p.material_index = idx
        p.use_smooth = smooth and len(p.vertices) == 4
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    collection.objects.link(obj)
    return obj


def hull_point(a, scale, z):
    y = math.sin(a)
    x = math.cos(a) * (1 - .17*max(y,0)**1.5 - .10*max(-y,0)**2)
    return (x*.333*scale,y*.498*scale,z)


# The narrow belt is an actual inward step between two solid flared armor bands.
# Profile positions are bottom to top. The last ring is the inset deck edge.
profile = [( .79,.000,0),(.88,.005,0),(.98,.027,0),(1.00,.044,0),
           (.985,.054,0),(.918,.061,2),(.891,.067,2),(.891,.070,3),
           (.892,.074,2),(.906,.114,2),(.976,.120,1),(1.00,.129,1),
           (1.006,.145,1),(.992,.158,1),(.952,.164,1),(.897,.158,1),(.869,.152,4)]
n=88
vertices = [hull_point(i*math.tau/n,s,z) for s,z,_ in profile for i in range(n)]
faces = [tuple(reversed(range(n)))]
ids = [0]
for j in range(len(profile)-1):
    a=j*n
    faces.extend((a+i,a+(i+1)%n,a+n+(i+1)%n,a+n+i) for i in range(n))
    ids.extend([profile[j][2]]*n)
faces.append(tuple(range(len(vertices)-n,len(vertices))))
ids.append(4)
hull = build('GEO-hull',vertices,faces,ids,[base,ivory,jade,light,paving],scene.collection,True)


def rib(angle, side):
    # Swept brace bridges the channel with squared returns on the upper/lower armor.
    sections = [(s,z) for s,z,_ in profile[2:15]]
    verts = []
    for i,(s,z) in enumerate(sections):
        sweep = .30*(i/(len(sections)-1)-.5)
        a = angle+side*sweep
        width = .027+math.sin(math.pi*i/(len(sections)-1))*.017
        for along, inset in [(-width,-.012),(width,-.012),(width,.010),(-width,.010)]:
            verts.append(hull_point(a+along, s+inset, z))
    f=[(3,2,1,0)]
    for i in range(len(sections)-1):
        a=4*i
        f.extend((a+j,a+(j+1)%4,a+4+(j+1)%4,a+4+j) for j in range(4))
    f.append(tuple(range(len(verts)-4,len(verts))))
    return build(f'GEO-hull rib {angle:.2f}',verts,f,[0]*len(f),[gold],scene.collection,True)


for a, side in [( .53,1),(-.54,1),(math.pi-.53,-1),(math.pi+.54,-1)]:
    rib(a,side)


def slab(name, poly, low, high, material, collection):
    n=len(poly)
    verts = [(x,y,z) for z in (low,high) for x,y in poly]
    faces = [tuple(reversed(range(n))),tuple(range(n,n*2))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    return build(name,verts,faces,[0]*len(faces),[material],collection)


crest = [(-.0,-.469),(.032,-.449),(.025,-.419),(0,-.403),(-.025,-.419),(-.032,-.449)]
slab('GEO-bow crest frame',crest,.150,.168,gold,scene.collection)
slab('GEO-bow crest jade',[(x*.72, -.438+(y+.438)*.75) for x,y in crest],.167,.170,jade,scene.collection)

# Trim the detachable landing to the hull taper. The old Tripo forecourt is retained as raw input.
plan = [(-.102,-.425),(.102,-.425),(.145,-.377),(.158,-.256),(.136,-.217),
        (-.136,-.217),(-.158,-.256),(-.145,-.377)]
slab('F06 Forecourt platform',plan,.149,.160,paving,fore)
for i in range(3):
    radius = .070 - i*.009
    cy = -.211+i*.005
    arc = [(radius*math.cos(math.pi+j*math.pi/12),cy+radius*.64*math.sin(math.pi+j*math.pi/12)) for j in range(13)]
    slab(f'F06 Arrival stair {i+1}',arc,.157+i*.003,.164+i*.004,ivory,fore)


def make_arch(x, y):
    half=.014
    # Paired sweep of inner and outer cross-sections, with a peaked opening.
    stations = [(-half,0),(-half,.009)]
    stations += [(u*half,.009+.015*(1-abs(u))**.61) for u in (-.8,-.6,-.4,-.2,0,.2,.4,.6,.8)]
    stations += [(half,.009),(half,0)]
    verts=[]
    for u,z in stations:
        v=u*1.22
        outer=z+(.0035 if z else 0)
        for dx,dy,h in [(-.004,v,outer),(.004,v,outer),(.004,u,z),(-.004,u,z)]:
            verts.append((x+dx,y+dy,.159+h))
    faces=[(3,2,1,0)]
    for i in range(len(stations)-1):
        a=i*4
        faces.extend((a+j,a+(j+1)%4,a+4+(j+1)%4,a+4+j) for j in range(4))
    faces.append(tuple(range(len(verts)-4,len(verts))))
    return build(f'F06 Arcade {x:+.3f} {y:+.3f}',verts,faces,[0]*len(faces),[arcade],fore)


for x in (-.133,.133):
    for y in (-.362,-.328,-.294,-.260):
        make_arch(x,y)

for obj in fore.objects:
    if obj.name.startswith(('Port ', 'Starboard ')):
        obj.location.z += .008
        obj.location.y -= .004

bpy.context.view_layer.update()
stats={}
for obj in scene.objects:
    if obj.type != 'MESH':
        continue
    row=audit(obj)
    for key in ('boundary_edges','nonmanifold_edges','inconsistent_manifold_edges','zero_area_faces','loose_edges','loose_vertices'):
        assert row[key] == 0,(obj.name,key,row[key])
    stats[obj.name] = {'tris':row['tris'],'bbox_min':row['bbox_min'],'bbox_max':row['bbox_max']}
assert len({obj.data for obj in scene.objects if obj.name.startswith('GEO-engine-')}) == 1
total=sum(row['tris'] for row in stats.values())
assert 12000<total<17500,total
for obj in bpy.context.selected_objects: obj.select_set(False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
glb=OUT/'star-temple-redesign-v016-lod0.glb'
bpy.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',export_cameras=False,export_lights=False)
(OUT/'assembly-audit.json').write_text(json.dumps({'triangles':total,'objects':stats,'mesh_topology_passed':True},indent=2),encoding='utf-8')
render([o for o in scene.objects if o.type=='MESH'],OUT,'assembly',views=('upper','top','side','bottom'))
print('HEADLESS '+json.dumps({'triangles':total,'file':str(DEST)}))
