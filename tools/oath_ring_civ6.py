"""Convert the Oath Ring FBXs and prepare the Civ VI SDK cook inputs."""

from argparse import ArgumentParser
from copy import deepcopy
import ctypes
from pathlib import Path
import json
import os
import re
import struct
import subprocess
from xml.etree import ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


NAME = 'TSOD_OathRing'
BUILDING = 'BUILDING_TSOD_SILVER_OATH_RING'
TILE = NAME + 'Tile'
MOVIE = NAME + 'Movie'
STRATEGIC = NAME + 'Strategic'
PACKAGES = {'TileBase': f'landmarks/{TILE}', 'WonderMovie': MOVIE,
            'StrategicView_Sprite': f'strategicview/{STRATEGIC}'}
# Fog look shared with the series' other wonder: dark outline, and vanilla's ochre ramp over luminance.
OUTLINE = (22, 15, 10)
RAMP_L = [0, 16, 47, 79, 111, 143, 175, 207, 239, 255]
RAMP = np.array([(63, 52, 15), (66, 55, 17), (86, 71, 29), (113, 92, 43), (132, 107, 54),
                 (152, 124, 66), (170, 138, 76), (194, 158, 91), (211, 171, 101), (216, 175, 104)])


def name(node, field, value):
    node.find(field).set('text', value)


def named(nodes, field, value):
    return next(node for node in nodes if node.find(field).get('text') == value)


def read(path):
    return ET.parse(path).getroot()


def write(doc, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(doc, space='\t')
    ET.ElementTree(doc).write(path, encoding='utf-8', xml_declaration=True)


def convert_geometry(importer, nexus, models, src, pantry):
    reference = read(pantry/'Geometries/WON_Stonehenge_StoneS.geo')
    expected = json.loads((models/'mesh-check.json').read_text(encoding='utf-8'))
    results = {}
    dll_dir = os.add_dll_directory(str(importer.parent))
    export = ctypes.WinDLL(str(importer)).ExportFBXScene
    export.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_char_p,
                       ctypes.c_bool, ctypes.c_bool, ctypes.c_void_p]
    export.restype = ctypes.c_bool
    for asset, geometry_class, expected_key in ((TILE,'LandmarkModel','civ6_ring'),
                                               (MOVIE,'WonderMovieModel','civ6_basin')):
        # Read back the native FGX to get the split vertex count and actual triangle group.
        fbx = models/'civ6'/f'{asset}.fbx'
        fgx = models/'civ6'/f'{asset}.fgx'
        if not export(os.fsencode(fbx), os.fsencode(asset), os.fsencode(fgx), False, False, None):
            raise RuntimeError(f'Official FBX importer failed for {fbx.name}')
        subprocess.run([str(nexus), 'export', str(fgx)], check=True, cwd=nexus.parent)
        cn6 = fgx.with_suffix('.cn6').read_text(encoding='utf-8')
        mesh_name, group_name = re.search(r'mesh:"([^\"]+)"\s+materials\s+"([^\"]+)"',cn6).groups()
        root_name = re.search(r'^0 "([^\"]+)" -1',cn6,re.M).group(1)
        assert cn6.count('mesh:"') == 1 and (mesh_name,group_name,root_name) == (asset,NAME,asset)
        verts, triangles = re.search(r'^vertices\s*\n(.*?)^triangles\s*\n(.*?)^end',cn6,re.M|re.S).groups()
        verts = np.asarray([[float(x) for x in row.split()[:15]] for row in verts.splitlines() if row.strip()])
        triangles = np.asarray([[int(x) for x in row.split()] for row in triangles.splitlines() if row.strip()])
        check = expected[expected_key]
        assert len(triangles) == check['triangles'] and np.isfinite(verts).all()
        assert set(triangles[:,-1]) == {0} and triangles[:,:3].min() >= 0 and triangles[:,:3].max() < len(verts)
        assert np.allclose(verts[:,:3].min(0),check['bounds_min'],atol=.001)
        assert np.allclose(verts[:,:3].max(0),check['bounds_max'],atol=.001)
        assert np.allclose(np.linalg.norm(verts[:,3:6],axis=1),1,atol=.001)
        model = deepcopy(reference)
        name(model,'m_Name',asset)
        name(model,'m_ModelName',root_name)
        name(model,'m_SourceFilePath',fbx.name)
        name(model,'m_SourceObjectName',root_name)
        name(model,'m_ClassName',geometry_class)
        name(model,'m_DataFiles/Element/m_RelativePath',fgx.name)
        name(model,'m_Tags/Element',geometry_class)
        name(model,'m_Bones/Element',root_name)
        mesh = model.find('m_Meshes/Element')
        name(mesh,'m_Name',mesh_name)
        name(mesh,'m_Groups/Element/m_Name',group_name)
        mesh.find('m_Groups/Element/m_nPrims').text = str(len(triangles))
        mesh.find('m_nPrimitiveCount').text = str(len(triangles))
        mesh.find('m_nVertexCount').text = str(len(verts))
        dst = src/'Geometries'/fgx.name
        write(model,dst.with_suffix('.geo'))
        dst.write_bytes(fgx.read_bytes())
        results[asset] = {'triangles':len(triangles),'vertices':len(verts),'group':group_name,
                          'min':verts[:,:3].min(0).tolist(),'max':verts[:,:3].max(0).tolist()}
    dll_dir.close()
    (models/'civ6'/'fgx-check.json').write_text(json.dumps(results,indent=2)+'\n',encoding='utf-8')


