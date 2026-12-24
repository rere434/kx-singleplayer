"""Compare an explicitly identified local terrain candidate to an independently declared original minimap. Never binds PUX or changes the game."""
import argparse,hashlib,io,json,re,struct,sys,collections
from pathlib import Path
from PIL import Image
import numpy as np
from city_buildings import config,sections,checked_path
from compare_resource_tree import local
from scene_parts import Local,normalized
SIG={4:424,15:280,19:100}
def bound(p,rx):
 s=normalized(p)
 if not re.fullmatch(rx,s):raise ValueError('unsupported original file name')
 return s
def c(b):
 return b.partition(b'\0')[0].decode('ascii')
def dmap_parts(b):
 if len(b)<284 or int.from_bytes(b[:4],'little')!=1005:raise ValueError('not a supported native DMAP')
 w,h=struct.unpack_from('<II',b,268);i=276+(6*w+4)*h
 if not 1<=w<=8192 or not 1<=h<=8192 or w*h>4000000 or i+8>len(b):raise ValueError('bad map cell dimensions')
 first,n=struct.unpack_from('<II',b,i);i+=8
 if first!=0 or n>30000:raise ValueError('unverified object layout; not comparing guessed layers')
 for _ in range(n):
  if i+4>len(b):raise ValueError('truncated objects')
  t,=struct.unpack_from('<I',b,i)
  if t not in SIG:raise ValueError('unknown DMAP object type; no raw tail search')
  i+=SIG[t]
 if i+4>len(b):raise ValueError('truncated background data')
 rem=b[i:];bg=[]
 if rem==bytes(4):pass
 elif len(rem)==300 and struct.unpack_from('<III',rem)==(1,0,4) and struct.unpack_from('<II',rem,32)==(1,8):
  bg=[bound(c(rem[40:300]),r'map/puzzle/[a-z0-9_.-]+\.pul')]
 else:raise ValueError('unverified background stack variant; not inferring layers')
 base=bound(c(b[8:268]),r'(map/puzzle/[a-z0-9_.-]+\.pul|puzzlesave/[a-z0-9_.-]+\.pux)')
 return base,bg
def ani_frames(db,rel):
 p=db.path(rel);raw=db.data(p,16<<20)
 txt=raw.decode('latin1');tabs={};bad=set();k=None
 for line in txt.splitlines():
  line=line.strip().lower()
  if not line or line.startswith((';','#')):continue
  if line.startswith('['):
   k=None;m=re.fullmatch(r'\[puzzle(\d{1,5})\]',line)
   if m:
    k=int(m[1])
    if k in tabs:bad.add(k)
    else:tabs[k]={}
  elif k is not None and '=' in line:
   name,val=line.split('=',1);name=name.strip()
   if name in tabs[k]:bad.add(k)
   tabs[k][name]=val.strip()
 return {k:v for k,v in tabs.items() if k not in bad}
def picture(db,path,maxpixels):
 with Image.open(io.BytesIO(db.data(path,32<<20))) as im:
  if not 0<im.width*im.height<=maxpixels:raise ValueError('image dimensions exceed comparison limit')
  if im.format not in {'JPEG','PNG','TGA','DDS'}:raise ValueError('unsupported native image type')
  return im.convert('RGBA')
