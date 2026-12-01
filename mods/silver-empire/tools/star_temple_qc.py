"""Shared fixed, two-sided lighting and cameras; never saved into the asset."""
import bpy
from pathlib import Path
from mathutils import Vector

VIEWS={'top':((0,0,2),(0,0,0.10)), 'bottom':((0,0,-2),(0,0,0.10)),
       'upper':((1.1,-1.45,1.35),(0,0,0.10)), 'lower':((1.1,-1.45,-1.0),(0,0,0.10))}

def render_views(out, prefix):
    out=Path(out);out.mkdir(parents=True,exist_ok=True)
    scene=bpy.context.scene;scene.render.engine='CYCLES'
    scene.cycles.samples=24;scene.cycles.use_denoising=True
    scene.render.resolution_x=1000;scene.render.resolution_y=900;scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get('Background')
    bg.inputs['Color'].default_value=(0.26,0.29,0.34,1);bg.inputs['Strength'].default_value=0.55
    coll=bpy.data.collections.new('QC-temporary-not-saved');scene.collection.children.link(coll)
    for name,loc,power,size in [('QC-key',(0.5,-0.5,1.3),55,1),('QC-fill',(-0.8,0.2,0.6),30,1),('QC-lower',(0.4,-0.4,-1.0),65,1)]:
        d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size
        o=bpy.data.objects.new(name,d);coll.objects.link(o);o.location=loc
        o.rotation_euler=(Vector((0,0,0.10))-o.location).to_track_quat('-Z','Y').to_euler()
    cd=bpy.data.cameras.new('QC-camera');cd.type='ORTHO';cd.ortho_scale=1.20;cd.lens=50
    cam=bpy.data.objects.new('QC-camera',cd);coll.objects.link(cam);scene.camera=cam
    for view,(loc,target) in VIEWS.items():
        cam.location=loc;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(out/(prefix+'-'+view+'.png'));bpy.ops.render.render(write_still=True)