def texture(src, pantry, reference, lookup, source, side, rgb=True, normal=False):
    directory = src/'Textures'
    doc = read(pantry/'Textures'/f'{reference}.tex')
    name(doc,'m_Name',lookup)
    name(doc,'m_SourceFilePath',f'{lookup}.tga')
    name(doc,'m_SourceObjectName','')
    name(doc,'m_DataFiles/Element/m_RelativePath',f'{lookup}.dds')
    levels = side.bit_length()
    doc.find('m_Height').text = doc.find('m_Width').text = str(side)
    doc.find('m_NumMipMaps').text = str(levels-1)
    write(doc,directory/f'{lookup}.tex')
    dds = (pantry/'Textures'/f'{reference}.dds').read_bytes()
    header = bytearray(dds[:128])
    for offset, value in ((12,side),(16,side),(28,levels)):
        struct.pack_into('<I',header,offset,value)
    source = source.convert('RGBA' if rgb else 'L')
    buffer = [header]
    for level in range(levels):
        size = side >> level
        image = source.resize((size,size),Image.Resampling.LANCZOS)
        if normal:
            values = np.asarray(image,dtype=float).copy()
            xyz = values[:,:,:3]/127.5-1
            xyz /= np.linalg.norm(xyz,axis=2,keepdims=True)
            values[:,:,:3] = np.rint((xyz*.5+.5)*255)
            image = Image.fromarray(values.astype('uint8'))
        buffer.append(image.tobytes())
    (directory/f'{lookup}.dds').write_bytes(b''.join(buffer))


def strategic_texture(render):
    subject = render.crop(render.getbbox())
    subject.thumbnail((180,164),Image.Resampling.LANCZOS)
    x = (256-subject.width)//2
    y = (256-subject.height)//2
    shadow = Image.new('L',(256,256))
    d = ImageDraw.Draw(shadow)
    d.ellipse((x+14,y+subject.height*.52,x+subject.width+7,y+subject.height+6), fill=79)
    shadow = shadow.filter(ImageFilter.GaussianBlur(6))
    sprite = Image.new('RGBA',(256,256))
    sprite.putalpha(shadow)
    layer = Image.new('RGBA',(256,256))
    layer.alpha_composite(subject,(x,y))
    stroke = Image.new('RGBA',(256,256),OUTLINE+(0,))
    stroke.putalpha(layer.getchannel('A').filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(.7)))
    sprite.alpha_composite(stroke)
    sprite.alpha_composite(layer)
    build = sprite.copy()
    badge = Image.new('RGBA',(160,160))
    d = ImageDraw.Draw(badge)
    d.ellipse((32,32,128,128),fill=(42,74,63,245),outline=(246,212,139,255),width=5)
    d.polygon([(63,101),(71,108),(101,76),(93,68)],fill=(230,173,91))
    d.polygon([(79,55),(94,50),(114,67),(111,77),(99,90),(76,67)],fill=(246,224,169))
    build.alpha_composite(badge.resize((80,80),Image.Resampling.LANCZOS),(88,88))

    def revealed(img):
        lum = np.asarray(img.convert('L'),dtype=float)
        ramp = np.stack([np.interp(lum,RAMP_L,RAMP[:,i]) for i in range(3)],-1)
        tint = Image.fromarray(np.rint(ramp).astype('uint8')).convert('RGBA')
        tint.putalpha(img.getchannel('A'))
        return tint

    return {'Visible':sprite,'Revealed':revealed(sprite),
            'UnderConstruction_Visible':build,'UnderConstruction_Revealed':revealed(build)}


