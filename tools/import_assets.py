#!/usr/bin/env python3
"""Read-only, offline asset catalog. Never execute inputs; not an unpacker or a server-data reader."""
import argparse, math, collections, hashlib, json, os, re, stat, struct, sys, tempfile, time, unicodedata, zlib
from pathlib import Path, PurePosixPath
import plain_config
SCHEMA = "kx-local-catalog/1.2"
ROOT_DIRS = {"ani","map","c3","ini","data","music","sound","ec"}
# These small, directly consumed FX recipe tables must stay current even if a tool
# deliberately preserved file size and mtime. Other large assets retain incremental IO.
FX_RECIPE_TABLES = frozenset(("ini/sdb_tsv/magictype.tsv","ini/action3deffect.ini","ini/sdb_tsv/skillstatus.tsv","ini/flyeffect.ini","ini/battlearray.ini","ini/trapeffect.ini","ini/3deffectlist.ini"))
EXT = {**dict.fromkeys([".png",".jpg",".jpeg",".webp",".tga",".dds"],"image"),
       **dict.fromkeys([".wav",".ogg"],"audio"), **dict.fromkeys([".ini",".ani",".tsv",".csv",".json"],"table"),
       **dict.fromkeys([".dmap",".bmap",".pul",".scene",".rgn"],"map"),".c3":"model"}
SAFE_PATH = re.compile(r"^[^\x00-\x1f:<>|\"?*]+\.(?:dds|png|tga|jpg|jpeg|webp|wav|ogg|c3|ani|ini|dmap|pul|scene|bmap|rgn)$",re.I)
ALLOWED_TEXT=8*1024*1024
def fold(s): return unicodedata.normalize("NFC",s).casefold()
def camera_path(p):
 parts=PurePosixPath(p).parts
 return len(parts)==2 and parts[0].lower()=='ec' and parts[1].lower().endswith('.ec')
def cat(p):return "camera" if camera_path(p) else EXT.get(PurePosixPath(p).suffix.lower(),"opaque")
def camera_probe(path,st):
 # EC is typed only for the actual ec/ directory. Other similarly named formats stay opaque.
 result={'parse':'invalid_camera','preview':'not_checked','gameplay':'unknown'}
 if st.st_size<36 or st.st_size>4+32*4096:return result
 with path.open('rb') as f:raw=f.read(4+32*4096+1)
 if len(raw)!=st.st_size:return result
 count=struct.unpack_from('<I',raw)[0]
 if not 1<=count<=4096 or len(raw)!=4+32*count:return result
 prev=-1
 for ms,lens,x,y,z,fx,fy,fz in struct.iter_unpack('<I7f',raw[4:]):
  if not (prev<ms<=180000 and (prev!=-1 or ms==0) and 1<=lens<=165 and all(math.isfinite(v) for v in (x,y,z,fx,fy,fz))):return result
  if x*x+y*y+z*z>100000**2 or fx*fx+fy*fy+fz*fz>100000**2 or (x-fx)**2+(y-fy)**2+(z-fz)**2<0.0001:return result
  prev=ms
 return {**result,'parse':'camera_keys','camera':{'key_count':count,'duration_ms':prev},'sha256':hashlib.sha256(raw).hexdigest()}
def wanted_dir(s):return fold(s) in ROOT_DIRS
def safe_dep(s):
 s=s.strip().strip('"').replace('\\','/')
 if not SAFE_PATH.fullmatch(s) or len(s)>512:return None
 p=PurePosixPath(s)
 if p.is_absolute() or '..' in p.parts or not p.parts or not wanted_dir(p.parts[0]):return None
 return p.as_posix()
def linkish(entry):
 s=entry.stat(follow_symlinks=False)
 return stat.S_ISLNK(s.st_mode) or bool(getattr(s,'st_file_attributes',0)&0x400)
def dump(path,v):
 path.parent.mkdir(parents=True,exist_ok=True)
 fd,tmp=tempfile.mkstemp(prefix='.'+path.name+'.',dir=path.parent)
 try:
  with os.fdopen(fd,'w',encoding='utf8') as f:json.dump(v,f,ensure_ascii=False,separators=(',',':'))
  os.replace(tmp,path)
 finally:
  if os.path.exists(tmp):os.unlink(tmp)
def heard_version(root):
 p=root/'version.dat'
 if p.is_file() and not linkish(p) and p.stat().st_size<=64:
  with p.open('rb') as f:b=f.read(65).strip()
  if re.fullmatch(rb'[A-Za-z0-9._-]{1,48}',b):return b.decode('ascii')
 return None
