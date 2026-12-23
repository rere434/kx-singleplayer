"""Bake external, plainly readable C3 assets referenced by MagicType.tsv to a LOCAL cache (never project assets)."""
import argparse, csv, json, re, shutil, subprocess, tempfile, sys, os
from collections import Counter, defaultdict
from pathlib import Path
import stat
from fx_baker import c3, bake


# Independent SkillStatus rows, recovered from the actual client table. These
# are deliberately not inferred from similar group names or included as cast
# phases. Every supported ordinary grade has an independently verified row.
STATUS_SPECS={
 '200024':('20002401','buff_624','magic_200024','2'),
 '200083':('20008301','buff_624','magic_200024','2'),
 '400001':('40000101','buff_542','beat_300','3'),
 '300027':('30002701','magic_300027_sta','NULL','2'),
 '300028':('30002801','magic_300028_sta','NULL','2'),
 '300075':('30007501','magic_300028_sta','NULL','3'),
 '300076':('30007601','NULL','NULL','3'),
 '300026':('30002601','magic300526_statuslast','NULL','2'),
 '300526':('30052601','magic300526_statuslast','NULL','2'),
 '300072':('30007201','eud_skill_sy_2','NULL','3'),
 '300042':('30004201','buff_542','NULL','3'),
 '200000':('20000001','magic600_2','NULL','2'),
 '200001':('20000101','magic601_2','NULL','2'),
 '300000':('30000001','magic500_2','NULL','2'),
 '300001':('30000101','magic501_2','NULL','2'),
}
GRADED_STATUS={'200007':('buff_607','NULL'),'200024':('buff_624','magic_200024'),'200083':('buff_624','magic_200024'),'200009':('magic609_2','NULL'),'200010':('magic610_2','NULL'),'200011':('magic611_2','NULL'),'300009':('magic509_2','NULL'),'300010':('magic510_2','NULL'),'300011':('magic511_2','NULL'),'300043':('magic_300043_sta','NULL'),'500006':('magic_406_ground','NULL'),'400001':('buff_542','beat_300')}
GRADE_TURNS=(2,2,2,3,3,4,4,5,5,5,5,5)
for sid,(lasting,periodic) in GRADED_STATUS.items():
 for grade,turns in enumerate((3,)*12 if sid=="400001" else (2,2,2,2,2,2,3,3,3,3,3,3) if sid=="500006" else GRADE_TURNS,1):
  key=sid if grade==1 else f'{sid}:{grade}'
  STATUS_SPECS[key]=(f'{sid}{grade:02d}',lasting,periodic,str(turns))
# Trap status/event source rows are independent of the grid-trap recipe.
# Preserve the actual nine grades; never add a made-up NULL resource.
for sid,lasting,periodic,turns in (
 ('501224','buff504','NULL',1),('501225','magic_406_ground','trample_mine1',3)):
 for grade in range(1,10):
  key=sid if grade==1 else f'{sid}:{grade}'
  STATUS_SPECS[key]=(f'{sid}{grade:02d}',lasting,periodic,str(turns))

def status_dependencies(root, idset):
 """Independent actual status recipes; a missing/changed/duplicate row is not a route."""
 path=root
 for component in ('ini','sdb_tsv','skillstatus.tsv'):
  if not path.is_dir():return {}
  options=[q for q in path.iterdir() if q.name.casefold()==component]
  if len(options)>1:raise ValueError('ambiguous SkillStatus.tsv path')
  if not options:return {}
  path=options[0]
  if path.is_symlink() or getattr(path.stat(follow_symlinks=False),'st_file_attributes',0)&getattr(stat,'FILE_ATTRIBUTE_REPARSE_POINT',1024):raise ValueError('linked SkillStatus.tsv path')
 if not path.is_file() or path.stat().st_size>8388608:return {}
 rows={};seen=set()
 specs={v[0]:(k,v) for k,v in STATUS_SPECS.items() if not idset or k.partition(':')[0] in idset}
 try:
  with path.open(encoding='utf-8-sig',newline='') as f:
   head=f.readline().rstrip('\r\n').split('\t')
   keys=('dwSkillID','strStatusEffect','strEventEffect','dwTurnAmount')
   if any(head.count(k)!=1 for k in keys):return {}
   pos=[head.index(k) for k in keys]
   for line in f:
    if len(line)>32768:return {}
    row=line.rstrip('\r\n').split('\t')
    if len(row)<=pos[0] or row[pos[0]] not in specs:continue
    id_,spec=specs[row[pos[0]]]
    if id_ in seen:
     rows.pop(id_,None);continue
    seen.add(id_)
    if len(row)!=len(head):continue
    if tuple(row[i].casefold() for i in pos)!=tuple(q.casefold() for q in spec):continue
    rows[id_]=([spec[1]] if spec[1]!='NULL' else [])+([spec[2]] if spec[2]!='NULL' else [])
 except UnicodeError:return {}
 return rows