def blp(ref, asset, xlp, library):
    for key,value in {'m_EntryName':asset,'m_XLPClass':library,'m_XLPPath':f'{xlp}.xlp',
                      'm_BLPPackage':PACKAGES[library],'m_LibraryName':library}.items():
        name(ref,key,value)


def write_xlp(src, pantry, template, xlp, lib, entries):
    doc = read(pantry/'XLPs'/f'{template}.xlp')
    name(doc,'m_PackageName',PACKAGES[lib])
    items = doc.find('m_Entries')
    items.clear()
    for entry,obj in entries:
        row = ET.SubElement(items,'Element')
        ET.SubElement(row,'m_EntryID',text=entry)
        ET.SubElement(row,'m_ObjectName',text=obj)
    write(doc,src/'XLPs'/f'{xlp}.xlp')


def place_assets(src, pantry):
    doc = read(pantry/'Materials/WON_Stonehenge.mtl')
    name(doc,'m_Name',NAME)
    for param,channel in (('BaseColor','B'),('Normal','N'),('Gloss','G')):
        row = named(doc.find('m_CookParams/m_Values'),'m_ParamName',param)
        name(row,'m_ObjectName',f'{NAME}_{channel}')
    write(doc,src/'Materials'/f'{NAME}.mtl')

    tile = read(pantry/'Assets/WON_Stonehenge_StoneS.ast')
    for asset,lib in ((TILE,'TileBase'),(MOVIE,'WonderMovie')):
        doc = deepcopy(tile)
        name(doc,'m_Name',asset)
        name(doc,'m_ClassName',lib)
        name(doc,'m_Tags/Element',lib)
        model = doc.find('m_GeometrySet/m_ModelInstances/Element')
        name(model,'m_Name',asset)
        name(model,'m_GeoName',asset)
        for state in model.find('m_GroupStates'):
            name(state,'m_GroupName',NAME)
            name(state,'m_MeshName',asset)
            material = named(state.find('m_Values/m_Values'),'m_ParamName','Material')
            name(material,'m_ObjectName',NAME)
        if lib == 'WonderMovie':
            alhambra = read(pantry/'Assets/WON_Alhambra_movie.ast')
            path = 'm_BehaviorData/m_behaviorDataSets/m_attachmentPoints/m_Points'
            attachment = deepcopy(named(alhambra.find(path),'m_Name','Shrub_Round_Sm'))
            for field in ('m_Name','m_BoneName','m_ModelInstanceName'):
                name(attachment,field,MOVIE)
            blp(attachment.find('m_CookParams/m_Values/Element[m_EntryName]'),TILE,TILE,'TileBase')
            doc.find(path).append(attachment)
        write(doc,src/'Assets'/f'{asset}.ast')
    write_xlp(src,pantry,'tilebases',TILE,'TileBase',[(TILE,TILE)])
    write_xlp(src,pantry,'WonderMovie',MOVIE,'WonderMovie',[(BUILDING,MOVIE)])


