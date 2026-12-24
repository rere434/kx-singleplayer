"""Bake external, plainly readable C3 assets referenced by MagicType.tsv to a LOCAL cache (never project assets)."""
import argparse, csv, json, re, shutil, subprocess, tempfile, sys, os
from collections import Counter, defaultdict
from pathlib import Path
import stat, gzip
from fx_group_cache import Cache, scan_sources, source_record, canonical, filehash, path_guard, atomic_json, guard
import pet_batch_media
import atexit
from plain_config import choose
from fx_baker import c3, bake
import native_effect_lists as composites
import native_status_candidates as raw_status_media
from native_action_attachment_audit import audit as action_attachment_audit, normalize as action_attachment_queries
from formation_media_audit import audit as formation_media_audit, FORMS as FORMATION_ROOTS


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
GRADED_STATUS={'200000':('magic600_2','NULL'),'200001':('magic601_2','NULL'),'200115':('NULL','NULL'),'300000':('magic500_2','NULL'),'300001':('magic501_2','NULL'),'200007':('buff_607','NULL'),'200024':('buff_624','magic_200024'),'200083':('buff_624','magic_200024'),'200009':('magic609_2','NULL'),'200010':('magic610_2','NULL'),'200011':('magic611_2','NULL'),'300009':('magic509_2','NULL'),'300010':('magic510_2','NULL'),'300011':('magic511_2','NULL'),'300043':('magic_300043_sta','NULL'),'300067':('buff507','NULL'),'300042':('buff_542','NULL'),'300072':('eud_skill_sy_2','NULL'),'300005':('magic505_2','NULL'),'300012':('magic512_2','NULL'),'400020':('magic400020_statuslast','NULL'),'500006':('magic_406_ground','NULL'),'400001':('buff_542','beat_300')}
GRADE_TURNS=(2,2,2,3,3,4,4,5,5,5,5,5)
# Original three compound Shura immortal curses have all twelve independent
# lasting rows buff507/NULL, exactly three turns (not the ordinary curse curve).
IMMORTAL_COMPOUND_IDS=("300101","300102","300103")
GRADED_STATUS.update({sid:("buff507","NULL") for sid in IMMORTAL_COMPOUND_IDS})
IMMORTAL_ALLY_COMPOUND_IDS=("200113","200114")
GRADED_STATUS.update({sid:("NULL","NULL") for sid in IMMORTAL_ALLY_COMPOUND_IDS})
# Tianmo's 12 real status rows always say four turns. Its selected local
# mechanics may explicitly use another duration, never another source group.
GRADED_STATUS['600004']=('demon_continue2','NULL')
for sid,(lasting,periodic) in GRADED_STATUS.items():
 for grade,turns in enumerate((0,)*12 if sid=="400020" else (4,)*12 if sid=="600004" else (3,)*12 if sid in ("400001","200115","300072",*IMMORTAL_COMPOUND_IDS,*IMMORTAL_ALLY_COMPOUND_IDS) else (2,2,2,2,2,2,2,3,3,3,3,3) if sid=="300067" else (3,3,3,4,4,4,5,5,5,5,5,5) if sid=="300042" else (2,2,2,2,2,2,3,3,3,3,3,3) if sid=="500006" else GRADE_TURNS,1):
  key=sid if grade==1 else f'{sid}:{grade}'
  STATUS_SPECS[key]=(f'{sid}{grade:02d}',lasting,periodic,str(turns))
# Exact original Shura control status rows by ordinary grade. Lockstone
# uses NULL for all twelve, unlike the other authentic petrify skill.
CONTROL_GRADE_TURNS=(2,2,2,3,3,3,4,4,4,4,4,4)
CONTROL_RANKS={
 '300026':('magic300526_statuslast',GRADE_TURNS),
 '300526':('magic300526_statuslast',CONTROL_GRADE_TURNS),
 '300027':('magic_300027_sta',CONTROL_GRADE_TURNS),
 '300028':('magic_300028_sta',CONTROL_GRADE_TURNS),
 '300075':('magic_300028_sta',(3,3,3,4,4,4,5,5,5,5,5,5)),
 '300076':('NULL',(3,3,3,4,4,4,5,5,5,5,5,5)),
}
for sid,(lasting,seq) in CONTROL_RANKS.items():
 for grade,turn in enumerate(seq,1):
  key=sid if grade==1 else f'{sid}:{grade}'
  STATUS_SPECS[key]=(f'{sid}{grade:02d}',lasting,'NULL',str(turn))