def flight_dependencies(root,indices):
 """Resolve only the original plain flight recipe's direct group names.
 We intentionally do not interpret its movement/timing columns."""
 if not indices:return {}
 path=root
 for comp in ('ini','flyeffect.ini'):
  if not path.is_dir():return {}
  options=[q for q in path.iterdir() if q.name.casefold()==comp]
  if len(options)>1:raise ValueError('ambiguous flyeffect.ini path')
  if not options:return {}
  path=options[0]
  if path.is_symlink() or getattr(path.stat(follow_symlinks=False),'st_file_attributes',0)&getattr(stat,'FILE_ATTRIBUTE_REPARSE_POINT',1024):raise ValueError('linked flyeffect.ini path')
 if not path.is_file() or path.stat().st_size>2097152:return {}
 sections={};seen=set();current=None
 try:
  for line in path.read_text(encoding='utf-8-sig').splitlines():
   q=line.strip()
   if not q or q.startswith((';','#')):continue
   if q.startswith('[') and q.endswith(']'):
    key=q[1:-1];current=None
    if key not in indices:continue
    if key in seen:sections.pop(key,None);continue
    seen.add(key);sections[key]=[];current=key
   elif current is not None:sections[current].append(q)
 except UnicodeError:return {}
 result={}
 for key,rows in sections.items():
  if not rows or not re.fullmatch(r'Amount=[1-9][0-9]{0,2}',rows[0]):continue
  if int(rows[0][7:])!=len(rows)-1 or len(rows)>129:continue
  names=[]
  for raw in rows[1:]:
   row=raw.split()
   if len(row)!=9 or not re.fullmatch(r'[A-Za-z0-9_-]{1,96}',row[0]) or row[6]!='Abdication' or any(not re.fullmatch(r'-?[0-9]{1,8}',row[j]) for j in (1,2,3,4,5,7,8)):
    names=[];break
   name=row[0].casefold()
   if name not in names:names.append(name)
  if names:result[key]=names
 return result

def array_dependencies(root,ids):
 """Exact BattleArray independent source group links, not placement rules."""
 path=root
 for comp in ('ini','battlearray.ini'):
  if not path.is_dir():return {}
  opt=[q for q in path.iterdir() if q.name.casefold()==comp]
  if len(opt)>1:raise ValueError('ambiguous BattleArray.ini path')
  if not opt:return {}
  path=opt[0]
  if path.is_symlink() or getattr(path.stat(follow_symlinks=False),'st_file_attributes',0)&getattr(stat,'FILE_ATTRIBUTE_REPARSE_POINT',1024):raise ValueError('linked BattleArray.ini path')
 if not path.is_file() or path.stat().st_size>2097152:return {}
 rows={};seen=set();current=None
 try:
  for line in path.read_text(encoding='utf-8-sig').splitlines():
   q=line.strip()
   if not q or q.startswith((';','#')):continue
   if q.startswith('[') and q.endswith(']'):
    key=q[1:-1];current=None
    if not re.fullmatch(r'[0-9]{8}',key) or not int(key[-2:]) or (ids and key[:6] not in ids):continue
    if key in seen:rows.pop(key,None);continue
    seen.add(key);rows[key]=[];current=key
   elif current is not None:rows[current].append(q)
 except UnicodeError:return {}
 out={}
 for key,seq in rows.items():
  refs={}
  if len(seq)!=3:continue
  for raw in seq:
   k,eq,v=raw.partition('=')
   if not eq or k not in ('Effect1','Effect2','Effect3') or k in refs or not re.fullmatch(r'[A-Za-z0-9_-]{1,96}',v):refs={};break
   refs[k]=v.lower()
  if len(refs)==3:out[key[:6]+':'+str(int(key[-2:]))]=[refs[f'Effect{i}'] for i in range(1,4)]
 return out

def trap_columns(sid,rank):
 """Known original ordinal names, not proof of native phase semantics."""
 if sid=='501224' and 1<=rank<=9:
  return ['magic_501224',f'magic_501225_{(rank-1)//3+1}','magic_501225_beat','NULL']
 if sid=='501225' and 1<=rank<=9:
  return ['magic_501225','buff225','trample_mine1','NULL']
 return []