def layer(db,supp,rel):
 b=db.data(db.path(rel),32<<20)
 if len(b)<272 or c(b[:8]) not in ('PUZZLE','PUZZLE2'):raise ValueError('invalid native PUL')
 w,h=struct.unpack_from('<II',b,264)
 if not 1<=w<=96 or not 1<=h<=96 or w*h>1536 or len(b) not in (272+2*w*h,280+2*w*h):raise ValueError('PUL outside bounded single-map preview or format')
 ani=bound(c(b[8:264]),r'ani/[a-z0-9_.-]+\.ani');f=ani_frames(db,ani)
 cells=struct.unpack_from('<'+'H'*w*h,b,272);im=Image.new('RGBA',(w*128,h*128));frames=collections.Counter()
 for idx,k in enumerate(cells):
  if k==65535:continue
  a=f.get(k,{})
  if not re.fullmatch(r'[1-9]\d{0,2}',a.get('frameamount','')) or 'frame0' not in a:raise ValueError('missing original PUL frame [%s/%s]'%(ani,k))
  file=bound(a['frame0'],r'data/map/[a-z0-9_./-]+\.(dds|png|tga|jpg)');p=db.path(file)
  if p is None and supp is not None:
   s=re.fullmatch(r'data/map/puzzle/bamboo/(bg|scene)/01/([a-z0-9_-]+\.dds)',file)
   if s:p=supp.path('tiles/'+s[1]+'/dds/'+s[2])
  if p is None:raise ValueError('missing explicit terrain tile '+file)
  tile=picture(db,p,128*128)
  if tile.size!=(128,128):raise ValueError('unsupported tile size; not resizing as a guessed component')
  im.paste(tile,(idx%w*128,idx//w*128));frames[file]+=1
 return im,{'path':rel,'sha256':hashlib.sha256(b).hexdigest(),'ani':ani,'pixel_size':list(im.size),'tile_uses':sum(frames.values()),'distinct_file_count':len(frames)}
def score(ima,ref):
 a=np.asarray(ima.resize(ref.size,Image.Resampling.BICUBIC)).astype(np.float32)
 r=np.asarray(ref.convert('RGB')).astype(np.float32);rgb=a[:,:,:3];mask=a[:,:,3]>=220
 if mask.mean()<.8:raise ValueError('less than 80% opaque source floor')
 if min(np.std(r[mask],axis=0))<8 or min(np.std(rgb[mask],axis=0))<8:raise ValueError('image insufficiently distinctive')
 def corr(x,y):
  z=[np.corrcoef(x[:,i],y[:,i])[0,1] for i in range(3)];return min(z) if np.isfinite(z).all() else -1.
 co=corr(rgb[mask],r[mask]);err=float(np.abs(rgb-r)[mask].mean());controls=[]
 for alt in [rgb[:,::-1],rgb[::-1],np.roll(rgb,max(1,r.shape[1]//4),axis=1),np.roll(rgb,max(1,r.shape[0]//4),axis=0)]:controls.append(float(np.abs(alt-r)[mask].mean()))
 h,w=mask.shape;region=[]
 for y in range(2):
  for x in range(3):
   sy=slice(y*h//2,(y+1)*h//2);sx=slice(x*w//3,(x+1)*w//3);m=mask[sy,sx]
   if m.mean()<.45:continue
   region.append(float(np.abs(rgb[sy,sx]-r[sy,sx])[m].mean()))
 strong=mask.mean()>=.98 and co>=.94 and err<=12 and min(controls)>=err+12 and len(region)==6 and max(region)<=20
 return {'status':'strong_independent_bitmap_match' if strong else 'not_strong_visual_evidence','rgb_mae_0_255':round(err,3),'minimum_channel_correlation':round(float(co),5),'opaque_coverage':round(float(mask.mean()),4),'six_region_mae':list(map(lambda z:round(z,2),region)),'control_mae_mirror_xy_shift_xy':list(map(lambda z:round(z,2),controls))}
def evaluate(root,domain,supplement=None):
 db=Local(local(root,True));sup=Local(local(supplement,True)) if supplement else None
 gm,_=config(db,'ini/GameMap.dat');m=sections(gm,r'\[(\d{1,10})\]',{'file'});p=checked_path((m.get(domain) or {}).get('file'),r'map/map/[a-z0-9_.-]+\.dmap')
 if not p:raise ValueError('no single explicit GameMap domain/DMAP')
 mini=sections(db.data(db.path('ani/minimap.ani'),8<<20),r'\[(\d{1,10})\]',{'frame0','frameamount'}).get(domain) or {};ref=checked_path(mini.get('frame0'),r'data/minimap/[a-z0-9_.-]+\.(png|jpg|tga|dds)')
 if mini.get('frameamount')!='1' or not ref:raise ValueError('no unique original minimap for that logical domain')
 out={'schema':'kx.map-puzzle-visual-review/1','domain':domain,'dmap':p,'minimap':ref,'can_activate_or_warp':False}
 try:
  if db.path(p) is None:raise ValueError('missing physical map '+p)
  raw=db.data(db.path(p),128<<20);out['dmap_sha256']=hashlib.sha256(raw).hexdigest();base,bg=dmap_parts(raw);out['header_reference']=base
  candidate=base if base.startswith('map/puzzle/') or db.path(base) is not None else 'map/puzzle/'+Path(base).stem+'.pul'
  out['candidate']=candidate;out['reference_type']='direct_native_reference' if candidate==base else 'same_stem_unproven_PUX_candidate'
  if db.path(ref) is None:raise ValueError('missing declared minimap '+ref)
  rawmini=db.data(db.path(ref));out['minimap_sha256']=hashlib.sha256(rawmini).hexdigest();target=picture(db,db.path(ref),4000000)
  main,info=layer(db,sup,candidate);seen=[];composed=Image.new('RGBA',main.size)
  for lay in bg:
   x,r=layer(db,sup,lay);seen.append(r)
   if x.size!=main.size:raise ValueError('nonmatching layer extents; no guessed offsets for visual match')
   composed=Image.alpha_composite(composed,x)
  composed=Image.alpha_composite(composed,main);out['layers']=seen+[info]
  if abs(composed.width/composed.height/(target.width/target.height)-1)>.02:raise ValueError('minimap/floor aspect differs (>2%); this may be an illustrated map')
  out.update(score(composed,target))
  if seen:
   try:out['main_layer_alone']=score(main,target)
   except ValueError as e:out['main_layer_alone']={'status':'not_comparable','reason':str(e)}
 except (ValueError,OSError,struct.error) as e:out.update({'status':'cannot_compare','reason':str(e)})
 return out
def main(argv=None):
 a=argparse.ArgumentParser(description=__doc__);a.add_argument('folder',type=Path);a.add_argument('--domain',required=True,type=int);a.add_argument('--supplement',type=Path);v=a.parse_args(argv)
 try:r=evaluate(v.folder,v.domain,v.supplement)
 except (OSError,ValueError,struct.error) as e:r={'status':'cannot_compare','reason':str(e),'can_activate_or_warp':False}
 print(json.dumps(r,ensure_ascii=False));return 0 if 'minimum_channel_correlation'in r else 2
if __name__=='__main__':raise SystemExit(main())