def strategic_art(src, pantry, names):
    doc = read(pantry/'ArtDefs/StrategicView.artdef')
    root = doc.find('m_RootCollections')
    for collection in list(root):
        collection_name = collection.find('m_CollectionName').get('text')
        if collection_name not in ('Buildings','BuildingEntries'):
            root.remove(collection)
            continue
        for row in collection.findall('Element'):
            row_name = row.find('m_Name').get('text')
            if row_name not in names:
                collection.remove(row)
                continue
            name(row,'m_Name',names[row_name])
            if collection_name == 'Buildings':
                for ref in row.findall('.//Element[m_ElementName]'):
                    if ref.find('m_RootCollectionName').get('text') == 'BuildingEntries':
                        name(ref,'m_ElementName',names[row_name])
            else:
                suffix = 'UnderConstruction_' if row_name.endswith('_UnderConstruction') else ''
                values = row.find('m_Fields/m_Values')
                for visibility in ('Visible','Revealed'):
                    blp(named(values,'m_ParamName',f'{visibility}_XLPEntry'),
                        f'{STRATEGIC}_{suffix}{visibility}',STRATEGIC,'StrategicView_Sprite')
    write(doc,src/'ArtDefs/StrategicView.artdef')


def patch_project(src, names):
    buildings = src/'ArtDefs/Buildings.artdef'
    content = buildings.read_text(encoding='utf-8')
    for old,new in names.items():
        content = content.replace(f'<m_ElementName text="{old}"', f'<m_ElementName text="{new}"')
    buildings.write_text(content,encoding='utf-8',newline='\n')

    artdef = src/'ArtDefs/WonderMovie.artdef'
    content = artdef.read_text(encoding='utf-8')
    content = content.replace('m_EntryName text="BUILDING_STONEHENGE"',f'm_EntryName text="{BUILDING}"')
    content = content.replace('m_XLPPath text="WonderMovie.xlp"',f'm_XLPPath text="{MOVIE}.xlp"')
    content = content.replace('m_BLPPackage text="WonderMovie"',f'm_BLPPackage text="{MOVIE}"')
    artdef.write_text(content,encoding='utf-8',newline='\n')

    manifest = src/'TSODSilverEmpire.Art.xml'
    content = manifest.read_text(encoding='utf-8')
    sprite = '\t\t\t\t<Element text="StrategicView.artdef"/>'
    if sprite not in content:
        marker = '<consumerName text="StrategicView_Sprite"/>\n\t\t\t<relativeArtDefPaths>'
        assert content.count(marker) == 1
        content = content.replace(marker,marker+'\n'+sprite)
    for lib, package in PACKAGES.items():
        field = f'\t\t\t\t<Element text="{package}"/>'
        if field not in content:
            marker = f'<libraryName text="{lib}"/>\n\t\t\t<relativePackagePaths>'
            assert content.count(marker) == 1
            content = content.replace(marker,marker+'\n'+field)
    manifest.write_text(content,encoding='utf-8',newline='\n')


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument('--pantry',type=Path,required=True)
    parser.add_argument('--importer',type=Path,required=True)
    parser.add_argument('--nexus',type=Path,required=True)
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[1]
    models,src = repo/'models/oath-ring',repo/'src'
    convert_geometry(args.importer,args.nexus,models,src,args.pantry)
    for kind in ('B','N','G'):
        lookup = f'{NAME}_{kind}'
        texture(src,args.pantry,f'Stonehenge_{kind}',lookup,
                Image.open(models/'textures'/f'{lookup}.png'),1024,rgb=kind!='G',normal=kind=='N')
    place_assets(src,args.pantry)
    sprites = strategic_texture(Image.open(models/'views/strategic.png').convert('RGBA'))
    names = {old:f'{STRATEGIC}{old.removeprefix("Stonehenge")}'
             for old in ('Stonehenge','Stonehenge_UnderConstruction','Stonehenge_Pillaged')}
    for key,image in sprites.items():
        texture(src,args.pantry,'Wonders_Stonehenge_Visible',f'{STRATEGIC}_{key}',image,256)
    write_xlp(src,args.pantry,'StrategicView_Buildings',STRATEGIC,'StrategicView_Sprite',
              [(f'{STRATEGIC}_{key}',f'{STRATEGIC}_{key}') for key in sprites])
    strategic_art(src,args.pantry,names)
    patch_project(src,names)


if __name__ == '__main__':
    main()
