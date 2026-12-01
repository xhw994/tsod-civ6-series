import bpy,bmesh,json,sys,math
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tools'))
from star_temple_palace_common import audit,render
B=R/'models/star-temple';O=B/'inspection/finish-v001';T=O/'textures';T.mkdir(exist_ok=True)
dest=B/'blender/star-temple-assembly-wip-v011.blend';assert not dest.exists()
bpy.ops.wm.open_mainfile(filepath=str(O/'capped-shape.blend'))
report={}
for name,slug in [('GEO-hull','hull'),('GEO-garden','garden'),('GEO-palace','palace'),('GEO-engine-01','engine')]:
 ob=bpy.data.objects[name];mat=ob.data.materials[0].copy();mat.name='MAT-'+slug+'-reference-finish';ob.data.materials[0]=mat
 # Shared engine mesh applies the material correction to all six instances.
 shell=slug in ('hull','garden');me=ob.data;new_faces=set()
 if shell:
  tag=me.attributes.get('finish_new_shell');assert tag
  new_faces={p.index for p in me.polygons if tag.data[p.index].value==1}
  uv=me.uv_layers.active
  for p in me.polygons:
   if p.index not in new_faces:
    for li in p.loop_indices:uv.data[li].uv.y=.25+.75*uv.data[li].uv.y
   else:
    angles=[math.atan2(me.vertices[me.loops[li].vertex_index].co.y,me.vertices[me.loops[li].vertex_index].co.x)/(2*math.pi)+.5 for li in p.loop_indices]
    if max(angles)-min(angles)>.5:angles=[a+1 if a<.5 else a for a in angles]
    for li,u in zip(p.loop_indices,angles):
     z=me.vertices[me.loops[li].vertex_index].co.z
     low,high=(.057,.135) if slug=='hull' else (.017,.081)
     uv.data[li].uv=(u,.015+.215*max(0,min(1,(z-low)/(high-low))))
 image_rows=[]
 for node in list(mat.node_tree.nodes):
  if node.type!='TEX_IMAGE' or not node.image:continue
  source=node.image;w,h=source.size;a=np.empty(w*h*4,dtype=np.float32);source.pixels.foreach_get(a);a=a.reshape(h,w,4)
  label=(node.name+' '+source.name).lower();base='basecolor' in label;normal='normal' in label
  if base:
   rgb=a[:,:,:3];lum=rgb.mean(axis=2);green=(rgb[:,:,1]>rgb[:,:,0]*1.045)&(rgb[:,:,1]>rgb[:,:,2]*1.025)
   ivory=(lum>.43)&(~green)&(rgb.max(axis=2)-rgb.min(axis=2)<.22)
   rgb[ivory]*=np.array([.98,.95,.89],dtype=np.float32)
   if slug=='hull':rgb[green]=np.clip(lum[green,None]*np.array([.85,1.12,.91])+np.array([.18,.20,.17]),0,1)
   elif slug=='palace':rgb[green]=np.clip(lum[green,None]*np.array([.42,.64,.48]),0,1)
   elif slug=='garden':rgb[green]=np.clip(lum[green,None]*np.array([.60,.82,.43]),0,1)
   a[:,:,:3]=rgb
  if shell:
   out=np.ones_like(a);top=int(h*.25);ys=np.linspace(0,h-1,h-top);i=np.floor(ys).astype(int);j=np.minimum(i+1,h-1);f=(ys-i)[:,None,None]
   out[top:]=a[i]*(1-f)+a[j]*f
   yy=np.arange(top)[:,None]/top;xx=np.arange(w)[None,:]/w
   if base:
    t=np.clip((yy-.12)/.8,0,1);bottom=np.array([.39,.405,.39]);upper=np.array([.77,.755,.71]);col=bottom[None,None,:]*(1-t[:,:,None])+upper[None,None,:]*t[:,:,None]
    out[:top,:,:3]=col
    seams=(np.minimum((xx*16)%1,1-(xx*16)%1)<.007)&(yy>.24)&(yy<.89)
    out[:top,:,:3]*=np.where(seams,.78,1)[:,:,None]
   elif normal:out[:top,:,:3]=(.5,.5,1)
   elif 'rough' in label:out[:top,:,:3]=.64
   elif 'metal' in label:out[:top,:,:3]=.35
   else:out[:top,:,:3]=a[:top,:,:3]
   a=out
  if not shell and not base:continue
  im=bpy.data.images.new(slug+'-'+node.name+'-finish',width=w,height=h,alpha=True);im.colorspace_settings.name=source.colorspace_settings.name;im.pixels.foreach_set(np.ascontiguousarray(a).ravel());im.filepath_raw=str(T/(slug+'-'+node.name.replace(' ','_')+'.png'));im.file_format='PNG';im.save();im.pack();node.image=im
  image_rows.append({'file':im.filepath_raw,'source':source.name,'role':node.name})
 for n in mat.node_tree.nodes:
  if n.type=='NORMAL_MAP':n.inputs['Strength'].default_value=.15
 report[slug]={'audit':audit(ob),'new_shell_faces':len(new_faces),'images':image_rows}
for o in bpy.context.scene.objects:o.hide_render=False
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(dest));(O/'material-report.json').write_text(json.dumps(report,indent=2))
obs=[o for o in bpy.context.scene.objects if o.type=='MESH'];render(obs,O,'finished',views=('upper','side','bottom'))
for name,label in [('GEO-hull','hull-finished'),('GEO-garden','garden-finished')]:
 ob=bpy.data.objects[name]
 for o in obs:o.hide_render=o!=ob
 render([ob],O,label,views=('upper','side'))
print('FINISH_MATERIAL_DONE',flush=True)
