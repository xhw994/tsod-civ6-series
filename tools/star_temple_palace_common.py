"""F03 audit and fixed orthographic cameras for DSH background jobs."""
import bpy, bmesh, math, json, hashlib, struct
from mathutils import Vector
from pathlib import Path

def bounds(ob):
    vs=[ob.matrix_world @ v.co for v in ob.data.vertices]
    lo=[min(v[i] for v in vs) for i in range(3)]
    hi=[max(v[i] for v in vs) for i in range(3)]
    return lo,hi

def audit(ob):
    bpy.context.view_layer.update()
    me=ob.data; me.calc_loop_triangles()
    bm=bmesh.new();bm.from_mesh(me)
    bm.verts.ensure_lookup_table();bm.edges.ensure_lookup_table();bm.faces.ensure_lookup_table()
    todo=set(bm.verts);groups=[]
    while todo:
        seed=next(iter(todo));stack=[seed];vs=set()
        while stack:
            v=stack.pop()
            if v in vs:continue
            vs.add(v);todo.discard(v)
            stack.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in vs)
        fs={f for v in vs for f in v.link_faces}
        lo=[min(v.co[i] for v in vs) for i in range(3)]; hi=[max(v.co[i] for v in vs) for i in range(3)]
        groups.append({'vertices':len(vs),'faces':len(fs),'bbox_min':lo,'bbox_max':hi,'dimensions':[hi[i]-lo[i] for i in range(3)]})
    lo,hi=bounds(ob)
    uvhash={}
    for uv in me.uv_layers:
        h=hashlib.sha256()
        for l in uv.data:h.update(struct.pack('<2f',*l.uv))
        uvhash[uv.name]=h.hexdigest()
    result={'name':ob.name,'vertices':len(me.vertices),'tris':len(me.loop_triangles),'polygons':len(me.polygons),
            'dimensions':list(ob.dimensions),'bbox_min':lo,'bbox_max':hi,
            'matrix_world':[list(r) for r in ob.matrix_world],
            'boundary_edges':sum(e.is_boundary for e in bm.edges),'nonmanifold_edges':sum(not e.is_manifold for e in bm.edges),
            'inconsistent_manifold_edges':sum(e.is_manifold and not e.is_contiguous for e in bm.edges),
            'zero_area_faces':sum(f.calc_area()<1e-12 for f in bm.faces),
            'loose_vertices':sum(not v.link_edges for v in bm.verts),'loose_edges':sum(not e.link_faces for e in bm.edges),
            'signed_volume_local':bm.calc_volume(signed=True),'components':sorted(groups,key=lambda g:g['vertices'],reverse=True),
            'uv_layers':uvhash,'materials':[]}
    for mat in me.materials:
        data={'name':mat.name if mat else None,'image_nodes':[]}
        if mat and mat.use_nodes:
            for n in mat.node_tree.nodes:
                if n.type=='TEX_IMAGE':data['image_nodes'].append({'node':n.name,'image':n.image.name if n.image else None,'size':list(n.image.size) if n.image else None,'filepath':n.image.filepath if n.image else None,'packed':bool(n.image.packed_file) if n.image else False,'linked_outputs':[o.name for o in n.outputs if o.is_linked]})
        result['materials'].append(data)
    bm.free();return result

def render(objs, outdir, prefix, views=('front','side','top','bottom','upper'), neutral=False, scale=None, target=None):
    scene=bpy.context.scene;outdir=Path(outdir);outdir.mkdir(parents=True,exist_ok=True)
    scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True
    # DSH bootstrap configures GPU; do not claim a device without inspecting its receipt.
    scene.render.resolution_x=960;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
    scene.world.use_nodes=True;bg=scene.world.node_tree.nodes.get('Background')
    bg.inputs['Color'].default_value=(.18,.21,.25,1);bg.inputs['Strength'].default_value=.35
    bb=[bounds(o) for o in objs];lo=Vector([min(b[0][i] for b in bb) for i in range(3)]);hi=Vector([max(b[1][i] for b in bb) for i in range(3)])
    center=Vector(target) if target else (lo+hi)/2
    span=max(hi-lo);ortho=scale or span*1.33
    qc=bpy.data.collections.new('QC_TEMP');scene.collection.children.link(qc)
    def light(name,loc,power,size):
        d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size
        o=bpy.data.objects.new(name,d);qc.objects.link(o);o.location=Vector(loc)*span+center
        o.rotation_euler=(center-o.location).to_track_quat('-Z','Y').to_euler()
    light('QC-Key',(1,-1,2),45*span*span,span*.8)
    light('QC-Fill',(-1,-.4,.7),18*span*span,span)
    light('QC-Bottom',(.3,.2,-2),30*span*span,span)
    cd=bpy.data.cameras.new('QC-camera');cd.type='ORTHO';cd.ortho_scale=ortho
    cam=bpy.data.objects.new('QC-camera',cd);qc.objects.link(cam);scene.camera=cam
    dirs={'front':(0,-3,.0),'side':(3,0,0),'top':(0,0,3),'bottom':(0,0,-3),'upper':(1.4,-2.0,1.45)}
    gray=None
    if neutral:
        gray=bpy.data.materials.new('QC-neutral-gray');gray.use_nodes=True
        p=gray.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(.18,.18,.18,1);p.inputs['Roughness'].default_value=.6
        bpy.context.view_layer.material_override=gray
    for view in views:
        cam.location=center+Vector(dirs[view])*span;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(outdir/(prefix+'-'+view+'.png'));bpy.ops.render.render(write_still=True)
    bpy.context.view_layer.material_override=None;scene.camera=None
    for o in list(qc.objects):bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.collections.remove(qc)
    if gray:bpy.data.materials.remove(gray)