# Trap status/event source rows are independent of the grid-trap recipe.
# Preserve the actual nine grades; never add a made-up NULL resource.
for sid,lasting,periodic,turns in (
 ('501224','buff504','NULL',1),('501225','magic_406_ground','trample_mine1',3)):
 for grade in range(1,10):
  key=sid if grade==1 else f'{sid}:{grade}'
  STATUS_SPECS[key]=(f'{sid}{grade:02d}',lasting,periodic,str(turns))

# Native shared divine passive has a real persistent group, not an action.
# No name DDS is treated as this particle system; zero source turns is not
# permission to invent an active cast or periodic event.
for grade in range(1,10):
 key='6101385' if grade==1 else f'6101385:{grade}'
 STATUS_SPECS[key]=(f'6101385{grade:02d}','eud_skill_62101901_persist_3','NULL','0')

# Fortitude V raw status says 2, unlike the independent description.
# The source media exact check uses the raw status duration, not the local
# selected gameplay policy. No original icon/card is claimed.
for grade, turns in enumerate((2,2,2,2,2,3,3,3,3),1):
 key='6101363' if grade==1 else f'6101363:{grade}'
 STATUS_SPECS[key]=(f'6101363{grade:02d}','magic600_2','NULL',str(turns))

# Original low-tier scent has a zero-duration shared Start event, rather
# than a proven active cast/lasting group. Explicit diagnostics may inspect
# its source; the runtime does not play it at an inferred anchor.
STATUS_SPECS['6199014']=('619901401','NULL','eud_skill_62101301_start','0')

