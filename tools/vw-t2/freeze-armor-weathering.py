"""Freeze original T2 armor boundary-distance fields before mesh simplification.
Background Blender REVIEW.blend --python THIS -- FRESH_OUTPUT.
Creates a packed material derivative; no runtime or original geometry writes.
"""
import bpy,numpy as np,os,json,sys
from pathlib import Path
assert bpy.app.background
OUT=str(Path(sys.argv[sys.argv.index('--')+1]).resolve())
assert not Path(OUT).exists(), 'Choose a fresh output directory'
Path(OUT).mkdir(parents=True)
s=bpy.context.scene;s.frame_set(1)
report=[]
for o in s.objects:
 if o.type!='MESH' or not o.data.attributes.get('T2_Grunge_EdgeDistance'):continue
 me=o.data;me.calc_loop_triangles();pos=np.array([v.co[:] for v in me.vertices]);value=np.array([a.value for a in me.attributes['T2_Grunge_EdgeDistance'].data])
 axes=[1,2] if o.name.startswith('Side ') else [0,2]
 lo=pos[:,axes].min(axis=0)-.002;hi=pos[:,axes].max(axis=0)+.002;span=hi-lo
 size=1024;uv=(pos[:,axes]-lo)/span*(size-1);field=np.zeros((size,size),np.float32);covered=np.zeros((size,size),bool)
 for tri in me.loop_triangles:
  ids=list(tri.vertices);a,b,c=uv[ids];den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
  if abs(den)<1e-9:continue
  x0,y0=np.maximum(np.floor(np.min([a,b,c],axis=0)).astype(int),0);x1,y1=np.minimum(np.ceil(np.max([a,b,c],axis=0)).astype(int),size-1)
  yy,xx=np.mgrid[y0:y1+1,x0:x1+1]
  w0=((b[1]-c[1])*(xx-c[0])+(c[0]-b[0])*(yy-c[1]))/den;w1=((c[1]-a[1])*(xx-c[0])+(a[0]-c[0])*(yy-c[1]))/den;w2=1-w0-w1
  inside=(w0>=-1e-6)&(w1>=-1e-6)&(w2>=-1e-6);dest=field[y0:y1+1,x0:x1+1];dest[inside]=(w0*value[ids[0]]+w1*value[ids[1]]+w2*value[ids[2]])[inside];covered[y0:y1+1,x0:x1+1]|=inside
 im=bpy.data.images.new('Frozen edge field | '+o.name,width=size,height=size,float_buffer=True,is_data=True)
 rgba=np.ones((size,size,4),np.float32);rgba[:,:,:3]=field[:,:,None];im.pixels.foreach_set(rgba.ravel());im.file_format='OPEN_EXR';im.filepath_raw=OUT+'/edge-field-'+str(len(report))+'.exr';im.save();im.pack()
 old=o.data.materials[0];mat=old.copy();mat.name='T2 | blue_metal_plate | frozen edge field | '+o.name;o.data.materials[0]=mat
 nt=mat.node_tree;L=nt.links;attr=next(n for n in nt.nodes if n.type=='ATTRIBUTE' and n.attribute_name=='T2_Grunge_EdgeDistance');targets=[l.to_socket for l in attr.outputs['Fac'].links]
 coords=next(n for n in nt.nodes if n.type=='TEX_COORD');xyz=nt.nodes.new('ShaderNodeSeparateXYZ');L.new(coords.outputs['Object'],xyz.inputs[0]);comb=nt.nodes.new('ShaderNodeCombineXYZ')
 for i,axis in enumerate(axes):
  sub=nt.nodes.new('ShaderNodeMath');sub.operation='SUBTRACT';sub.inputs[1].default_value=float(lo[i]);L.new(xyz.outputs[axis],sub.inputs[0])
  div=nt.nodes.new('ShaderNodeMath');div.operation='DIVIDE';div.inputs[1].default_value=float(span[i]);L.new(sub.outputs[0],div.inputs[0]);L.new(div.outputs[0],comb.inputs[i])
 tex=nt.nodes.new('ShaderNodeTexImage');tex.image=im;tex.interpolation='Linear';tex.extension='EXTEND';tex.label='Frozen original boundary distance, survives mesh reduction';L.new(comb.outputs[0],tex.inputs['Vector'])
 for target in targets:L.new(tex.outputs['Color'],target)
 # Independent vertex probes verify the frozen field against the source data.
 errors=[]
 for p,v in zip(uv,value):
  x,y=np.clip(np.rint(p).astype(int),0,size-1);errors.append(abs(float(field[y,x])-float(v)))
 report.append(dict(object=o.name,covered_pixels=int(covered.sum()),maximum_vertex_probe_error_m=max(errors),axes=axes))
assert len(report)==15
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=OUT+'/T2_Frozen_Grunge_Source.blend')
with open(OUT+'/frozen-edge-fields.json','w') as f:json.dump(report,f,indent=2)
print('EDGE_FIELDS_FROZEN',len(report),flush=True)
