"""Fit the accepted Smart Mesh head to Amber's existing unit mesh."""

from pathlib import Path
import sys

if '--atlas' in sys.argv:
    import numpy as np
    from PIL import Image
    from stage_scout import images_in_glb

    root, smart, output = map(Path, sys.argv[sys.argv.index('--atlas')+1:])
    output.mkdir(parents=True, exist_ok=True)
    images = images_in_glb(smart)
    head = next(im for name, im in images.items() if 'basecolor' in name.lower())
    srgb = np.asarray(head.resize((2048, 2048), Image.Resampling.LANCZOS), dtype=np.float32) / 255
    linear = np.where(srgb <= .04045, srgb/12.92, ((srgb+.055)/1.055)**2.4)
    lum = linear @ np.array([.2126,.7152,.0722], dtype=np.float32)
    blend = np.clip((lum-.025)/.275, 0, 1)[...,None]
    linear *= np.array([.57,.53,.49]) + blend*np.array([.43,.29,.23])
    encoded = np.where(linear < .0031308, 12.92*linear, 1.055*linear**(1/2.4)-.055)
    atlas = Image.new('RGB', (4096,4096), (190,150,132))
    body = Image.open(root/'amber-albedo-4k.png').convert('RGB')
    atlas.paste(body.resize((2048,2048), Image.Resampling.LANCZOS), (0,0))
    atlas.paste(Image.fromarray(np.uint8(np.round(encoded*255))), (2048,0))
    u,v = np.meshgrid(np.linspace(0,1,256), np.linspace(0,1,256))
    texture = 1.1*np.sin(25*u+17*v) + .7*np.sin(200*u)*np.sin(167*v)
    patch = np.stack((34+texture,36+texture,33+texture), axis=2)
    atlas.paste(Image.fromarray(np.uint8(np.round(patch))), (96,2176))
    atlas.save(output/'amber-smart-albedo.png')
    sys.exit()

import math
from array import array

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from inspect_amber import camera, point_bounds
from rebuild_head import cut_body, make_material, closed_rings


def atlas_lookup(atlas):
    lookup = atlas.copy()
    lookup.scale(512,512)
    pixels = array('f', [0])*(512*512*4)
    lookup.pixels.foreach_get(pixels)
    bpy.data.images.remove(lookup)
    return pixels


def texel(pixels, uv):
    u,v = uv
    index = 4*(min(511,max(0,int(v*512)))*512 + min(511,max(0,int(u*512))))
    return pixels[index:index+3]