def trap_dependencies(root,idset):
 path=root
 for component in ('ini','trapeffect.ini'):
  if not path.is_dir():return {}
  options=[q for q in path.iterdir() if q.name.casefold()==component]
  if len(options)>1:raise ValueError('ambiguous trapeffect.ini path')
  if not options:return {}
  path=options[0]
  if path.is_symlink() or getattr(path.stat(follow_symlinks=False),'st_file_attributes',0)&getattr(stat,'FILE_ATTRIBUTE_REPARSE_POINT',1024):raise ValueError('linked trapeffect.ini path')
 if not path.is_file() or path.stat().st_size>65536:return {}
 out={};seen=set()
 try:
  for line in path.read_text(encoding='utf-8-sig').splitlines():
   if len(line)>2048:return {}
   raw=line.split()
   if not raw or raw[0].startswith(('#',';')):continue
   sid=raw[0]
   if sid not in ('501224','501225') or (idset and sid not in idset) or len(raw)<2 or not re.fullmatch('[1-9]',raw[1]):continue
   key=sid+':'+raw[1]
   if key in seen:out.pop(key,None);continue
   seen.add(key)
   expected=trap_columns(sid,int(raw[1]))
   if len(raw)!=6 or [x.casefold() for x in raw[2:]]!=[x.casefold() for x in expected]:continue
   out[key]=expected
 except UnicodeError:return {}
 return out

def coverage_counts(routes,needed,groups):
 # 'ready' is the pre-existing count of atlas-bearing groups, not fully verified original skills.
 counts=Counter(g.get('status','unknown') for g in groups.values())
 playable=sum(g.get('src') is not None for g in groups.values())
 if len(needed)>len(groups):counts['invalid_group_name']=len(needed)-len(groups)
 return dict(tableRows=len(routes),requestedGroups=len(needed),ready=playable,renderable=playable,completeGroups=counts.get('ready',0),partialGroups=counts.get('partial',0),byStatus=dict(sorted(counts.items())))

