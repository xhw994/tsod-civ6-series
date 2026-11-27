"""Build the authoring scene, triangulated Civ VI FBX and orthographic previews."""

import argparse
import json
from math import cos, pi, radians, sin
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from oath_ring_textures import TILES


ASSET = 'TSOD_OathRing'
RADIUS = 5.62
FRONT = -pi / 2


class MeshPart:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.uvs = []

    def points(self, coords):
        start = len(self.vertices)
        self.vertices.extend(coords)
        return list(range(start, len(self.vertices)))

    def face(self, indices, tile, uv=None, smooth=False):
        if uv is None:
            uv = [(0, 0), (1, 0), (1, 1), (0, 1)] if len(indices) == 4 else [(0, 0), (1, 0), (.5, 1)]
        index = TILES.index(tile)
        self.faces.append((indices, smooth))
        self.uvs.append([((index % 4 + .04 + u*.92)/4, (3 - index//4 + .04 + v*.92)/4) for u, v in uv])

    def cap(self, ring, tile, reverse=False):
        coords = [self.vertices[i] for i in ring]
        center = tuple(sum(v[j] for v in coords)/len(coords) for j in range(3))
        middle, = self.points([center])
        for i, v in enumerate(ring):
            edge = [v, ring[(i+1) % len(ring)]]
            self.face([middle, *edge[::-1]] if reverse else [middle, *edge], tile)

    def mesh_object(self, name, material, collection):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], [f for f, _ in self.faces])
        mesh.update()
        mesh.materials.append(material)
        uv_layer = mesh.uv_layers.new(name='UVMap')
        for polygon, (_, smooth), uvs in zip(mesh.polygons, self.faces, self.uvs):
            polygon.use_smooth = smooth
            for loop, uv in zip(polygon.loop_indices, uvs):
                uv_layer.data[loop].uv = uv
        obj = bpy.data.objects.new(name, mesh)
        collection.objects.link(obj)
        return obj


def frame(angle, radial):
    def position(x, y, z):
        return ((radial+y)*cos(angle)+x*sin(angle), (radial+y)*sin(angle)-x*cos(angle), z)
    return position


def block(part, position, levels, tiles, corner=.16):
    rings = []
    for z, width, depth in levels:
        a, b = width/2, depth/2
        c = min(width, depth) * corner
        points = [(-a+c,-b), (a-c,-b), (a,-b+c), (a,b-c),
                  (a-c,b), (-a+c,b), (-a,b-c), (-a,-b+c)]
        rings.append(part.points(position(x,y,z) for x,y in points))
    for low, high, tile in zip(rings, rings[1:], tiles):
        for i in range(8):
            j = (i+1) % 8
            side_tile = 'stone_trim' if tile == 'ivory' and i % 2 else tile
            part.face([low[i], low[j], high[j], high[i]], side_tile)
    part.cap(rings[0], tiles[0], True)
    part.cap(rings[-1], tiles[-1])


def moulding(part, profile, start, end, segments, tiles, caps=False):
    angles = [start + (end-start)*i/segments for i in range(segments+1)]
    rings = [part.points((r*cos(a), r*sin(a), z) for r,z in profile) for a in angles]
    for i, (left, right) in enumerate(zip(rings, rings[1:])):
        for j, tile in enumerate(tiles):
            k = (j+1) % len(profile)
            if tile == 'beam':
                uv = [(i/segments, .04), ((i+1)/segments, .04), ((i+1)/segments, .96), (i/segments, .96)]
            else:
                uv = None
            part.face([left[j], right[j], right[k], left[k]], tile, uv)
    if caps:
        part.cap(rings[0], 'shadow')
        part.cap(rings[-1], 'shadow', True)


def leaf(part, position, width, height, bottom, depth, tile, outward=1):
    contour = [(0,0), (.44,.09), (.82,.27), (1,.49), (.80,.68), (.47,.83), (0,1),
               (-.47,.83), (-.80,.68), (-1,.49), (-.82,.27), (-.44,.09)]
    ring = part.points(position(x*width/2, depth, bottom+z*height) for x,z in contour)
    center, = part.points([position(0, depth+.018*outward, bottom+height/2)])
    for i, (x,z) in enumerate(contour):
        j = (i+1) % len(contour)
        nx, nz = contour[j]
        indices = [center, ring[i], ring[j]]
        uv = [(.5,.5), (.5+x*.47,.04+z*.92), (.5+nx*.47,.04+nz*.92)]
        part.face(indices[::-1] if outward > 0 else indices, tile, uv[::-1] if outward > 0 else uv)


def rod(part, a, b, radius, tile, sides=8):
    a, b = Vector(a), Vector(b)
    axis = (b-a).normalized()
    first = axis.cross(Vector((0,0,1)))
    if first.length < .01:
        first = axis.cross(Vector((0,1,0)))
    first = first.normalized()
    second = axis.cross(first)
    shift = [radius*(first*cos(2*pi*i/sides)+second*sin(2*pi*i/sides)) for i in range(sides)]
    low = part.points(tuple(a+v) for v in shift)
    high = part.points(tuple(b+v) for v in shift)
    for i in range(sides):
        j = (i+1) % sides
        part.face([low[i], low[j], high[j], high[i]], tile, smooth=True)
    part.cap(low, tile, True)
    part.cap(high, tile)


def pier(angle, gate):
    part = MeshPart()
    p = frame(angle, RADIUS)
    scale = 1.12 if gate else 1.0

    def stone(levels, tiles):
        block(part, p, [(z, a*scale, b) for z,a,b in levels], tiles)

    stone([(0,1.45,1.44), (.065,1.51,1.51), (.18,1.49,1.49), (.24,1.37,1.37),
           (.36,1.30,1.30), (.42,1.23,1.20)], ['shadow','ivory','stone_trim','ivory','stone_trim'])
    stone([(.42,1.14,1.15), (.49,1.19,1.19), (.70,1.17,1.17), (.76,1.06,1.07),
           (.80,1.03,1.03)], ['ivory','ivory','stone_trim','gold'])
    stone([(.79,.98,1.00), (.89,1.00,1.00), (1.61,.92,.94), (2.59,.81,.87),
           (3.38,.79,.86), (3.48,.91,.96)], ['stone_trim','ivory','ivory','ivory','stone_trim'])
    stone([(3.47,.91,.96), (3.51,.96,1.01), (3.57,.96,1.01), (3.64,1.07,1.14),
           (3.77,1.20,1.26), (3.88,1.23,1.31), (3.93,1.27,1.34)],
          ['shadow','gold','ivory','ivory','stone_trim','stone_trim'])
    for sign in (-1, 1):
        def panel(x, offset, z):
            return p(x, sign*(.503 - .031*max(0,z-.89)) + offset, z)

        leaf(part, panel, .68*scale, 2.37, .87, sign*.024, 'gold', sign)
        leaf(part, panel, .565*scale, 2.17, .97, sign*.044, 'leaf', sign)
        for x in (-.38, .38):
            rod(part, p(x*scale, sign*.499, .90), p(x*scale*.83, sign*.452, 3.36), .035, 'stone_trim', 6)
        leaf(part, p, .33*scale, .23, .49, sign*.604, 'jade', sign)
    return part


def lintel(start, end):
    part = MeshPart()
    gap = .0025
    profile = [(4.98,3.88), (6.19,3.88), (6.24,3.94), (6.38,3.98), (6.38,4.07),
               (6.32,4.11), (6.32,4.46), (6.48,4.48), (6.48,4.55), (6.39,4.63),
               (4.83,4.63), (4.74,4.55), (4.74,4.48), (4.91,4.46), (4.91,4.11), (4.98,4.07)]
    tiles = ['shadow','stone_trim','ivory','gold','stone_trim','beam','stone_trim','gold',
             'stone_trim','ivory','stone_trim','gold','stone_trim','beam','stone_trim','ivory']
    moulding(part, profile, start+gap, end-gap, 10, tiles, True)
    # Three masonry cap blocks crown each span, separated by narrow joints.
    for i in range(3):
        a = start+(end-start)*i/3
        b = start+(end-start)*(i+1)/3
        moulding(part, [(4.93,4.625),(6.29,4.625),(6.26,4.71),(6.19,4.755),(5.02,4.755),(4.96,4.71)],
                 a+.003, b-.003, 4, ['shadow','ivory','stone_trim','ivory','stone_trim','ivory'], True)
    return part


def flag(angle, width, length, tile):
    part = MeshPart()
    p = frame(angle, 5.43)
    top = 3.68
    rod(part, p(-width*.62, 0, top), p(width*.62, 0, top), .041, 'gold')
    for sign in (-1, 1):
        x = sign*width*.53
        rod(part, p(x, 0, top), p(x, 0, 3.94), .030, 'shadow')
    segments = 12
    for sign in (-1, 1):
        strips = []
        for row in range(5):
            v = row / 4
            points = []
            for col in range(segments+1):
                x = col/segments-.5
                tail = .20*abs(x)*2
                points.append(p(x*width, sign*.005, top-v*(length-tail*v**5)))
            strips.append(part.points(points))
        for row in range(4):
            for col in range(segments):
                corners = [strips[row][col], strips[row+1][col], strips[row+1][col+1], strips[row][col+1]]
                u0,u1 = col/segments,(col+1)/segments
                v0,v1 = 1-row/4,1-(row+1)/4
                uv = [(u0,v0),(u0,v1),(u1,v1),(u1,v0)]
                part.face(corners[::-1] if sign > 0 else corners, tile, uv[::-1] if sign > 0 else uv)
    return part


def pool():
    part = MeshPart()
    plinth = [(2.37,0),(2.78,0),(2.85,.055),(2.85,.145),(2.76,.195),(2.71,.21),(2.71,.25),
              (2.68,.29),(2.68,.405),(2.73,.425),(2.73,.47),(2.65,.51),(2.49,.52),(2.37,.40)]
    moulding(part, plinth, 0, 2*pi, 80, ['shadow','ivory','ivory','stone_trim','ivory','gold','stone_trim',
                                        'jade','gold','stone_trim','ivory','stone_trim','shadow','shadow'])
    for i in range(40):
        a, b = 2*pi*i/40, 2*pi*(i+1)/40
        moulding(part, [(2.22,.46),(2.58,.46),(2.62,.56),(2.55,.62),(2.28,.62),(2.20,.57)],
                 a+.004,b-.004,2,['shadow','ivory','stone_trim','ivory','gold','jade'],True)
    profile = [(2.20,.46),(2.28,.46),(2.30,.49),(2.29,.516),(2.20,.516),(2.18,.49)]
    moulding(part, profile, 0, 2*pi, 80, ['shadow','jade','gold','gold','jade','shadow'])
    segments = 96
    points = [(cos(2*pi*j/segments), sin(2*pi*j/segments)) for j in range(segments)]
    rim = part.points((2.265*x,2.265*y,.474) for x,y in points)
    center, = part.points([(0,0,.474)])
    for i, p in enumerate(points):
        j = (i+1) % segments
        part.face([center,rim[i],rim[j]], 'water', [(.5,.5), (.5+.5*p[0],.5+.5*p[1]),
                                                   (.5+.5*points[j][0],.5+.5*points[j][1])])
    return part


def chair(angle):
    part = MeshPart()
    # The far figures in the scene reference occupy about 33 px against a
    # 255 px ring. Keep the seat back at roughly 10% of the ring height.
    place = frame(angle, 3.31)

    def p(x, y, z):
        scale = .46
        return place(x*scale,y*scale,z*scale)

    for x in (-.265, .265):
        for y in (-.22, .22):
            def leg(dx, dy, z):
                return p(x+dx, y+dy, z)

            top = .55 if y < 0 else .39
            block(part, leg, [(0,.145,.151),(top,.112,.122)], ['ivory'])

        def arm(dx, y, z):
            return p(x*1.23+dx, y, z)

        block(part, arm, [(.52,.129,.51),(.606,.139,.55)], ['stone_trim'], .21)

    block(part, p, [(.35,.72,.61),(.382,.78,.66),(.425,.73,.61)], ['shadow','stone_trim'])
    block(part, p, [(.425,.63,.51),(.484,.60,.47)], ['jade'], .23)

    def back(x, y, z):
        return p(x,y+.247+.088*(z-.403),z)

    block(part, back, [(.403,.681,.156),(.87,.652,.147),(.974,.51,.142),
                       (1.028,.29,.123)], ['ivory','stone_trim','gold'], .19)
    for sign in (-1, 1):
        leaf(part, back, .32, .36, .54, sign*.085, 'jade', sign)
    return part


def shrub(part, place, x, y, width, depth, height, random):
    angles = [j*pi/3+random.uniform(-.16,.16) for j in range(6)]
    foliage_rim = [random.uniform(.84,1.05) for _ in angles]
    rings = []
    for scale, z in ((.53,0), (1,.31), (.67,.81)):
        ring = part.points(place(x+cos(a)*width*scale*r,y+sin(a)*depth*scale*r,
                                 height*z*random.uniform(.92,1.1))
                           for a,r in zip(angles,foliage_rim))
        rings.append(ring)
    for tier, (bottom, top) in enumerate(zip(rings,rings[1:])):
        v = .12+.35*tier
        for i in range(6):
            j = (i+1)%6
            u = .55+.13*(i%3)
            part.face([bottom[i],bottom[j],top[j],top[i]],'foliage',
                      [(u,v),(u+.13,v),(u+.13,v+.35),(u,v+.35)],smooth=True)
    for ring, z, reverse in ((rings[0],0,True),(rings[-1],height,False)):
        center, = part.points([place(x+.08*width,y-.13*depth,z)])
        uv = [(.74+.18*cos(a),.5+.39*sin(a)) for a in angles]
        for i in range(6):
            j = (i+1)%6
            a,b = (j,i) if reverse else (i,j)
            part.face([center,ring[a],ring[b]],'foliage',[(.74,.5),uv[a],uv[b]],smooth=True)
    for i in range(6):
        bearing = angles[i]+random.uniform(-.22,.22)
        dx,dy = cos(bearing)*width,sin(bearing)*depth
        spread = random.uniform(.93,1.28)
        start = Vector(place(x+dx*.28,y+dy*.28,height*random.uniform(.83,.97)))
        tip = Vector(place(x+dx*spread,y+dy*spread,height*random.uniform(.27,.79)))
        green_leaf(part,start,tip,min(width,depth)*random.uniform(.28,.48))


def green_leaf(part, start, tip, width):
    sideways = (tip-start).cross(Vector((0,0,1))).normalized()*width
    midpoint = start.lerp(tip,.49)
    points = (start,midpoint+sideways,tip,midpoint-sideways)
    for reverse in (False, True):
        shift = Vector((0,0,-.002 if reverse else 0))
        indices = part.points(tuple(p+shift) for p in points)
        uv = ((.25,0),(.07,.51),(.25,1),(.43,.51))
        for corners in ((0,1,2),(0,2,3)):
            order = corners[::-1] if reverse else corners
            part.face([indices[i] for i in order],'foliage',[uv[i] for i in order])


def flower(part, place, x, y, z, radius, color):
    center, = part.points([place(x,y,z)])
    for i in range(8):
        a = i*pi/4
        l,r = part.points(place(x+radius*cos(a+d),y+radius*sin(a+d),z+.027)
                           for d in (-.22,.22))
        part.face([center,l,r],color)


def garden(angle, span, index):
    part = MeshPart()
    random = Random(index+342)
    place = frame(angle,4.26)
    spread = min(.53,span*1.04)
    for x,y in ((-spread,.13),(0,-.09),(spread,.16)):
        shrub(part,place,x,y,random.uniform(.31,.43),random.uniform(.18,.31),
              random.uniform(.25,.43),random)
    for x,y in ((-spread*.62,-.23),(spread*.61,-.21)):
        base = Vector(place(x,y,.028))
        for i in range(5):
            bearing = i*2*pi/5+random.uniform(-.27,.27)
            reach = random.uniform(.16,.33)
            tip = base+Vector((reach*cos(bearing),reach*sin(bearing),random.uniform(.27,.56)))
            green_leaf(part,base,tip,random.uniform(.039,.075))
    flower(part,place,-spread,.06,.35,.086,'stone_trim')
    flower(part,place,.11,.03,.40,.069,'gold' if index%3==1 else 'stone_trim')
    return part


def gate_crest():
    part = MeshPart()
    p = frame(FRONT, RADIUS)
    block(part, p, [(4.64,1.50,1.42),(4.77,1.60,1.52),(4.86,1.57,1.45),
                    (5.01,1.33,1.35),(5.53,.97,1.05),(5.64,.58,.78),(5.71,.25,.57)],
          ['shadow','gold','stone_trim','ivory','stone_trim','gold'], .25)
    for sign in (-1, 1):
        def panel(x, offset, z):
            return p(x, sign*(.773-max(0,z-4.77)*.329)+offset, z)

        leaf(part, panel,.89,.91,4.73,sign*.014,'gold',sign)
        leaf(part, panel,.73,.78,4.79,sign*.031,'crest',sign)
        for side in (-1,1):
            rod(part,p(side*.48,sign*.874,4.73),p(side*.95,sign*.721,4.76),.047,'gold')
    return part


def approach():
    part = MeshPart()
    for i, (radial,width,depth) in enumerate(((6.07,1.72,.71),(5.16,1.43,.60),(4.36,1.31,.56),
                                               (3.63,1.14,.53),(2.98,.99,.49))):
        p = frame(FRONT, radial)
        block(part,p,[(0,width,depth),(.05,width,depth),(.10,width-.07,depth-.07)],
              ['shadow','stone_trim'],.13)
        if i == 0:
            block(part,p,[(.101,.54,.42),(.113,.51,.40)],['jade'],.34)
    return part


def make_material(atlas):
    material = bpy.data.materials.new(ASSET)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    bsdf.location = (300,260)
    for i, (map_id, label) in enumerate((('B','BaseColor'),('N','Normal'),('G','Gloss'))):
        node = nodes.new('ShaderNodeTexImage')
        node.label = label
        node.location = (-500, 300-i*285)
        node.image = bpy.data.images.load(str(atlas / f'{ASSET}_{map_id}.png'))
        if map_id != 'B':
            node.image.colorspace_settings.name = 'Non-Color'
        node.image.pack()
        if map_id == 'B':
            links.new(node.outputs['Color'], bsdf.inputs['Base Color'])
        elif map_id == 'N':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.inputs['Strength'].default_value = .6
            normal.location = (-150,75)
            links.new(node.outputs['Color'],normal.inputs['Color'])
            links.new(normal.outputs[0],bsdf.inputs['Normal'])
        else:
            invert = nodes.new('ShaderNodeMath')
            invert.operation = 'SUBTRACT'
            invert.inputs[0].default_value = 1
            invert.location = (-145,-170)
            links.new(node.outputs['Color'],invert.inputs[1])
            links.new(invert.outputs[0],bsdf.inputs['Roughness'])
    return material


def aim(obj, target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


def render_setup(scene):
    studio = bpy.data.collections.new('Studio')
    scene.collection.children.link(studio)
    for name, loc, color, power, size in (
        ('Warm key',(-6,-8,13),(1,.86,.69),2050,8),
        ('Cool fill',(7,-1,7),(.70,.86,1),1100,10),
        ('Rim',(-2,8,11),(1,.96,.80),2550,7),
    ):
        light = bpy.data.lights.new(name,'AREA')
        light.color,light.energy,light.size = color,power,size
        obj = bpy.data.objects.new(name,light)
        obj.location = loc
        studio.objects.link(obj)
        aim(obj,(0,0,2))
    world = bpy.data.worlds.new('Studio background')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (.075,.112,.121,1)
    world.node_tree.nodes['Background'].inputs[1].default_value = .55
    scene.world = world
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = 'AgX'
    cameras = {}
    for name, location, target, scale in (
        ('hero',(9.4,-16.8,30.5),(0,0,1.9),15.6),
        ('front',(0,-22,2.83),(0,0,2.83),14.45),
        ('side',(22,0,2.83),(0,0,2.83),14.45),
        ('top',(0,0,22),(0,0,0),14.45),
    ):
        lens = bpy.data.cameras.new(name)
        lens.type,lens.ortho_scale = 'ORTHO',scale
        camera = bpy.data.objects.new(name,lens)
        camera.location = location
        studio.objects.link(camera)
        if name != 'top':
            aim(camera,target)
        cameras[name] = camera
    scene.camera = cameras['hero']
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                area.spaces.active.region_3d.view_perspective = 'CAMERA'
                area.spaces.active.shading.color_type = 'TEXTURE'
    return cameras


def export_mesh(scene, selected, out, unit_scale, name):
    bpy.ops.object.select_all(action='DESELECT')
    for obj in selected:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = selected[0]
    bpy.ops.object.duplicate()
    if len(selected) > 1:
        bpy.ops.object.join()
    mesh = bpy.context.object
    mesh.name = name
    mesh.data.name = name
    mesh.scale = (unit_scale,)*3
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    mod = mesh.modifiers.new('Triangulate for SDK','TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=mod.name)
    assert not mesh.data.validate() and len(mesh.data.uv_layers) == len(mesh.data.materials) == 1
    mesh.data.calc_tangents()
    assert all(len(p.vertices) == 3 and p.area > 0 for p in mesh.data.polygons)
    assert all(loop.tangent.length > .99 and abs(loop.tangent.dot(loop.normal)) < .0001 for loop in mesh.data.loops)
    source_verts = [v.co.copy() for v in mesh.data.vertices]
    footprint = [max(abs(v.x*cos(i*pi/3)+v.y*sin(i*pi/3)) for v in source_verts) for i in range(3)]
    data = {'blender': bpy.app.version_string, 'axis_forward': 'Y', 'axis_up': 'Z',
            'source_front': '-Y', 'uv_layers': 1, 'material_groups': 1,
            'triangles': len(mesh.data.polygons), 'vertices': len(mesh.data.vertices),
            'unscaled_footprint_hex_apothem': max(footprint)/unit_scale,
            'scale_applied': unit_scale, 'bounds_min': [min(v[i] for v in source_verts) for i in range(3)],
            'bounds_max': [max(v[i] for v in source_verts) for i in range(3)]}
    assert abs(data['bounds_min'][2]) < 1e-6
    filename = out / f'{name}.fbx'
    bpy.ops.export_scene.fbx(filepath=str(filename), use_selection=True, object_types={'MESH'},
                             axis_forward='Y',axis_up='Z',global_scale=1,apply_unit_scale=True,
                             apply_scale_options='FBX_SCALE_UNITS',mesh_smooth_type='FACE',use_tspace=True,bake_anim=False,
                             path_mode='COPY',embed_textures=True)
    bpy.data.objects.remove(mesh, do_unlink=True)
    before = set(scene.objects)
    bpy.ops.import_scene.fbx(filepath=str(filename))
    reloaded, = set(scene.objects)-before
    pts = [reloaded.matrix_world @ v.co for v in reloaded.data.vertices]
    expected = [list(reloaded.location),[min(v[i] for v in pts) for i in range(3)],[max(v[i] for v in pts) for i in range(3)]]
    assert all(abs(a-b) < 1e-4 for pair in zip(([0,0,0],data['bounds_min'],data['bounds_max']),expected)
               for a,b in zip(*pair)), expected
    assert len(reloaded.data.polygons) == data['triangles'] and len(reloaded.data.uv_layers) == 1
    assert len(reloaded.data.materials) == 1 and reloaded.parent is None
    data['fbx_round_trip'] = 'PASS'
    bpy.data.objects.remove(reloaded,do_unlink=True)
    return data


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('output', type=Path)
    parser.add_argument('--scale',type=float,default=25.0)
    parser.add_argument('--render-only',action='store_true')
    args = parser.parse_args(sys.argv[sys.argv.index('--')+1:])
    out = args.output.resolve()
    if args.render_only:
        bpy.ops.wm.open_mainfile(filepath=str(out/'oath-ring.blend'))
        scene = bpy.context.scene
        cameras = {name:bpy.data.objects[name] for name in ('hero','front','side','top')}
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.unit_settings.system = 'METRIC'
        model = bpy.data.collections.new('Oath Ring | completed')
        scene.collection.children.link(model)
        material = make_material(out/'textures')
        angles = [FRONT+radians(a) for a in (21,46,75,105,135,165,195,225,255,285,314,339)]
        flags = ('blue_flag','forest_flag','red_flag','ivory_flag','violet_flag','ochre_flag',
                 'blue_flag','red_flag','forest_flag','ivory_flag','violet_flag')
        for i,a in enumerate(angles):
            b = angles[i+1] if i+1 < len(angles) else angles[0]+2*pi
            pier(a, i in (0,11)).mesh_object(f'Pier {i+1:02}',material,model)
            chair(a).mesh_object(f'Chair {i+1:02}',material,model)
            lintel(a,b).mesh_object(f'Lintel {i+1:02}',material,model)
            if i < 11:
                flag((a+b)/2, .78+.10*(i%3), 1.49+.12*(i%3), flags[i]).mesh_object(f'Banner {i+1:02}',material,model)
                garden((a+b)/2,b-a,i).mesh_object(f'Planting {i+1:02}',material,model)
        basin = pool().mesh_object('Central reflecting pool',material,model)
        gate_crest().mesh_object('Entrance crest',material,model)
        approach().mesh_object('Entrance stepping stones',material,model)
        cameras = render_setup(scene)
        bpy.ops.wm.save_as_mainfile(filepath=str(out/'oath-ring.blend'))
        data = export_mesh(scene,list(model.objects),out,args.scale,ASSET)
        assert 15000 <= data['triangles'] <= 30000, data
        sdk = out/'civ6'
        sdk.mkdir(exist_ok=True)
        data['civ6_ring'] = export_mesh(scene,[obj for obj in model.objects if obj != basin],sdk,args.scale,ASSET+'Tile')
        data['civ6_basin'] = export_mesh(scene,[basin],sdk,args.scale,ASSET+'Movie')
        (out/'mesh-check.json').write_text(json.dumps(data,indent=2)+'\n',encoding='utf-8')
        print(data,flush=True)

    previews = out/'views'
    previews.mkdir(exist_ok=True)
    for name, camera in cameras.items():
        scene.camera = camera
        scene.render.resolution_x = 1120
        scene.render.resolution_y = 1120 if name in ('hero','top') else 650
        scene.render.film_transparent = False
        scene.render.filepath = str(previews/f'{name}.png')
        bpy.ops.render.render(write_still=True)
    scene.camera = cameras['hero']
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.film_transparent = True
    scene.render.filepath = str(previews/'strategic.png')
    bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
