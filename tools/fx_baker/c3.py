"""Read plain MAXFILE C3 art chunks; source models are never executed.
Usage: python read_c3fx.py path/to/04_技能特效 output-dir [group-name ...]
Emits fused world-frame XYZ and authored UV/triangles, not simulated effects."""
from pathlib import Path
import json,struct,sys,collections,re
import numpy as np
ROOT=Path(); OUT=Path()
def u(s,o):return struct.unpack_from('<I',s,o)[0]
def name_at(s,p):
 n=u(s,p); assert 0<=n<=len(s)-p-4;return s[p+4:p+4+n].decode('gbk',errors='replace').strip('\0'),p+4+n
def arr(s,fmt,n,offset):return np.frombuffer(s,dtype=fmt,count=n,offset=offset)
def tr(points,mats):return np.einsum('ni,fij->fnj',points,mats[:,:,:3][:,:3,:])+mats[:,None,3,:3]
def resolve(f,tex):
 try:
  from .material_location import choose
 except ImportError:
  from material_location import choose # also allow standalone source inspector
 q,why=choose(f.parent,f,tex)
 return (q.relative_to(ROOT).as_posix() if q is not None else None),why
def motion_keys(m):
 """Read actual MOTI frame matrices. No effect playback or unknown chunk semantics."""
 if len(m)<12:raise ValueError('truncated MOTI')
 nb,nf,tag=struct.unpack_from('<II4s',m)
 if not 1<=nb<=512 or not 1<=nf<=2000 or nb*nf>250000:raise ValueError('unsupported MOTI dimensions')
 if tag not in (b'KKEY',b'XKEY',b'ZKEY'):
  # Real 5670 action_beckon/commondamage have dense row matrices,
  # nb,nf then exactly nf*nb*64 bytes and one zero trailer DWORD.
  # Reject other unknown marker families or non-affine dense matrices.
  needed=8+nf*nb*64
  if nb!=1:raise ValueError('multi-bone dense MOTI layout not yet evidenced')
  if len(m)!=needed+4 or m[-4:]!=b'\0'*4:raise ValueError('unsupported MOTI marker')
  mats=arr(m,'<f4',nf*nb*16,8).reshape(nf,nb,4,4).copy()
  if not np.isfinite(mats).all() or not np.allclose(mats[...,:3,3],0.,atol=1e-5,rtol=0.) or not np.allclose(mats[...,3,3],1.,atol=1e-5,rtol=0.):raise ValueError('invalid dense MOTI affine matrices')
  return np.arange(nf,dtype='i4'),mats,nf,'dense-affine'
 nk=u(m,12);stride={b'KKEY':64,b'XKEY':48,b'ZKEY':28}[tag];ib=4 if tag==b'KKEY' else 2;row=ib+nb*stride
 if not 1<=nk<=20000 or nb*nk>250000:raise ValueError('invalid MOTI key count')
 end=16+nk*row
 if len(m) not in (end,end+4) or (len(m)==end+4 and m[-4:]!=b'\0'*4):raise ValueError('MOTI key rows do not reach known boundary')
 keys=np.empty(nk,dtype='i4');mats=np.zeros((nk,nb,4,4),dtype='f4')
 for i in range(nk):
  off=16+i*row;f=struct.unpack_from('<I' if ib==4 else '<H',m,off)[0];keys[i]=f
  if f>=nf or (i>0 and f<=keys[i-1]):raise ValueError('out-of-range/unordered MOTI key')
  values=arr(m,'<f4',nb*(stride//4),off+ib)
  if not np.isfinite(values).all():raise ValueError('nonfinite MOTI matrix')
  if tag==b'KKEY':mats[i]=values.reshape(nb,4,4)
  elif tag==b'XKEY':
   mats[i,:,:,:3]=values.reshape(nb,4,3);mats[i,:,3,3]=1.
  else:
   packed=values.reshape(nb,7);q=packed[:,:4].astype('f8');norm=np.sum(q*q,axis=1)
   good=norm>1e-6;q[good]/=np.sqrt(norm[good,None]);q[~good]=[0.,0.,0.,1.]
   x,y,z,w=q.T;R=mats[i]
   # Original source row-vector convention, equivalent to C3Reader
   # Basis(Quaternion.normalized()). The 3 translation floats are raw.
   R[:,0,0]=1-2*(y*y+z*z);R[:,0,1]=2*(x*y+z*w);R[:,0,2]=2*(x*z-y*w)
   R[:,1,0]=2*(x*y-z*w);R[:,1,1]=1-2*(x*x+z*z);R[:,1,2]=2*(y*z+x*w)
   R[:,2,0]=2*(x*z+y*w);R[:,2,1]=2*(y*z-x*w);R[:,2,2]=1-2*(x*x+y*y)
   R[:,3,:3]=packed[:,4:7];R[:,3,3]=1.
 return keys,mats,nf,tag.decode('ascii')

def motion_frames(m):
 keys,mats,nf,kind=motion_keys(m);nb=mats.shape[1]
 if kind=='dense-affine':return mats,len(keys),kind
 # Same original interpolation as the previous KKEY renderer and the
 # role reader. Ambiguous duplicate key timestamps are rejected above.
 frames=np.arange(nf);flat=mats.reshape(len(keys),-1)
 full=np.stack([np.interp(frames,keys,flat[:,i]) for i in range(flat.shape[1])],1).reshape(nf,nb,4,4).astype('f4')
 return full,len(keys),kind

def skin_motion(v,vertex_raw,M):
 nf,nb=M.shape[:2];n=len(v)
 if nf*n>9000000:raise ValueError('MOTI vertex frame limit')
 # The previous one-bone route is preserved exactly, with explicit
 # verification before accepting the model. Multi-bone follows PHY4
 # vertex weights/indices in the existing original role reader.
 if nb==1:return tr(v[:,:3],M[:,0]).astype('f4')
 records=np.frombuffer(vertex_raw,dtype='<u4').reshape(n,10)
 ids=records[:,6:8];w=v[:,8:10].copy()
 if not np.isfinite(w).all() or np.any(w<0.) or np.any(w>1.00001):raise ValueError('invalid PHY4 bone weights')
 second=w[:,1]>1e-6
 if np.any(ids[:,0]>=nb) or np.any(ids[second,1]>=nb):raise ValueError('PHY4 references unavailable bone')
 w[~second,0]=1.;w[~second,1]=0.
 if np.any(np.abs(w[second].sum(axis=1)-1)>1e-3):raise ValueError('unverified PHY4 two-bone weights')
 pos=np.zeros((nf,n,3),dtype='f4')
 for bone in range(nb):
  for i in (0,1):
   idx=np.flatnonzero((ids[:,i]==bone)&(w[:,i]>0))
   if idx.size:pos[:,idx,:]+=tr(v[idx,:3],M[:,bone])*w[idx,i][None,:,None]
 return pos

def phi(s,m,d,meta):
 name,p=name_at(s,0);blend,a,b=struct.unpack_from('<III',s,p);n=a+b;p+=12
 assert 1<=n<=65535;vertex_raw=s[p:p+40*n];v=arr(s,'<f4',n*10,p).reshape(n,10);p+=40*n;ta,tb=struct.unpack_from('<II',s,p);p+=8
 T=ta+tb; tri=arr(s,'<u2',T*3,p).reshape(T,3).copy();p+=6*T;assert tri.max()<n
 tex,p=name_at(s,p);bbox=arr(s,'<f4',6,p);p+=24
 bind=arr(s,'<f4',16,p).reshape(4,4);p+=64;param=u(s,p);p+=4;tracks=[]
 for i in range(3):
  cnt=u(s,p);p+=4;raw=s[p:p+cnt*16];p+=cnt*16;raws=[(u(raw,q*16),struct.unpack_from('<f',raw,q*16+4)[0],u(raw,q*16+12)) for q in range(cnt)];tracks.append(raws)
 assert s[p:p+4]==b'STEP'
 uvstep=struct.unpack_from('<ff',s,p+4);metaflags=s[p+12:].decode('ascii',errors='replace')
 M,nk,kind=motion_frames(m);nf,nb=M.shape[:2];frames=np.arange(nf)
 pos=skin_motion(v,vertex_raw,M);assert np.isfinite(pos).all()
 k=meta['key'];d[k+'_pos']=pos;d[k+'_tri']=tri;d[k+'_uv']=np.stack([v[:,3],1-v[:,4]],1).astype('f4')
 d[k+'_alpha']=np.ones(nf,dtype='f4')
 if tracks[0]:
  keys=np.array([(f,a) for f,a,_ in tracks[0] if f<=20000 and np.isfinite(a)]);order=np.argsort(keys[:,0]);keys=keys[order];d[k+'_alpha']=np.clip(np.interp(frames,keys[:,0],keys[:,1]),0,1).astype('f4')
 meta.update(type='mesh',name=name,frames=nf,vertices=n,triangles=T,keyframes=nk,motion=kind,bones=nb,defaultMaterial=param,sourceFlags=metaflags,uvStepRaw=list(uvstep),textureSourceName=re.split(r'[\\/]',tex)[-1],alphaKeys=len(tracks[0]),drawKeys=len(tracks[1]),textureKeys=len(tracks[2]),twoSided=b'2SID' in s[p:],billboardHint=b'BIB' in s[p:])
 if tracks[2]:
  # Fourth DWORD is the observed discrete tex index; this is retained for audit, not taken as a texture path.
  meta['textureKeyValues']=[(f,int(n)) for f,_,n in tracks[2]]
 return tex
def particles(s,tag,d,meta):
 name,p=name_at(s,0);tex,p=name_at(s,p);q=p+(58 if tag==b'PTC3' else 8);nframes=u(s,q);q+=4;k=meta['key']
 frames=[0];pos=[];sizes=[];ages=[];idx=[];matframes=[];assert 0<nframes<5000
 for f in range(nframes):
  n=u(s,q);q+=4;assert n<5000;frames.append(frames[-1]+n)
  if n==0:matframes.append(np.eye(4,dtype='f4'));continue
  if tag!=b'PTCL':idx.extend(arr(s,'<u2',n,q));q+=2*n
  pts=arr(s,'<f4',n*3,q).reshape(n,3);q+=12*n
  age=arr(s,'<f4',n,q);q+=4*n;size=arr(s,'<f4',n,q);q+=4*n
  M=arr(s,'<f4',16,q).reshape(4,4);q+=64
  pose=pts@M[:3,:3]+M[3,:3];assert np.isfinite(pose).all() and np.isfinite(size).all()
  pos.append(pose);sizes.append(size);ages.append(age);matframes.append(M)
 assert q==len(s),(q,len(s))
 d[k+'_pos']=np.concatenate(pos).astype('f4') if pos else np.empty((0,3),'f4');d[k+'_size']=np.concatenate(sizes).astype('f4') if sizes else np.empty((0,),'f4');d[k+'_age']=np.concatenate(ages).astype('f4') if ages else np.empty((0,),'f4');d[k+'_offsets']=np.array(frames,dtype='i4');d[k+'_mat']=np.array(matframes,dtype='f4')
 if idx:d[k+'_ids']=np.array(idx,dtype='u2')
 meta.update(type='particles',name=name,frames=nframes,materialParam=u(s,p),packedStyleCode=struct.unpack_from('<H',s,p+4)[0] if tag==b'PTC3' else None,rawStyleHeader=s[p+4:p+54].hex() if tag==b'PTC3' else None,format=tag.decode(),particleSamples=frames[-1],perFrameMax=int(np.diff(frames).max()),textureSourceName=re.split(r'[\\/]',tex)[-1],streamVerified='full frame stream reaches exact chunk boundary')
 return tex
def shape(s,m,d,meta):
 name,p=name_at(s,0);nlines=u(s,p);p+=4;parts=[]
 for l in range(nlines):
  n=u(s,p);p+=4;parts.append(arr(s,'<f4',n*3,p).reshape(n,3));p+=n*12
 tex,p=name_at(s,p);remainder=s[p:];nf=u(m,0);assert len(m)==4+64*nf
 M=arr(m,'<f4',nf*16,4).reshape(nf,4,4);k=meta['key'];v=np.concatenate(parts);d[k+'_pos']=tr(v,M).astype('f4')
 d[k+'_boundaries']=np.cumsum([0]+[len(x) for x in parts],dtype='i4')
 meta.update(type='shape',frames=nf,name=name,lines=nlines,vertices=len(v),textureSourceName=re.split(r'[\\/]',tex)[-1],trailField=u(remainder,0) if len(remainder)==4 else None)
 return tex
def run(group,di):
 mf={'group':group,'layers':[],'unboundChunks':[],'notes':['UVs supplied in ordinary top-left image space (1-sourceV). Authored STEP alpha sampled via linear interpolation; texture-index keys retained, playback binding separate. Particle positions include per-frame row-vector transform; size is authored scalar, frame transform retained; axes Z up. PTC3 billboard orientation/color-envelope and authored renderer vary.']};d={};l=mf['layers'];ct=collections.Counter();bad=[]
 for f in sorted((f for f in di.iterdir() if f.is_file() and not f.is_symlink() and f.suffix.lower()=='.c3'),key=lambda q:int(q.stem) if q.stem.isdigit() else 9999):
  buf=f.read_bytes()
  if buf[:16]!=b'MAXFILE C3 00001':raise ValueError('not plain C3, skipped: '+f.name)
  p=16;chunks=[]
  while p<len(buf):
   t=buf[p:p+4];b=u(buf,p+4);assert b<=len(buf)-p-8;chunks.append([t,buf[p+8:p+8+b]]);ct[t.decode()]+=1;p+=8+b
  for i,(t,s) in enumerate(chunks):
   if t in (b'KKEY',b'MOTI',b'SMOT'):continue
   source=f.relative_to(ROOT).as_posix(); meta={'source':source,'partIndex':i,'key':None}
   try:
    if t==b'PHY4':
     meta['key']='m'+str(len(l))
     nxt=i+1
     # Declared target-tree layout sometimes contains a CCFL adjunct
     # before the actual MOTI, followed by MNEW. No sample currently
     # proves the additional chunk's material/controller semantics.
     # Parse only the neighboring MOTI without crossing another mesh;
     # CCFL/MNEW are retained as sourceUnbound, and the atlas stays partial.
     if nxt<len(chunks) and chunks[nxt][0]==b'CCFL':nxt+=1
     if nxt>=len(chunks) or chunks[nxt][0]!=b'MOTI':raise ValueError('missing neighboring MOTI')
     tex=phi(s,chunks[nxt][1],d,meta)
    elif t in (b'PTCL',b'PTC3',b'PTCX'):meta['key']='p'+str(len(l));tex=particles(s,t,d,meta)
    elif t==b'SHAP':meta['key']='s'+str(len(l));assert chunks[i+1][0]==b'SMOT';tex=shape(s,chunks[i+1][1],d,meta)
    elif t==b'CAME':
     nm,off=name_at(s,0);param,nf=struct.unpack_from('<fI',s,off);assert off+8+24*nf==len(s)
     tracks=arr(s,'<f4',6*nf,off+8).reshape(2,nf,3);ck='camera'+str(len(mf.setdefault('cameraTracks',[])));d[ck]=tracks;mf['cameraTracks'].append(dict(source=source,key=ck,name=nm,frames=nf,cameraParameter=param,vectorsPerFrame=2));continue
    else:mf['unboundChunks'].append(dict(source=source,tag=t.decode(),bytes=len(s)));continue
    meta['texture'],meta['binding']=resolve(f,tex);meta['referencePath']=tex.replace(chr(92),'/');l.append(meta)
   except Exception as e:
    bad.append([source,i,t.decode(errors='replace'),str(e) or e.__class__.__name__]);continue
 mf.update(chunks=ct,errors=bad,sourceC3=sum(f.is_file() and not f.is_symlink() and f.suffix.lower()=='.c3' for f in di.iterdir()),missingTextures=sum(not x['texture'] for x in l),frames=max([x['frames'] for x in l] or [0]))
 # Atomic publication: readers see finished NPZ before its matching manifest.
 tmp=OUT/(group+'.tmp.npz');np.savez_compressed(tmp,**d);tmp.replace(OUT/(group+'.npz'))
 (OUT/(group+'.json')).write_text(json.dumps(mf,ensure_ascii=False,indent=1),encoding='utf-8')
 return mf