def remove_scarf_remnant(head, pixels):
    bm = bmesh.new()
    bm.from_mesh(head.data)
    uv = bm.loops.layers.uv.active
    scraps = []
    for face in bm.faces:
        p = face.calc_center_median()
        if p.z > 1.468 or p.y > .136:
            continue
        u,v = sum((loop[uv].uv for loop in face.loops), Vector((0,0)))/len(face.loops)
        dark = max(texel(pixels, (.5+.5*u,.5+.5*v))) < .28
        under_jaw = abs(p.x) < .070 and p.z < 1.444 and p.y < .050
        shelf = p.z < 1.461 and abs(face.normal.z) > .79 and p.y > -.042
        if dark and (under_jaw or shelf):
            scraps.append(face)
    removed = set(scraps)
    rim = {edge for face in scraps for edge in face.edges
           if any(neighbor not in removed for neighbor in edge.link_faces)}
    bmesh.ops.delete(bm, geom=scraps, context='FACES')
    boundary = {v for edge in rim if edge.is_valid and edge.is_boundary for v in edge.verts
                if abs(v.co.x) < .073 and v.co.z < 1.451 and v.co.y < .056}
    for _ in range(2):
        bmesh.ops.smooth_vert(bm, verts=list(boundary), factor=.30,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(head.data)
    bm.free()
    print(f'Removed {len(scraps)} scarf-remnant triangles from the head')


def original_collar_rise(x, y):
    side = min(1., abs(x)/.062)
    rear = .5+.5*math.tanh((y-.015)/.034)
    return .014 + .013*rear + .018*side**2


def restore_cowl_color(body, pixels):
    mesh = body.data
    caps = mesh.attributes['Amber cowl cut']
    uv = mesh.uv_layers['UVMap'].uv
    for face in mesh.polygons:
        p = face.center
        if p.z < 1.408 or abs(p.x) > .087 or p.y > .119:
            continue
        center_uv = sum((uv[i].vector for i in face.loop_indices), Vector((0,0)))/len(face.loop_indices)
        r,g,b = texel(pixels, center_uv)
        if not caps.data[face.index].value and (r < .22 or r-b < .034):
            continue
        for i in face.loop_indices:
            vertex = mesh.vertices[mesh.loops[i].vertex_index].co
            u = min(.99,max(.01,(vertex.x+.09)/.18))
            v = min(.99,max(.01,(vertex.z-1.408)/.045))
            uv[i].vector = ((96+256*u)/4096, 1-(2176+256*v)/4096)


def run(density, output):
    scene = bpy.context.scene
    collection = bpy.data.collections.new('COL_Amber_Smart_Model')
    scene.collection.children.link(collection)
    source = bpy.data.objects['GEO-Amber-Unit']
    material = make_material(output/'amber-smart-albedo.png')
    atlas = next(node.image for node in material.node_tree.nodes if node.type == 'TEX_IMAGE')
    pixels = atlas_lookup(atlas)
    body = cut_body(source, collection, material, collar_height=original_collar_rise)
    for loop in body.data.uv_layers['UVMap'].uv:
        u,v = loop.vector
        loop.vector = (u*2/3, .5+(v-.25)*2/3)
    restore_cowl_color(body, pixels)
    with bpy.data.libraries.load(str(density), link=False) as (available, imported):
        imported.objects = [name for name in available.objects if name.endswith('Smart Mesh')]
    head, = imported.objects
    collection.objects.link(head)
    head.hide_viewport = head.hide_render = False
    bpy.context.view_layer.update()
    low, high = point_bounds([head])
    # Preserve the ear-to-ear span and set the crown to the turnaround height.
    size = .236/(high.x-low.x)
    fit = Matrix.Translation(Vector((-(low.x+high.x)*size/2, .041, 1.634-high.z*size)))
    head.data.transform(fit @ Matrix.Scale(size,4) @ head.matrix_world)
    head.matrix_world = Matrix.Identity(4)
    remove_scarf_remnant(head, pixels)
    for loop in head.data.uv_layers.active.uv:
        u,v = loop.vector
        loop.vector = (.5+.5*u, .5+.5*v)
    head.data.materials.clear()
    head.data.materials.append(material)
    for poly in head.data.polygons:
        poly.material_index = 0
    attr = head.data.attributes.new('Amber rebuilt head', 'BOOLEAN', 'POINT')
    attr.data.foreach_set('value', [True]*len(head.data.vertices))

    rings = []
    for z,xr,yr,yc in ((1.392,.028,.029,.031),(1.410,.025,.028,.033),
                       (1.428,.025,.027,.032),(1.442,.029,.032,.029)):
        rings.append([Vector((xr*math.sin(a),yc+yr*math.cos(a),z))
                      for a in (i*math.tau/48 for i in range(48))])
    uvs = [[(.24+i/5000, .24+j/5000) for i in range(48)] for j in range(len(rings))]
    closed_rings('GEO-Amber-Neck', rings, uvs, collection, material)
    for source_collection in source.users_collection:
        source_collection.hide_render = source_collection.hide_viewport = True
    source.name = 'GEO-Amber-Unit-original'
    bpy.ops.object.select_all(action='DESELECT')
    for obj in collection.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = 'GEO-Amber-Unit'
    scene.view_settings.exposure = -.92
    for light in bpy.data.lights:
        light.size *= 1.22
    scene.render.resolution_x = scene.render.resolution_y = 900
    center = Vector((0,.03,1.52))
    scene.camera = camera('CAM-Smart-head', center, (.45,-1,.025), .33, 1.0)
    scene.render.filepath = '//smart-head-preview.png'
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(output/'amber-smart-unit.blend'))
    scene.render.filepath = str(output/'smart-head-preview.png')
    bpy.ops.render.render(write_still=True)
    scene.camera = camera('CAM-Smart-side', center, (1,0,.01), .35, 1.0)
    scene.render.filepath = str(output/'smart-head-side.png')
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    run(*(Path(arg).resolve() for arg in sys.argv[sys.argv.index('--')+1:]))
