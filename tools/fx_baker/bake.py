"""Bake authored UV meshes, MOTI samples and recorded particle positions from C3 intermediate; never invent paths."""
from pathlib import Path
import os,sys,json,ctypes as C,numpy as np,math,functools,time
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
SRC=Path(); I=Path(); A=Path(); Q=Path()
lib=None
def accel(path):
 global lib
 lib=C.CDLL(str(path))
 lib.mesh.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_void_p,C.c_void_p,C.c_int,C.c_void_p,C.c_int,C.c_void_p,C.c_int,C.c_int,C.c_void_p,C.c_int]
ptr=C.c_void_p
def ptrn(a):return a.ctypes.data_as(ptr)
def F(v):return np.ascontiguousarray(v,dtype=np.float32)
def T(v):return np.ascontiguousarray(v,dtype=np.int32)
def proj(pos): # fixed demo orthographic cut: source XY is ground, roof-like projection, -Z projects up
 return F(np.stack((.82*pos[...,0]-.57*pos[...,1],.27*pos[...,0]+.39*pos[...,1]+.88*pos[...,2]),-1))
@functools.lru_cache(maxsize=256)
def readtex(fn):return np.ascontiguousarray(Image.open(SRC/fn).convert('RGBA'))
def mesh(dst,xy,uv,tri,tex,alpha):
 if lib is None:return software(dst,xy,uv,tri,tex,alpha)
 xy=F(xy);uv=F(uv);tri=T(tri);h,w=dst.shape[:2];col=F([1,1,1,float(np.clip(alpha,0,1))]); lib.mesh(ptrn(dst),w,h,ptrn(xy),ptrn(uv),xy.shape[0],ptrn(tri),tri.shape[0],ptrn(tex),tex.shape[1],tex.shape[0],ptrn(col),1)
def software(dst,xy,uv,tri,tex,alpha):
 # Portable (slower) equivalent: barycentric triangles, wrapped/bilinear source UVs, additive emission.
 h,w=dst.shape[:2];th,tw=tex.shape[:2]
 for ids in tri:
  v=xy[ids]
  if not np.isfinite(v).all():continue
  x0,y0=np.maximum(np.floor(v.min(0)),0).astype(int);x1,y1=np.minimum(np.ceil(v.max(0)),[w-1,h-1]).astype(int)
  if x1<x0 or y1<y0:continue
  a,b,c=v;ab=b-a;ac=c-a;det=ab[0]*ac[1]-ab[1]*ac[0]
  if abs(det)<.0001:continue
  yg,xg=np.mgrid[y0:y1+1,x0:x1+1];x=xg+.5-a[0];y=yg+.5-a[1]
  p=(x*ac[1]-y*ac[0])/det;q=(ab[0]*y-ab[1]*x)/det;r=1-p-q;ok=(r>=-1e-4)&(p>=-1e-4)&(q>=-1e-4)
  if not np.any(ok):continue
  s=(r[ok,None]*uv[ids[0]]+p[ok,None]*uv[ids[1]]+q[ok,None]*uv[ids[2]])%1.*[tw-1,th-1]
  ij=s.astype(np.int32);fr=s-ij;ix,iy=ij.T;jx=np.minimum(ix+1,tw-1);jy=np.minimum(iy+1,th-1);fx=fr[:,0,None];fy=fr[:,1,None]
  rgba=((1-fy)*(tex[iy,ix]*(1-fx)+tex[iy,jx]*fx)+fy*(tex[jy,ix]*(1-fx)+tex[jy,jx]*fx))/255.
  dst[yg[ok],xg[ok]]+=rgba[:,:3]*rgba[:,3,None]*np.clip(alpha,0.,1.)
quad=F([[-.5,-.5],[.5,-.5],[.5,.5],[-.5,.5]]);quv=F([[0,0],[1,0],[1,1],[0,1]]);qtri=T([[0,1,2],[0,2,3]])
def part_batch(dst,xy,size,tex):
 n=len(xy)
 if not n:return
 xy2=xy[:,None,:]+size[:,None,None]*quad[None,:,:];uv=np.broadcast_to(quv,(n,4,2)).reshape(-1,2);tri=qtri+np.arange(n)[:,None,None]*4;mesh(dst,xy2.reshape(-1,2),uv,tri.reshape(-1,3),tex,.88)
