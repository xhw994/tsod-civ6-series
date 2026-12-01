"""Read-only hull diagnosis and fixed-camera evidence. Run through DSH /job."""
import bpy
import bmesh
import json
import math
import hashlib
import struct
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'models/star-temple/inspection/v02'
OUT.mkdir(parents=True, exist_ok=True)
ob = bpy.data.objects['GEO-hull']
me = ob.data
me.calc_loop_triangles()
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bm.edges.ensure_lookup_table()
bm.faces.ensure_lookup_table()
boundary = [e for e in bm.edges if e.is_boundary]
remaining = set(boundary)
groups = []
while remaining:
    todo = [min(remaining, key=lambda e:e.index)]
    edges = set()
    while todo:
        e = todo.pop()
        if e in edges: continue
        edges.add(e)
        remaining.discard(e)
        todo.extend(n for v in e.verts for n in v.link_edges if n.is_boundary and n not in edges)
    verts = {v for e in edges for v in e.verts}
    lo = [min(v.co[i] for v in verts) for i in range(3)]
    hi = [max(v.co[i] for v in verts) for i in range(3)]
    groups.append({'id':len(groups)+1, 'edge_count':len(edges),
        'edge_indices':sorted(e.index for e in edges), 'vertex_indices':sorted(v.index for v in verts),
        'bbox_min':lo, 'bbox_max':hi, 'dimensions':[hi[i]-lo[i] for i in range(3)],
        'perimeter':sum(e.calc_length() for e in edges),
        'closed_simple_loop':all(sum(e in edges for e in v.link_edges)==2 for v in verts),
        'neighbor_normals':[list(e.link_faces[0].normal) for e in sorted(edges,key=lambda e:e.index)],
        'coordinates':{str(v.index):list(v.co) for v in verts}})
for g in groups:
    own=set(g['vertex_indices'])
    close=[]
    for vi in own:
        v=bm.verts[vi]
        d,j=min(((v.co-w.co).length,w.index) for w in bm.verts if w.index not in own)
        if d<0.002: close.append([vi,j,d])
    g['nearby_other_vertices_under_0_002']=close
h=hashlib.sha256()
for v in me.vertices:h.update(struct.pack('<3f',*v.co))
for p in me.polygons:
    h.update(struct.pack('<I',len(p.vertices)))
    for i in p.vertices:h.update(struct.pack('<I',i))
zhist={}
for p in me.polygons:
    if p.normal.z>0.8:
        z=round(p.center.z,3)
        zhist[str(z)]=zhist.get(str(z),0)+p.area
report={'file':bpy.data.filepath,'object':ob.name,'vertices':len(me.vertices),'triangles':len(me.loop_triangles),
 'dimensions':list(ob.dimensions),'location':list(ob.location),'rotation':list(ob.rotation_euler),'scale':list(ob.scale),
 'boundary_edges':len(boundary),'non_manifold_edges':sum(not e.is_manifold for e in bm.edges),
 'loose_vertices':sum(not v.link_edges for v in bm.verts),'loose_edges':sum(not e.link_faces for e in bm.edges),
 'signed_volume_open_mesh_estimate':bm.calc_volume(signed=True),'geometry_sha256':h.hexdigest(),
 'boundary_groups':groups,'upward_area_by_z':zhist,'repairs_performed':False,
 'materials':[{'name':m.name,'links':[[l.from_node.name,l.from_socket.name,l.to_node.name,l.to_socket.name] for l in m.node_tree.links]} for m in me.materials]}
(OUT/'boundary-inspection.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
(OUT/'mesh-sample.json').write_text(json.dumps({'vertices':[list(v.co) for v in me.vertices],
 'polygons':[{'vertices':list(p.vertices),'center':list(p.center),'normal':list(p.normal),'area':p.area} for p in me.polygons]}),encoding='utf-8')

scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=24
scene.cycles.use_denoising=True
scene.render.resolution_x=1000
scene.render.resolution_y=900
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(0.26,0.29,0.34,1)
scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=0.55
scene.view_settings.view_transform='AgX'
coll=bpy.data.collections.new('QC-temporary-not-saved')
scene.collection.children.link(coll)
def area(name,loc,power,size):
    d=bpy.data.lights.new(name,'AREA'); d.energy=power;d.shape='DISK';d.size=size
    o=bpy.data.objects.new(name,d);coll.objects.link(o);o.location=loc
    o.rotation_euler=(Vector((0,0,0.10))-o.location).to_track_quat('-Z','Y').to_euler()
area('QC-key',(0.5,-0.5,1.3),55,1.0)
area('QC-fill',(-0.8,0.2,0.6),30,1.0)
area('QC-lower',(0.4,-0.4,-1.0),65,1.0)
camd=bpy.data.cameras.new('QC-camera');camd.type='ORTHO';camd.ortho_scale=1.20;camd.lens=50
cam=bpy.data.objects.new('QC-camera',camd);coll.objects.link(cam);scene.camera=cam
VIEWS={'top':((0,0,2),(0,0,0.10)), 'bottom':((0,0,-2),(0,0,0.10)),
       'upper':((1.1,-1.45,1.35),(0,0,0.10)), 'lower':((1.1,-1.45,-1.0),(0,0,0.10))}
def shot(name,view):
    loc,target=VIEWS[view];cam.location=loc
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)
for view in ['top','bottom','upper','lower']:shot('before-'+view,view)
gray=bpy.data.materials.new('QC-neutral');gray.use_nodes=True
gray.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(0.24,0.24,0.24,1)
gray.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=0.6
scene.view_layers[0].material_override=gray
shot('neutral-upper','upper');shot('neutral-lower','lower')
scene.view_layers[0].material_override=None
marker=bpy.data.materials.new('QC-boundary-magenta');marker.use_nodes=True
bs=marker.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(0.8,0.005,0.08,1)
bs.inputs['Emission Color'].default_value=(0.8,0.005,0.08,1);bs.inputs['Emission Strength'].default_value=1
curve=bpy.data.curves.new('QC-boundary-edges','CURVE');curve.dimensions='3D';curve.bevel_depth=0.0015;curve.bevel_resolution=1
for e in boundary:
    sp=curve.splines.new('POLY');sp.points.add(1)
    for i,v in enumerate(e.verts):sp.points[i].co=(*v.co,1)
co=bpy.data.objects.new('QC-boundary-edges',curve);coll.objects.link(co);curve.materials.append(marker)
shot('boundary-top','top');shot('boundary-bottom','bottom');shot('boundary-upper','upper');shot('boundary-lower','lower')
bm.free()
(OUT/'camera-rig.json').write_text(json.dumps({'views':VIEWS,'orthographic_scale':1.20,'resolution':[1000,900]},indent=2))
print('HEADLESS '+json.dumps({'inspection':str(OUT/'boundary-inspection.json'),'groups':len(groups),'boundary_edges':len(boundary)}))
