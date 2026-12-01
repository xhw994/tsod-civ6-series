import bpy,json,numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[1];B=R/'models/star-temple';O=B/'inspection/finish-v001'
bpy.ops.wm.open_mainfile(filepath=str(O/'shape-trial/shape.blend'));report={}
for name in ('GEO-hull','GEO-garden','GEO-palace','GEO-engine-01'):
 ob=bpy.data.objects[name];mat=ob.data.materials[0];im=next(n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image and ('basecolor' in n.image.name.lower() or 'basecolor' in n.name.lower()))
 a=np.array(im.pixels[:],dtype=np.float32).reshape(-1,4);valid=a[a[:,3]>.99,:3];q=np.round(valid[::16]*20)/20;colors,counts=np.unique(q,axis=0,return_counts=True);order=np.argsort(counts)[-12:][::-1]
 report[name]={'space':im.colorspace_settings.name,'top_colors':[(list(map(float,colors[i])),int(counts[i])) for i in order]}
(O/'palette-probe.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