def parse_bytes(path,st):
 ext=path.suffix.lower(); result={'parse':'opaque','preview':'not_checked','gameplay':'unknown'}
 if ext not in EXT:return result
 if not st.st_size:result['parse']='invalid';result['message']='empty file';return result
 h=hashlib.sha256()
 with path.open('rb') as f:
  head=f.read(65536);h.update(head);buf=[head] if ext in ('.ini','.ani','.tsv','.csv','.json') and st.st_size<=ALLOWED_TEXT else None
  while block:=f.read(262144):
   h.update(block)
   if buf is not None:buf.append(block)
 result['sha256']=h.hexdigest()
 if buf is not None:
  raw=b''.join(buf)
  if raw.startswith((b'\xff\xfe',b'\xfe\xff')):encs=['utf-16']
  elif b'\0' in raw[:4096]:result['parse']='not_plaintext';return result
  else:encs=['utf-8-sig','gb18030']
  text=None
  for enc in encs:
   try:text=raw.decode(enc);break
   except UnicodeError:pass
  if text is None:result['parse']='unrecognized_encoding';return result
  if ext in ('.ini','.ani'):
   sections=0;pairs=0;refs=set()
   for line in text.splitlines():
    t=line.strip()
    if not t or t[0] in ';#':continue
    if t.startswith('[') and t.endswith(']'):sections+=1
    elif '=' in t:
     _,rhs=t.split('=',1);pairs+=1
     if (ref:=safe_dep(rhs)) is not None:refs.add(ref)
   if not sections and not pairs:result['parse']='text_only';return result
   result.update(parse='ini_structure',encoding=enc,sections=sections,pairs=pairs)
   if refs:result['refs']=sorted(refs)
  elif ext=='.json':
   try:json.loads(text);result['parse']='json_structure'
   except (ValueError,RecursionError):result['parse']='invalid'
  else:
   delim='\t' if ext=='.tsv' else ','
   import csv,io
   try:
    tab=csv.reader(io.StringIO(text),delimiter=delim,strict=True);header=next(tab,[]);rows=sum(1 for _ in tab)
    if len(header)>1:result.update(parse='tabular_structure',columns=len(header),rows=rows,encoding=enc)
    else:result['parse']='text_only'
   except csv.Error:result['parse']='invalid'
  return result
 if ext in ('.ini','.ani','.tsv','.csv','.json'):result['parse']='over_text_parse_limit';return result
 # Headers below validate type/dimensions only; they do not certify any decoded image, sample, map, or rig.
 dims=None
 if ext=='.dds' and len(head)>=128 and head[:4]==b'DDS ' and int.from_bytes(head[4:8],'little')==124:
  ht,w=struct.unpack_from('<II',head,12);dims=[w,ht]
 elif ext=='.png' and len(head)>=33 and head[:16]==b'\x89PNG\r\n\x1a\n\0\0\0\rIHDR' and zlib.crc32(head[12:29])&0xffffffff==int.from_bytes(head[29:33],'big'):dims=list(struct.unpack_from('>II',head,16))
 elif ext=='.tga' and len(head)>=18 and head[2] in (1,2,3,9,10,11) and head[16] in (8,15,16,24,32):dims=list(struct.unpack_from('<HH',head,12))
 elif ext in ('.jpg','.jpeg') and head[:3]==b'\xff\xd8\xff':result['parse']='recognized_header'
 elif ext=='.webp' and head[:4]==b'RIFF' and head[8:12]==b'WEBP':result['parse']='recognized_header'
 elif ext=='.ogg' and head[:5]==b'OggS\0':result['parse']='recognized_header'
 elif ext=='.wav' and head[:4]==b'RIFF' and head[8:12]==b'WAVE':result['parse']='recognized_header'
 elif ext in ('.dds','.png','.tga','.jpg','.jpeg','.webp','.ogg','.wav'):result['parse']='invalid_or_unknown_header'
 if dims:
  if all(0<n<=65535 for n in dims):result.update(parse='dimensions_header',size_px=dims)
  else:result['parse']='invalid_or_unknown_header'
 return result