def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('--root',type=Path,required=True);p.add_argument('--cache',type=Path,required=True)
 p.add_argument('--extra-fx',type=Path,help='optional second user-owned directory of plain effect groups')
 p.add_argument('--skills',nargs='+',help='only bake these IDs; default: every group present that is requested by the table')
 p.add_argument('--portable',action='store_true',help='use NumPy rasterizer, no C++ compiler')
 a=p.parse_args();root=a.root.resolve();cache=a.cache.resolve(); project=Path(__file__).resolve().parents[1]
 sources=[root/'c3/effect']+([a.extra_fx.resolve()] if a.extra_fx else [])
 if cache==project or cache.is_relative_to(project) or cache==root or cache.is_relative_to(root) or (a.extra_fx and cache.is_relative_to(sources[-1])):p.error('cache must be outside project AND source roots')
 for s in sources:
  if not s.is_dir():p.error('missing asset directory '+str(s))
 cache.mkdir(parents=True,exist_ok=True)
 fields={'strIntoneEffect':('intone','caster'),'strIntoneScreenEffect':('intone','screen'),'strAtkEffect':('attack','caster'),'strAtkScreenEffect':('attack','screen'),'strGroundEffect':('hit','ground'),'strGScreenEffect':('hit','screen'),'strDirEffect':('hit','target'),'strHitEffect':('hit','target'),'strHitScreenEffect':('hit','screen'),'strBackEffect':('back','caster'),'strBackScreenEffect':('back','screen')}
 groups={};dirs=defaultdict(list)
 for si,s in enumerate(sources):
  for d in {f.parent for f in s.rglob('*') if f.is_file() and f.suffix.casefold()=='.c3'}:dirs[d.name.casefold()].append((si,d))
 audio={f.relative_to(root).as_posix().casefold():f.relative_to(root).as_posix() for folder in ('music','sound') for f in (root/folder).glob('*') if f.suffix.lower() in ('.wav','.ogg')}
 routes={};idset=set(a.skills or []);needed=set()
 with (root/'ini/sdb_tsv/MagicType.tsv').open(encoding='utf-8-sig') as f:
  for r in csv.DictReader(f,delimiter='\t'):
   sid=r['idType'];lv=r['uLevel']
   if not sid.isdecimal() or not lv.isdecimal():continue
   g=[dict(phase=phase,anchor=at,name=r[k].casefold(),field=k) for k,(phase,at) in fields.items() if r[k] not in ('','0','NULL')]
   sounds={ph:r[k].replace('\\','/').lower() for k,ph in (('strIntoneSound','intone'),('strAtkSound','attack'),('strHitSound','hit'),('strBackSound','back')) if r[k] not in ('','0','NULL')}
   actions={k:r[k] for k in ['bHasIntone','uIntoneAction','uIntoneDelay','bHasAtk','uAtkAction','uAtkDelay','bHasFly','uFlyIndex','bHasHit','uHitAction','uHitCount','uHitInterval','bHasBack','uBackAction','uTimeDelayBeforeStart','uNextDelay']}
   routes[sid+':'+lv]=dict(groups=g,sounds=sounds,actions=actions)
   if not idset or sid in idset:needed.update(x['name'] for x in g)
 if idset and (absent:=idset-{k.partition(':')[0] for k in routes}):p.error('unknown skill IDs: '+str(sorted(absent)))
 # Exact source model/action 401 associations for the four Bamboo Trial foes.
 # These may not be referenced by MagicType; don't invent a group by appearance.
 action_options=[f for f in (root/'ini').iterdir() if f.name.casefold()=='action3deffect.ini']
 if len(action_options)>1:p.error('ambiguous Action3DEffect.ini')
 action_ini=action_options[0] if action_options else None
 if action_ini is not None and action_ini.is_symlink():p.error('linked Action3DEffect.ini is not accepted')
 if action_ini is not None and action_ini.is_file() and action_ini.stat().st_size<=2097152:
  keys={look+'.0401.000.999' for look in ('0146','0400','0469','0480')}; found={}; seen=set()
  for line in action_ini.read_text(encoding='ascii',errors='replace').splitlines():
   key,eq,name=line.strip().partition('=')
   if not eq or key not in keys:continue
   if key in seen:found.pop(key,None);continue
   seen.add(key)
   if re.fullmatch(r'[A-Za-z0-9_-]{1,96}',name):found[key]=name.lower()
  needed.update(found.values())

 # Status and periodic event groups need not appear in MagicType.tsv.
 status=status_dependencies(root,idset)
 for refs in status.values():needed.update(refs)
 selected_routes=(r for key,r in routes.items() if not idset or key.partition(':')[0] in idset)
 indices={r['actions']['uFlyIndex'] for r in selected_routes if r['actions']['bHasFly']=='1' and r['actions']['uFlyIndex'].isdecimal() and int(r['actions']['uFlyIndex'])>0}
 flight=flight_dependencies(root,indices)
 for refs in flight.values():needed.update(refs)
 arrays=array_dependencies(root,idset)
 for refs in arrays.values():needed.update(refs)
 traps=trap_dependencies(root,idset)
 for refs in traps.values():needed.update(v for v in refs if v!="NULL")

 # Use only a compiler-created library from a fresh private temporary directory.
 with tempfile.TemporaryDirectory(prefix='kxfx-') as tmp:
  tmp=Path(tmp)
  if os.name=='posix' and not a.portable and shutil.which('c++'):
   out=tmp/'raster.so';subprocess.run(['c++','-O3','-shared','-fPIC',str(Path(bake.__file__).with_name('raster.cpp')),'-o',str(out)],check=True);bake.accel(out)
  bake.A=cache/'atlases';bake.A.mkdir(exist_ok=True);bake.I=tmp/'mesh';bake.I.mkdir();bake.Q=tmp
  for n in sorted(needed):
   if not re.fullmatch(r'[\w+.-]{1,120}',n):continue
   opt=sorted(dirs.get(n,[]))
   if not opt:groups[n]={'status':'source_group_missing'};continue
   si,d=opt[0]
   if len([q for q in opt if q[0]==si])>1:groups[n]={'status':'source_directory_ambiguous'};continue
   try:
    c3.ROOT=bake.SRC=sources[si];c3.OUT=bake.I;bake.readtex.cache_clear()
    m=c3.run(n,d)
    _,g=bake.bake(n);g.update(status='ready' if 'src' in g else 'no_renderable_material',source=('root/c3/effect/' if si==0 else 'extra-fx/')+d.relative_to(sources[si]).as_posix(),sourceErrors=m['errors'])
    if (g['sourceErrors'] or g.get('missing')) and 'src' in g:g['status']='partial'
    groups[n]=g
   except (Exception,AssertionError) as err:groups[n]=dict(status='unsupported_or_bad_data',error=str(err) or type(err).__name__)
   print(n,groups[n]['status'],flush=True)
 result=dict(version=1,routes=routes,audio=audio,groups=groups,statusDependencies=status,flightDependencies=flight,arrayDependencies=arrays,trapDependencies=traps,coverage=coverage_counts(routes,needed,groups),missingAudio=sorted({ref for r in routes.values() for ref in r['sounds'].values() if ref not in audio}))
 q=cache/'effects.json.tmp';q.write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')),encoding='utf-8');q.replace(cache/'effects.json')
 print(json.dumps(result['coverage']))
if __name__=='__main__':main()