def status_dependencies(root, idset):
 """Independent actual status recipes; a missing/changed/duplicate row is not a route."""
 path=choose(root,'ini/sdb_tsv/SkillStatus.tsv')
 if path is None:return {}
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
 path=choose(root,'ini/FlyEffect.ini')
 if path is None:return {}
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
 path=choose(root,'ini/BattleArray.ini')
 if path is None:return {}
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
 path=choose(root,'ini/TrapEffect.ini')
 if path is None:return {}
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
 p.add_argument('--resume-root',type=Path,help='Use an independent persistent, content-addressed group cache when preparing a staging manifest')
 p.add_argument('--admitted-only',action='store_true',help='Only bake the current verified admission snapshot rank media dependencies')
 p.add_argument('--limit-new-groups',type=int,help='Stop at a safe persisted group checkpoint without publishing a half manifest; repeat to resume')
 p.add_argument('--formation-media-only',action='store_true',help='prepare exact 3-slot lifecycle candidates for nine known native formation roots into a separate diagnostic cache; no layout/timing/playback claim')
 p.add_argument('--action-attachment',action='append',default=[],help='explicit look:weapon:action; prepare only exact original row candidates with same-directory motion into diagnostic cache; never runtime bind')
 p.add_argument('--allow-inferred-materials',action='store_true',help='Opt in to historical same-number material preview; never label inferred as exact')
 a=p.parse_args();root=a.root.resolve();cache=a.cache.resolve();project=Path(__file__).resolve().parents[1]
 if a.limit_new_groups is not None and a.limit_new_groups<1:p.error('limit must be positive')
 if a.skills and a.admitted_only:p.error('--skills and --admitted-only are distinct selections')
 if a.formation_media_only and (a.skills or a.admitted_only or a.resume_root or a.action_attachment or a.allow_inferred_materials):p.error('formation media diagnostic requires its own direct --cache and exact materials without other selections')
 if a.action_attachment and (not a.skills or a.resume_root):p.error('action attachment diagnostic requires explicit --skills and its own direct --cache')
 try:queries=action_attachment_queries(a.action_attachment)
 except ValueError as err:p.error(str(err))
 resume=a.resume_root.resolve() if a.resume_root else cache
 if a.resume_root and (cache==resume or resume not in cache.parents):p.error('staging must be a separate child of the resume cache')
 for q in (cache,resume):
  for protected in (root,project,*([a.extra_fx.resolve()] if a.extra_fx else [])):
   if q==protected or q in protected.parents or protected in q.parents:p.error('cache must be disjoint from source/project trees')
  path_guard(q)
 resume.mkdir(parents=True,exist_ok=True)
 # Direct fx_prepare also stages atomically; Prepare-Local supplies its own stage.
 direct_stage=None
 if (resume/'name-effects.json').exists() or (resume/'.name-candidate-cache-v1').exists():p.error('choose a separate runtime/formation cache, not a name-effect candidate cache')
 if (resume/'formation-effects.json').exists() and not a.formation_media_only:p.error('choose a separate runtime cache, not a formation candidate cache')
 if a.formation_media_only and (resume/'effects.json').exists():p.error('choose a separate formation candidate cache, not a runtime cache')
 if a.resume_root is None:
  if (a.admitted_only or a.skills) and (resume/'effects.json').is_file():
   old=json.loads((resume/'effects.json').read_text(encoding='utf-8'))
   wanted='admitted_only' if a.admitted_only else 'explicit_skills'
   if old.get('admission',{}).get('selection')!=wanted or old.get('actionAttachmentQueries',[])!=queries:p.error('choose a separate partial/attachment cache; will not overwrite a different selection')
  direct_guard=guard(resume);direct_guard.__enter__();atexit.register(direct_guard.__exit__,None,None,None)
  direct_stage=tempfile.TemporaryDirectory(prefix='.fx-stage-',dir=resume);cache=Path(direct_stage.name)
 sources=[root/'c3/effect']+([a.extra_fx.resolve()] if a.extra_fx else [])
 if cache==project or cache.is_relative_to(project) or cache==root or cache.is_relative_to(root) or (a.extra_fx and cache.is_relative_to(sources[-1])):p.error('cache must be outside project AND source roots')
 for s in sources:
  if not s.is_dir():p.error('missing asset directory '+str(s))
 cache.mkdir(parents=True,exist_ok=True)
 fields={'strIntoneEffect':('intone','caster'),'strIntoneScreenEffect':('intone','screen'),'strAtkEffect':('attack','caster'),'strAtkScreenEffect':('attack','screen'),'strGroundEffect':('hit','ground'),'strGScreenEffect':('hit','screen'),'strDirEffect':('hit','target'),'strHitEffect':('hit','target'),'strHitScreenEffect':('hit','screen'),'strBackEffect':('back','caster'),'strBackScreenEffect':('back','screen')}
 groups={};dirs=scan_sources(sources)
 try:
  attachments=action_attachment_audit(root,queries,a.extra_fx,dirs=dirs) if queries else {}
  formation=formation_media_audit(root,a.extra_fx,dirs=dirs) if a.formation_media_only else {}
 except (OSError,ValueError,UnicodeError) as err:p.error(str(err))
 audio={f.relative_to(root).as_posix().casefold():f.relative_to(root).as_posix() for folder in ('music','sound') for f in (root/folder).glob('*') if f.suffix.lower() in ('.wav','.ogg')}
 routes={};spring_source={};spring_seen=set();spring_duplicate=False;venom_source={};venom_seen=set();venom_duplicate=False;fortitude_source={};fortitude_seen=set();fortitude_duplicate=False;idset=set(FORMATION_ROOTS) if a.formation_media_only else set(a.skills or []);needed=set()
 magic=choose(root,'ini/sdb_tsv/MagicType.tsv')
 if magic is None:p.error('no previously prepared MagicType.tsv in selected resource root')
 with magic.open(encoding='utf-8-sig') as f:
  for r in csv.DictReader(f,delimiter='\t'):
   sid=r['idType'];lv=r['uLevel']
   if not sid.isdecimal() or not lv.isdecimal():continue
   g=[dict(phase=phase,anchor=at,name=r[k].casefold(),field=k) for k,(phase,at) in fields.items() if r[k] not in ('','0','NULL')]
   sounds={ph:r[k].replace('\\','/').lower() for k,ph in (('strIntoneSound','intone'),('strAtkSound','attack'),('strHitSound','hit'),('strBackSound','back')) if r[k] not in ('','0','NULL')}
   actions={k:r[k] for k in ['bHasIntone','uIntoneAction','uIntoneDelay','bHasAtk','uAtkAction','uAtkDelay','bHasFly','uFlyIndex','bHasHit','uHitAction','uHitCount','uHitInterval','bHasBack','uBackAction','uTimeDelayBeforeStart','uNextDelay']}
   routes[sid+':'+lv]=dict(groups=g,sounds=sounds,actions=actions)
   if sid=='6101364':
    if lv in spring_seen:spring_duplicate=True
    spring_seen.add(lv);spring_source[lv]=r
   if sid=="6101362":
    if lv in venom_seen:venom_duplicate=True
    venom_seen.add(lv);venom_source[lv]=r
   if sid=="6101363":
    if lv in fortitude_seen:fortitude_duplicate=True
    fortitude_seen.add(lv);fortitude_source[lv]=r

 if not a.formation_media_only and idset and (absent:=idset-{k.partition(':')[0] for k in routes}):p.error('unknown skill IDs: '+str(sorted(absent)))
 # Reviewed pet source candidates are independent of human skill admission
 # and personal pet acquisition/payment. Failure leaves their precise
 # candidates absent without weakening other source preparations.
 pet_batch_selection=[] if a.formation_media_only else (a.skills or None)
 pet_batch=pet_batch_media.audit_or_empty(root,pet_batch_selection)
 # Static selection is frozen from the actual Godot source admission (not a
 # list of all spells). Accept only exact route hashes in this user's source.
 selection=Path(__file__).with_name('fx_admitted_rows.json')
 roster=json.loads(selection.read_text(encoding='utf-8'))
 if roster.get('schema')!='kx.fx-admitted-selection/1':p.error('invalid admitted rank selection')
 approved={};unmatched=[]
 for key,v in roster['rows'].items():
  if key not in routes or canonical(routes[key])!=v['source_route_sha256']:unmatched.append(key);continue
  approved[key]=v
 def active_names(key,route):
  if approved.get(key,{}).get('passive'):return set()
  gates={'intone':'bHasIntone','attack':'bHasAtk','hit':'bHasHit','back':'bHasBack'}
  return {r['name'] for r in route['groups'] if route['actions'][gates[r['phase']]]=='1' and not (r['phase']=='hit' and key.partition(':')[0] in ('501224','501225') and route['actions']['uHitCount']=='0')}
 active_keys={k for k,v in approved.items() if not v['passive']}
 ranked_needed=set()
 for k in active_keys:ranked_needed.update(active_names(k,routes[k]))
 # Independent owned pet heal routes are prepared once per exact original
 # group; distinct from player school admission totals, source candidate only.
 spring_keys=set()
 if not spring_duplicate and set(spring_source)=={str(n) for n in range(1,10)}:
  expected_actions={'bHasIntone':'0','uIntoneAction':'401','uIntoneDelay':'0','bHasAtk':'1','uAtkAction':'950','uAtkDelay':'0','bHasFly':'0','uFlyIndex':'0','bHasHit':'1','uHitAction':'0','uHitCount':'1','uHitInterval':'0','bHasBack':'0','uBackAction':'0','uTimeDelayBeforeStart':'0','uNextDelay':'1000'}
  expected_groups={('strAtkEffect','cuttr_godtr','attack','caster'),('strHitEffect','cuttr_goddis','hit','target'),('strGScreenEffect','qingm_zh','hit','screen')}
  for n in range(1,10):
   row=spring_source[str(n)];key=f'6101364:{n}';recipe=routes[key]
   if any(row.get(k)!=v for k,v in {'dwCostMp':str(800+100*n),'dwCostHp':'0','dwCostGp':'0','uTarget':'5','uArea':'0','uSort':'1002','strUsrOrPet':'E','nUsingType':'2'}.items()) or recipe['actions']!=expected_actions or recipe['sounds'] or len(recipe['groups'])!=3 or {(g['field'],g['name'],g['phase'],g['anchor']) for g in recipe['groups']}!=expected_groups:
    break
   spring_keys.add(key)
 # Independent venom media candidates: no invented persistent/tick recipe.
 venom_keys=set()
 if not venom_duplicate and set(venom_source)=={str(n) for n in range(1,10)}:
  expected_venom_actions={'bHasIntone':'0','uIntoneAction':'401','uIntoneDelay':'0','bHasAtk':'1','uAtkAction':'901','uAtkDelay':'1000','bHasFly':'0','uFlyIndex':'0','bHasHit':'1','uHitAction':'401','uHitCount':'1','uHitInterval':'500','bHasBack':'0','uBackAction':'0','uTimeDelayBeforeStart':'0','uNextDelay':'1000'}
  expected_venom_groups={('strAtkEffect','qingm_airb','attack','caster'),('strGroundEffect','magic_300043','hit','ground'),('strGScreenEffect','magic_300093_role','hit','screen'),('strHitEffect','magic_300_2_5','hit','target')}
  for n in range(1,10):
   source_row=venom_source[str(n)];key=f'6101362:{n}';recipe=routes[key]
   expected_fields={'dwCostMp':str(800+100*n),'dwCostHp':'0','dwCostGp':'0','uTarget':'4','uArea':'0','uSort':'1002','strUsrOrPet':'E','nUsingType':'1','strCameraTrack_0':'Camera22','strCameraTrack_1':'NULL','strCameraTrack_2':'Camera5','strCameraTrack_3':'EnterBattle'}
   if any(source_row.get(k)!=v for k,v in expected_fields.items()) or recipe['actions']!=expected_venom_actions or recipe['sounds']!={'attack':'sound/skill-xds.wav'} or len(recipe['groups'])!=4 or {(g['field'],g['name'],g['phase'],g['anchor']) for g in recipe['groups']}!=expected_venom_groups:
    break
   venom_keys.add(key)
 # Independent fortitude source candidate; not a human school rank.
 fortitude_keys=set()
 fortitude_status=status_dependencies(root,{'6101363'})
 if not fortitude_duplicate and set(fortitude_source)=={str(n) for n in range(1,10)} and len(fortitude_status)==9:
  expected_fortitude_actions={'bHasIntone':'0','uIntoneAction':'401','uIntoneDelay':'0','bHasAtk':'1','uAtkAction':'950','uAtkDelay':'0','bHasFly':'0','uFlyIndex':'0','bHasHit':'1','uHitAction':'0','uHitCount':'1','uHitInterval':'0','bHasBack':'0','uBackAction':'0','uTimeDelayBeforeStart':'0','uNextDelay':'1000'}
  expected_fortitude_groups={('strAtkEffect','be_reduceestate','attack','caster'),('strHitEffect','eccboppofft_4','hit','target')}
  for n in range(1,10):
   row=fortitude_source[str(n)];key=f'6101363:{n}';recipe=routes[key]
   expected={'dwCostMp':str(800+100*n),'dwCostHp':'0','dwCostGp':'0','uTarget':'10','uArea':'0','uSort':'1002','strUsrOrPet':'E','nUsingType':'1','strNameEffect':'MagicName_6101363'}
   if any(row.get(k)!=v for k,v in expected.items()) or recipe['actions']!=expected_fortitude_actions or recipe['sounds'] or len(recipe['groups'])!=2 or {(g['field'],g['name'],g['phase'],g['anchor']) for g in recipe['groups']}!=expected_fortitude_groups:break
   fortitude_keys.add(key)
 if a.admitted_only:
  for k in fortitude_keys: needed.update(x['name'] for x in routes[k]['groups'])
  for k in venom_keys: needed.update(x['name'] for x in routes[k]['groups'])
  for k in spring_keys: needed.update(x['name'] for x in routes[k]['groups'])
  idset={k.partition(':')[0] for k in active_keys}
  needed.update(ranked_needed)
 else:
  for k,r in routes.items():
   if not idset or k.partition(':')[0] in idset:needed.update(x['name'] for x in r['groups'])
 # Only exact, enabled independent routes and same-rank original status
 # references are admitted by this profile. Dormant intone/name groups do
 # not enter the admitted-only path via these pet candidates.
 needed.update(pet_batch['required_groups'])
 admission={'baseline_ordinary_ranks':sum(v['scope']=='ordinary_school' for v in roster['rows'].values()),'baseline_training_ranks':sum(v['scope']=='independent_training' for v in roster['rows'].values()),'matched_ordinary_ranks':sum(v['scope']=='ordinary_school' for v in approved.values()),'matched_training_ranks':sum(v['scope']=='independent_training' for v in approved.values()),'matched_active_ranks':len(active_keys),'changed_or_missing_routes':sorted(unmatched),'independent_owned_pet_heal_source_ranks':len(spring_keys) if a.admitted_only else 0,'independent_owned_pet_venom_source_ranks':len(venom_keys) if a.admitted_only else 0,'independent_owned_pet_fortitude_source_ranks':len(fortitude_keys) if a.admitted_only else 0,'independent_owned_pet_batch_source_ranks':len(pet_batch['matched']),'independent_owned_pet_m106_source_ranks':pet_batch['cohorts'].get('m106',0),'independent_owned_pet_m107_source_ranks':pet_batch['cohorts'].get('m107',0),'independent_owned_pet_m108_source_ranks':pet_batch['cohorts'].get('m108',0),'selection':'formation_media_only' if a.formation_media_only else 'admitted_only' if a.admitted_only else 'explicit_skills' if a.skills else 'all_original_rows_prioritized'}

 # Exact source model/action 401 associations for Bamboo Trial and verified
 # local tribulation replacement bodies (not a reconstructed original roster).
 # These may not be referenced by MagicType; don't invent a group by appearance.
 action_ini=choose(root,'ini/Action3DEffect.ini')
 if action_ini is not None and action_ini.is_file() and action_ini.stat().st_size<=2097152:
  keys={look+'.0401.000.999' for look in ('0146','0400','0469','0480','0101','0404','0429','0443')}; found={}; seen=set()
  for line in action_ini.read_text(encoding='ascii',errors='replace').splitlines():
   key,eq,name=line.strip().partition('=')
   if not eq or key not in keys:continue
   if key in seen:found.pop(key,None);continue
   seen.add(key)
   if re.fullmatch(r'[A-Za-z0-9_-]{1,96}',name):found[key]=name.lower()
  needed.update(found.values())

 # Status and periodic event groups need not appear in MagicType.tsv.
 status=status_dependencies(root,idset)
 if a.admitted_only:
  status={k:v for k,v in status.items() if (k if ':' in k else k+':1') in active_keys}
  # Independent native pet passive is not a school admission statistic.
  # Runtime separately validates species, rank, payment and original body.
  status.update(status_dependencies(root,{'6101385'}))
  status.update({k:v for k,v in fortitude_status.items() if (k if ':' in k else k+':1') in fortitude_keys})
 status.update(pet_batch['status_dependencies'])
 for refs in status.values():needed.update(refs)
 selected_routes=(r for key,r in routes.items() if key in active_keys) if a.admitted_only else (r for key,r in routes.items() if not idset or key.partition(':')[0] in idset)
 indices={r['actions']['uFlyIndex'] for r in selected_routes if r['actions']['bHasFly']=='1' and r['actions']['uFlyIndex'].isdecimal() and int(r['actions']['uFlyIndex'])>0}
 flight=flight_dependencies(root,indices)
 for refs in flight.values():needed.update(refs)
 arrays=array_dependencies(root,idset)
 if a.admitted_only:arrays={k:v for k,v in arrays.items() if k in active_keys}
 for refs in arrays.values():needed.update(refs)
 traps=trap_dependencies(root,idset)
 if a.admitted_only:traps={k:v for k,v in traps.items() if k in active_keys}
 for refs in traps.values():needed.update(v for v in refs if v!="NULL")

 needed.update(attachments.get("private_candidate_bake_groups",[]))
 if a.formation_media_only:
  # This is an isolated diagnostic selection, not a skill-route/cache update.
  needed=set(formation['private_lifecycle_bake_groups'])
  arrays={k:[s['group'] for s in v['slots']] for k,v in formation['rows'].items() if v['valid_source_contract']}
  status={};flight={};traps={}


 # Existing priority source holes are explicit, never filled by similarly named groups.
 # Prioritize actual admitted cast/status/flight/array/trap dependencies even in full-table mode.
 priority=ranked_needed|set(pet_batch['required_groups'])|{'magic_100003_3','conjure-moon'}|set(attachments.get('private_candidate_bake_groups',[]))
 for k,refs in status.items():
  if (k if ':' in k else k+':1') in active_keys:priority.update(refs)
 for k,refs in arrays.items():
  if k in active_keys:priority.update(refs)
 for k,refs in traps.items():
  if k in active_keys:priority.update(x for x in refs if x!='NULL')
 prior_indices={routes[k]['actions']['uFlyIndex'] for k in active_keys if routes[k]['actions']['bHasFly']=='1'}
 for k,refs in flight.items():
  if k in prior_indices:priority.update(refs)
 # Original list parents may have no direct C3 directory. Their child
 # groups are selected/prepared through the same strict per-group cache.
 compound_meta=composites.load(root)
 compound_plans,needed=composites.prepare(compound_meta,needed,dirs,not (a.formation_media_only or a.skills or a.admitted_only or a.action_attachment))
 for parent,plan in compound_plans.items():
  needed.add(parent)
  if parent in priority:priority.update(x['group'] for x in plan['leaves'])
 compound_leaf_keys={x['group'] for p in compound_plans.values() for x in p['leaves']}
 # The existing runtime selection is immutable. Broader raw status records
 # keep their independently resumable atlas work in the private cache only.
 runtime_needed=set(needed)
 full_table=not (a.formation_media_only or a.skills or a.admitted_only or a.action_attachment)
 raw_status=raw_status_media.collect(root) if full_table else raw_status_media.empty("not_selected")
 raw_status_keys=set(raw_status['groups'])
 needed.update(raw_status_keys)
 texture_only_keys=compound_leaf_keys|raw_status_keys|set(pet_batch['required_groups'])
 compound_texture_only=composites.texture_only_dirs(sources,texture_only_keys,dirs)
 def expected_missing():
  out=defaultdict(list);mp=root/'_manifest/manifest_full.tsv.gz'
  if not mp.is_file() or mp.is_symlink() or mp.stat().st_size>32<<20:return out
  try:
   with gzip.open(mp,'rt',encoding='utf-8-sig',newline='') as f:
    total=0
    def bounded():
     nonlocal total
     while line:=f.readline(8193):
      total+=len(line)
      if len(line)>8192 or total>100<<20:raise ValueError('source manifest too large')
      yield line
    for r in csv.DictReader(bounded(),delimiter='\t'):
     name=r['path'].replace('\\','/');low=name.lower();parts=low.split('/')
     if low.startswith('c3/effect/') and len(parts)>=4 and parts[-2] in needed and Path(low).suffix in ('.c3','.dds') and all(x not in ('','..','.') and ':' not in x for x in parts):
      out[parts[-2]].append(name)
  except (OSError,UnicodeError,ValueError,KeyError,EOFError):return defaultdict(list)
  return out
 expected=expected_missing()

 # One verified group at a time: persistent receipts survive interrupted runs.
 # Never publish effects.json until the entire requested selection is complete.
 with tempfile.TemporaryDirectory(prefix='kxfx-') as tmp:
  tmp=Path(tmp);backend='numpy'
  if os.name=='posix' and not a.portable and shutil.which('c++'):
   out=tmp/'raster.so';subprocess.run(['c++','-O3','-shared','-fPIC',str(Path(bake.__file__).with_name('raster.cpp')),'-o',str(out)],check=True);bake.accel(out);backend='native'
  from PIL import __version__ as pillow_version
  import numpy as np
  strict=not a.allow_inferred_materials
  gc=Cache(resume,cache,{'strict_materials':strict,'numpy':np.__version__,'pillow':pillow_version},backend)
  bake.A=cache/'atlases';bake.A.mkdir(exist_ok=True);bake.I=tmp/'mesh';bake.I.mkdir();bake.Q=tmp
  verified={}
  present_candidates={}
  for n in sorted(needed,key=lambda x:(0 if x in ('magic_100003_3','conjure-moon') else 1 if x in priority else 2 if x in runtime_needed else 3,x)):
   if not re.fullmatch(r'[A-Za-z0-9_+.-]{1,120}',n) or n in ('.','..'):continue
   opt=sorted(dirs.get(n,[]));present_candidates[n]=opt
   if n in compound_plans:
    groups[n]={'status':compound_plans[n]['status'],'composite_parent':True};continue
   if not opt:
    groups[n]={'status':'source_texture_only_no_c3' if n in compound_texture_only else 'source_group_missing','expected_files':sorted(expected[n])}
    if n in compound_texture_only:groups[n]['texture_only_candidates']=compound_texture_only[n]
    continue
   si,d=opt[0]
   if len([q for q in opt if q[0]==si])>1:groups[n]={'status':'source_directory_ambiguous'};continue
   try:
    signature,source_files=gc.describe(n,si,sources[si],d)
    verified[n]=(si,d,source_files)
    cached=gc.reuse(n,signature,source_files)
    if cached is not None:
     if source_record(sources[si],d)!=source_files:raise ValueError('source changed while reusing')
     groups[n]=cached;print(n,'reused',cached['status'],flush=True);continue
    if a.limit_new_groups is not None and gc.built>=a.limit_new_groups:
     print(json.dumps({'state':'checkpoint_paused','resume_root':str(resume),'incremental':gc.stats(),'next_group':n,'published':False}),flush=True)
     return 3
    c3.ROOT=bake.SRC=sources[si];c3.OUT=bake.I;bake.readtex.cache_clear()
    m=c3.run(n,d)
    _,g=bake.bake(n,strict_materials=strict)
    g.update(status='ready' if 'src' in g else 'no_renderable_material',source=('root/c3/effect/' if si==0 else 'extra-fx/')+d.relative_to(sources[si]).as_posix(),sourceErrors=m['errors'],sourceUnbound=m['unboundChunks'],source_content_signature=signature)
    if (g['sourceErrors'] or g['sourceUnbound'] or g.get('missing') or g.get('extra',{}).get('sourceShapes') or g.get('extra',{}).get('inferMaterialLayers')) and 'src' in g:g['status']='partial'
    if source_record(sources[si],d)!=source_files:raise ValueError('source changed while baking')
    gc.publish(n,signature,source_files,g)
    groups[n]=g
   except (Exception,AssertionError) as err:groups[n]=dict(status='unsupported_or_bad_data',error=str(err) or type(err).__name__)
   finally:
    for f in (bake.I/(n+'.npz'),bake.I/(n+'.json'),bake.Q/(n+'.png')):
     if f.is_file():f.unlink()
   print(n,groups[n]['status'],flush=True)
  latest=scan_sources(sources)
  if any(sorted(latest.get(k,[]))!=v for k,v in present_candidates.items()):raise ValueError('effect group directories changed during preparation; resume with current source')
  for k,(si,d,rows) in verified.items():
   if source_record(sources[si],d)!=rows:raise ValueError('effect group source changed during preparation: '+k)
  if composites.load(root)!=compound_meta:raise ValueError('compound source definitions changed during preparation')
  if composites.texture_only_dirs(sources,texture_only_keys,latest)!=compound_texture_only:raise ValueError('candidate DDS-only paths changed during preparation')
  if full_table and raw_status_media.collect(root)!=raw_status:raise ValueError('raw SkillStatus candidate source changed during preparation')
  if pet_batch_media.audit_or_empty(root,pet_batch_selection)!=pet_batch:raise ValueError('independent pet media source changed during preparation')
  raw_status_out=raw_status_media.attach_prepared(raw_status,groups,runtime_needed,cache)
  # Candidate-only art lives in Cache's content-addressed private work
  # records, but is deliberately absent from effects.json/groups.
  groups={key:value for key,value in groups.items() if key in runtime_needed}
  compound_out=composites.finalize(compound_meta,compound_plans,groups,verified,sources,strict,cache)
  stats=gc.stats()
  pet_batch['camera_candidates']=pet_batch_media.camera_preflight(root,pet_batch)
  pet_batch['media_proofs']=pet_batch_media.prepared_proofs(pet_batch,groups,verified,sources,strict,cache)
  if direct_stage is not None:
   for g in groups.values():
    if 'src' in g:g['src']='atlases/'+filehash(cache/g['src'])+'.webp'
  if a.formation_media_only:routes={k:v for k,v in routes.items() if k in arrays}
  pet_batch['prepared_group_states']={n:groups.get(n,{}).get('status','not_prepared') for n in pet_batch['required_groups']}
  result=dict(version=1,routes=routes,audio=audio,groups=groups,petBatchMediaCandidates=pet_batch,statusDependencies=status,rawStatusCandidates=raw_status_out,flightDependencies=flight,arrayDependencies=arrays,trapDependencies=traps,coverage=coverage_counts(routes,runtime_needed,groups),missingAudio=sorted({ref for r in routes.values() for ref in r['sounds'].values() if ref not in audio}),admission=admission,incremental=stats,actionAttachmentQueries=queries,actionAttachmentAudit=attachments,formationMediaAudit=formation,materialPolicy='exact_embedded_name_only' if strict else 'same_number_preview_allowed',effectLists=compound_out)
 if a.formation_media_only:result.update(runtimePlayback='not_enabled',candidateSchema='kx.formation_effect_candidates/1')
 atomic_json((resume if direct_stage is not None else cache)/('formation-effects.json' if a.formation_media_only else 'effects.json'),result)
 if direct_stage is not None:
  direct_stage.cleanup();direct_guard.__exit__(None,None,None);atexit.unregister(direct_guard.__exit__)
 print(json.dumps({'coverage':result['coverage'],'admission':admission,'incremental':stats,'raw_status_candidates':raw_status_out['summary']},ensure_ascii=False))
if __name__=='__main__':raise SystemExit(main())