def bake(n,strict_materials=False):
 data=json.loads((I/(n+'.json')).read_text());opts=[x for x in data['layers'] if x['type'] in ('mesh','particles')];ls=[x for x in opts if x.get('texture') and (SRC/x['texture']).exists() and (not strict_materials or x.get('binding')=='embedded basename + same effect directory')]
 miss=[x['key']+':'+str(x.get('textureSourceName')) for x in opts if x not in ls]
 infer=[x['key'] for x in ls if 'inferred' in x['binding']];skipped=[x['key'] for x in opts if x.get('texture') and x not in ls and 'inferred' in x.get('binding','')];report={'sourceFrames':data['frames'],'meshes':sum(x['type']=='mesh' for x in ls),'particles':sum(x['type']=='particles' for x in ls),'missing':miss,'extra':{'sourceC3':data['sourceC3'],'inferMaterialLayers':infer,'inferredMaterialLayersSkipped':skipped,'sourceMeshes':sum(x['type']=='mesh' for x in opts),'sourceParticleLayers':sum(x['type']=='particles' for x in opts),'sourceShapes':sum(x['type']=='shape' for x in data['layers']),'samplingFPS':'30 fps playback convention, not measured on original client'}}
 if not ls:return n,report
 a=np.load(I/(n+'.npz'));arr={k:a[k] for k in a.files};a.close()
 points=[];meshData={}
 for l in ls:
  k=l['key'];p=arr[k+'_pos'];xy=proj(p);meshData[k]=xy;dim=l['type']
  if dim=='mesh':
   al=arr.get(k+'_alpha');selected=xy[(np.nan_to_num(al)>0.035)] if al is not None and len(al)==len(xy) else xy
  else:selected=xy
  selected=selected.reshape(-1,2);selected=selected[np.all(np.isfinite(selected),axis=1)]
  if len(selected):points.extend(selected[::max(1,len(selected)//1700)])
 if not points:return n,report
 points=np.array(points);lo,hi=np.percentile(points,[.4,99.6],axis=0)
 center=(lo+hi)*.5;extent=max(hi-lo)*1.09;extent=max(float(extent),4);size=224
 # Camera viewport around the in-scene origin: distant offscreen sword launch and dark 3072-unit matte
 # previously made the actual mesh under 4 px; do not rescale/remove those source vertices or animations.
 if n=='magic_100008_role':extent=610.;center=F([0.,-135.])
 if n=='magic_300081_ground':extent=960.;center=F([0.,-65.])
 scale=(size-8)/extent;origin=F([size/2,size/2])-center.astype('float32')*scale
 ax=origin/size
 # Authored absolute offsets from an unrelated scene are not played back as accidental teleportation.
 # Use stable frame binding to the extent center only if the projected origin falls far outside the material.
 recenter=bool(np.any(ax<-0.30) or np.any(ax>1.3));anchor=[.5,.56] if recenter else ax.round(4).tolist()
 nr=data['frames'];ns=min(64,max(15,math.ceil(nr*.61))); srcTs=np.unique(np.round(np.linspace(0,nr-1,ns)).astype(int));ns=len(srcTs)
 cols=math.ceil(math.sqrt(ns));rows=math.ceil(ns/cols);atlas=Image.new('RGBA',(cols*size,rows*size));peak=[];best=None;samples=[]
 for j,f in enumerate(srcTs):
  dst=np.zeros((size,size,3),dtype=np.float32)
  for l in ls:
   if f>=l['frames']:continue
   k=l['key'];tex=readtex(l['texture'])
   if l['type']=='mesh':
    al=arr[k+'_alpha'][f] if k+'_alpha' in arr else 1
    if al<=.001:continue
    xy=meshData[k][f]*scale+origin
    uv=arr[k+'_uv'];kv=l.get('textureKeyValues') or [];colsUV=int(l.get('defaultMaterial') or 1)
    if kv and 1<colsUV<=16:
     span=np.ptp(uv,axis=0); # only proven UV subtiles; v flipped during source coordinate conversion
     rowsUV=colsUV if span[1]<=1.18/colsUV else 1
     codes=[int(v[1]) for v in kv];baseCode=1 if min(codes)>=1 else 0
     available=[int(val) for frame,val in kv if frame<=f]
     idx=(available[-1]-baseCode) if available else 0
     if span[0]<=1.18/colsUV and 0<=idx<colsUV*rowsUV:
      uv=uv+F([(idx%colsUV)/colsUV,(-int(idx/colsUV)/rowsUV if rowsUV>1 else 0)])
    mesh(dst,xy,uv,arr[k+'_tri'],tex,al)
   elif l['type']=='particles':
    o=arr[k+'_offsets'];begin,end=o[f:f+2];sz=np.abs(arr[k+'_size'][begin:end]);xy=meshData[k][begin:end]*scale+origin
    keep=np.all(np.isfinite(xy),axis=1)&np.isfinite(sz)&(sz>0)
    part_batch(dst,xy[keep],np.minimum(sz[keep]*scale*1.55,3*size),tex)
  # common exposure curve to preserve overlapping source glows; single additive frame with real alpha
  rgb=1-np.exp(-1.22*dst);al=rgb.max(axis=2);pix=np.empty((size,size,4),np.uint8);pix[:,:,:3]=np.rint(255*rgb/np.maximum(al[:,:,None],1e-8)).astype(np.uint8);pix[:,:,3]=np.rint(255*al).astype(np.uint8)
  im=Image.fromarray(pix,'RGBA');atlas.paste(im,(j%cols*size,j//cols*size));energy=float(al.sum());peak.append(energy)
  if energy==max(peak):best=im.copy()
  samples.append(int(np.count_nonzero(al>.035)))
 if max(peak)<1:return n,report
 atlas.save(A/(n+'.webp'),format='WEBP',quality=86,method=4,alpha_quality=94)
 if best:best.save(Q/(n+'.png'))
 dur=nr/30;displayW=float(np.clip(extent*.64,145,418));report.update(src='atlases/'+n+'.webp',cellW=size,cellH=size,cols=cols,frames=ns,fps=round(ns/dur,5),duration=round(dur,5),anchor=anchor,displayW=round(displayW,1),screenScale=1.62)
 report['extra'].update({'cameraExtent':round(extent,2),'cameraOrigin':ax.round(4).tolist(),'recentred':recenter,'boundsClippedPercent':.4,'sampleFrames':srcTs.tolist(),'nonblankSampleCount':int(np.count_nonzero(np.array(samples)>1)),'maxVisiblePixels':max(samples),'bestSample':int(np.argmax(peak))})
 return n,report
