"""Raise the mounting deck, restore the front arcade and audit the redesign fit."""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PROJECT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(PROJECT / 'tools'))
from star_temple_palace_common import audit, bounds, render

ROOT = PROJECT / 'models/star-temple'
OUT = ROOT / 'redesign-v01/assembly-v015'
DEST = ROOT / 'blender/star-temple-assembly-wip-v015.blend'
assert not DEST.exists()
assert Path(bpy.data.filepath).name == 'star-temple-assembly-wip-v014.blend'
OUT.mkdir(exist_ok=True)
scene = bpy.context.scene
hull = bpy.data.objects['GEO-hull']
fore = bpy.data.collections['F06 Forecourt and planting']


def material(name, rgb, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*rgb, 1)
    shader.inputs['Roughness'].default_value = .49
    shader.inputs['Metallic'].default_value = metallic
    return mat


ivory = material('F02 Ivory Alloy', (.62,.566,.472), .21)
silver = material('F02 Desaturated silver trim', (.47,.46,.41), .43)
jade = material('F02 Jade inlays', (.064,.15,.106), .25)
arcade_ivory = material('F06 Arcade stone', (.67,.61,.51), .06)


def mesh_object(name, vertices, faces, target, mats):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    for mat in mats:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    target.objects.link(obj)
    return obj


def bvh(obj):
    obj.data.calc_loop_triangles()
    return BVHTree.FromPolygons([obj.matrix_world @ v.co for v in obj.data.vertices],
                                [tuple(t.vertices) for t in obj.data.loop_triangles], all_triangles=True)


terrain = bvh(hull)
deck_z = .153
samples = []
outline = []
for index in range(64):
    angle = math.tau * index / 64
    direction = Vector((math.cos(angle), math.sin(angle), 0))
    hit, _, _, _ = terrain.ray_cast(Vector((0, 0, deck_z-.012)), direction, 1)
    hit_top, _, _, _ = terrain.ray_cast(Vector((0, 0, deck_z-.027)), direction, 1)
    p = hit if hit is not None else hit_top
    fallback = 1.0 / math.sqrt((direction.x/.281)**2+(direction.y/.467)**2)
    radius = min(max(Vector((p.x, p.y)).length + .010, .18), fallback*1.06) if p is not None else fallback
    samples.append({'angle':index,'first_wall':list(p) if p is not None else None,'radius':radius})
    outline.append(direction*radius)

# Suppress short changes in the sampled edge. Preserve the continuous deck outline under the rim.
outline = [p.normalized()*(.60*p.length+.20*outline[i-1].length+.20*outline[(i+1)%len(outline)].length)
           for i,p in enumerate(outline)]
n = len(outline)
deck_vertices = [(p.x*s, p.y*s, z) for z,s in [(deck_z-.020, .99),(deck_z-.004,1),(deck_z,.985)] for p in outline]
deck_faces = [tuple(reversed(range(n)))]
for layer in range(2):
    a = layer*n
    deck_faces.extend((a+i,a+(i+1)%n,a+n+(i+1)%n,a+n+i) for i in range(n))
deck_faces.append(tuple(range(2*n,3*n)))
deck = mesh_object('GEO-raised-deck', deck_vertices, deck_faces, scene.collection, [ivory,silver])
for polygon in list(deck.data.polygons)[n+1:2*n+1]:
    polygon.material_index = 1

palace = bpy.data.objects['GEO-palace']
garden = bpy.data.objects['GEO-garden']
palace.location.y += .018
garden.location.y -= .029
for obj, engagement in [(palace,.0035),(garden,.018)]:
    lo,_ = bounds(obj)
    obj.location.z += deck_z - lo[2] - engagement

for obj in fore.objects:
    obj.location.y += .032
    obj.location.z += deck_z - .006 - .09885329753160477


def arch(x, y, z):
    # Pointed arch defined by connected outer/inner cross sections; 10 segments.
    half_span = .014
    shaft = .010
    apex = .024
    wall = .0035
    depth = .0055
    sections = [(-half_span,0),(-half_span,shaft)]
    sections += [(half_span*t, shaft+(apex-shaft)*(1-abs(t)**.72)**.57)
                 for t in [-.8,-.6,-.4,-.2,0,.2,.4,.6,.8]]
    sections += [(half_span,shaft),(half_span,0)]
    vertices = []
    for u,v in sections:
        outer = (u*(1+wall/half_span), v+(wall if v else 0))
        vertices += [(x+d, y+s, z+h) for d,s,h in [(-depth,*outer),(depth,*outer),(depth,u,v),(-depth,u,v)]]
    faces = [(3,2,1,0)]
    for i in range(len(sections)-1):
        a,b = i*4, (i+1)*4
        faces.extend((a+j,a+(j+1)%4,b+(j+1)%4,b+j) for j in range(4))
    a = (len(sections)-1)*4
    faces.append(tuple(a+j for j in range(4)))
    obj = mesh_object(f'F06 Arcade {x:+.3f} {y:+.3f}',vertices,faces,fore,[arcade_ivory])
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(obj.data)
    bm.free()


for x in (-.164,.164):
    for y in (-.362,-.328,-.294,-.260):
        arch(x,y,deck_z+.008)

# Weld only coincident geometry split by the received GLB. Preserve per-corner UVs.
def weld_and_inspect(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    before = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000001)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    result = {'vertices_welded':before-len(bm.verts), 'open_edges':sum(e.is_boundary for e in bm.edges),
              'nonmanifold_edges':sum(not e.is_manifold for e in bm.edges)}
    bm.to_mesh(obj.data)
    bm.free()
    return result


raw_forecourt, = [o for o in fore.objects if o.name.startswith('F06 Forecourt')]
topology = {o.name:weld_and_inspect(o) for o in (hull,raw_forecourt)}
bpy.context.view_layer.update()
objects = [obj for obj in scene.objects if obj.type == 'MESH']
tris = sum(len(obj.data.loop_triangles) for obj in objects if (obj.data.calc_loop_triangles() or True))
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(DEST))
(OUT/'deck-fit.json').write_text(json.dumps({'tris':tris, 'deck_z':deck_z,'mount_samples':samples,
    'source_topology_after_weld':topology}, indent=2), encoding='utf-8')
render(objects, OUT, 'assembly', views=('upper','side','top','bottom'))
print('HEADLESS '+json.dumps({'tris':tris,'topology':topology,'saved':str(DEST)}))