def scan(root,out,force=False):
 root=Path(root).expanduser().resolve();out=Path(out).expanduser().resolve();t0=time.monotonic()
 if out==root or root in out.parents or out in root.parents:raise ValueError("source and dedicated report directory must be disjoint")
 out.mkdir(parents=True,exist_ok=True);idx=out/'catalog.json';prev={};diag=[];logs=[];rows={};cache=collections.Counter()
 identity=hashlib.sha256(os.fsencode(os.path.normcase(str(root)))).hexdigest()
 version=None;rootdirs=set();names=[];root_count=0
 if not root.is_dir():status='missing_root'
 else:
  try:
   with os.scandir(root) as ds:tops=sorted(ds,key=lambda x:x.name)
   root_count=len(tops);version=heard_version(root);status='ok';names=[e for e in tops if wanted_dir(e.name) or fold(e.name)==plain_config.OVERLAY]
  except OSError as e:status='unreadable_root';diag.append({'code':type(e).__name__,'path':'.'})
 if idx.exists():
  try:
   old=json.loads(idx.read_text('utf8'))
   if old.get('ok') and old.get('schema')==SCHEMA and old.get('root_id')==identity and old.get('version')==version and not force:prev=old.get('entries',{});cache['previous_hit']=1
   else:cache['previous_invalidated']=1
  except (OSError,ValueError):cache['old_cache_unreadable']=1
 def rec(ent,rel):
  try:
   if linkish(ent):diag.append({'code':'link_not_followed','path':rel});return
   s=ent.stat(follow_symlinks=False)
   if stat.S_ISDIR(s.st_mode):
    if len(PurePosixPath(rel).parts)>64:diag.append({'code':'depth_limit','path':rel});return
    with os.scandir(ent.path) as ds:children=sorted(ds,key=lambda e:e.name)
    for e in children:rec(e,rel+'/'+e.name)
   elif stat.S_ISREG(s.st_mode):
    # All unknown types including DAT/executables are metadata-only; no hashing/inspection.
    meta={'bytes':s.st_size,'mtime_ns':s.st_mtime_ns,'kind':cat(rel)}
    old=prev.get(rel,{});dirty=old.get('parse') in ('read_error','source_changed')
    if fold(plain_config.logical(rel)) not in FX_RECIPE_TABLES and not dirty and old.get('bytes')==s.st_size and old.get('mtime_ns')==s.st_mtime_ns:rows[rel]=old;cache['reused']+=1
    else:
     try:
      record=camera_probe(Path(ent.path),s) if meta["kind"]=="camera" else parse_bytes(Path(ent.path),s)
      end=os.stat(ent.path,follow_symlinks=False)
      if end.st_size!=s.st_size or end.st_mtime_ns!=s.st_mtime_ns:record={'parse':'source_changed','preview':'not_checked','gameplay':'unknown'}
     except OSError as e:record={'parse':'read_error','preview':'not_checked','gameplay':'unknown','message':type(e).__name__}
     rows[rel]={**meta,**record};cache['scanned']+=1
   else:diag.append({'code':'not_regular','path':rel})
  except OSError as e:diag.append({'code':'unreadable','path':rel,'reason':type(e).__name__})
 for n in names:
  if n.is_dir(follow_symlinks=False):rootdirs.add('ini' if fold(n.name)==plain_config.OVERLAY else fold(n.name))
  rec(n,n.name)
 canon=collections.defaultdict(list);kinds=collections.Counter();methods=collections.Counter()
 for k,v in rows.items():
  canon[fold(k)].append(k);kinds[v['kind']]+=1;methods[v['parse']]+=1
  if v['parse'] in ('read_error','source_changed','invalid','invalid_or_unknown_header'):diag.append({'code':v['parse'],'path':k})
 # Physical inventory is never replaced. Logical literal INI dependencies
 # reflect the actual chosen previously prepared file without counting it twice.
 effective=dict(canon)
 for key,paths in canon.items():
  if key.split('/',1)[0]==plain_config.OVERLAY:
   effective[fold(plain_config.logical(key))]=paths
 conflicts={k:ls for k,ls in canon.items() if len(ls)>1}
 for ls in conflicts.values():diag.append({'code':'case_or_unicode_collision','paths':ls})
 totals=collections.Counter()
 for k,v in rows.items():
  if v.get('refs'):
   row=collections.Counter()
   for ref in v['refs']:
    opts=effective.get(fold(ref),[]);result='missing' if not opts else 'ambiguous' if len(opts)>1 else 'available'
    row[result]+=1
    if result!='available':logs.append([k,ref,result])
   totals.update(row);v['dependency_counts']=dict(row)
 types={v['kind'] for v in rows.values() if v['kind'] not in ('opaque','camera')}
 if status=='ok':
  if not rows and (not root_count or rootdirs):status='empty_root'
  elif len(rootdirs)<2 or not (rootdirs & {'map','c3','ani'}) or len(types)<2:status='wrong_root'
 sample_paths={kind:sorted(k for k,v in rows.items() if v['kind']==kind)[:8] for kind in sorted(kinds)}
 summary={'schema':SCHEMA,'root_id':identity,'version':version,'ok':status=='ok','status':status,'counts':{'files':len(rows),'bytes':sum(r['bytes'] for r in rows.values()),'categories':dict(kinds),'parsing':dict(methods),'dependencies':dict(totals),'preview_verified':0,'gameplay_verified':0},'sample_paths':sample_paths,'diagnostics':diag,'cache':{**dict(cache),'deleted':len(set(prev)-set(rows))},'elapsed_sec':round(time.monotonic()-t0,3)}
 dump(out/'dependency_issues.json',{'schema':SCHEMA,'entries':logs,'notes':'root-relative literal paths in ANI/INI only; missing is relative to this selected root'});dump(idx,{**summary,'entries':rows});dump(out/'summary.json',summary)
 return summary
def main():
 a=argparse.ArgumentParser(description=__doc__);a.add_argument('--root',required=True);a.add_argument('--out',required=True);a.add_argument('--force',action='store_true');args=a.parse_args()
 try:
  r=scan(args.root,args.out,args.force);print(json.dumps({k:r[k] for k in ('ok','status','version','counts','cache','elapsed_sec')},ensure_ascii=True));return 0 if r['ok'] else 2
 except (ValueError,OSError) as e:print(json.dumps({'ok':False,'status':'invalid_output_or_io','message':str(e)},ensure_ascii=True));return 2
if __name__=='__main__':sys.exit(main())
