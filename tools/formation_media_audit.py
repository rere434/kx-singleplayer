"""Inspect original BattleArray 3-slot media links, not original stage timing or positioning.
Only known nine formation roots' twelve ordinary grades, with independent skill and status rows.
No runtime playback, placement, network, or original resource writes.
"""
import argparse,json,re
from pathlib import Path
from collections import defaultdict
from plain_config import choose
from fx_group_cache import path_guard,filehash,scan_sources
from native_action_attachment_audit import find,expected

FORMS={"100001":"剑阵","100022":"金仙剑阵","100023":"灵霄剑阵","100024":"焚天剑阵","100025":"狂涛仙阵","100705":"火云剑阵","100706":"红莲剑阵","100740":"冲霄仙阵","100741":"怒涛仙阵"}
IMMORTAL={"100022","100023","100024","100025"}
FIELDS=["uTarget","bHasIntone","uIntoneAction","uIntoneDelay","bHasAtk","uAtkAction","uAtkDelay","bHasFly","bHasHit","uHitCount","bHasBack","uTimeDelayBeforeStart","uNextDelay"]
SLOTS=("Effect1","Effect2","Effect3")
GROUP=re.compile(r'[A-Za-z0-9_-]{1,96}\Z')
ST_FIELDS=("strStatusEffect","strEventEffect","dwTurnAmount")
KEYS={f"{k}{g:02d}" for k in FORMS for g in range(1,13)}

def source_path(root,logical,limit):
    p=choose(root,logical)
    if p is None:return None,{'status':'source_missing','logical':logical}
    if p.stat().st_size>limit:raise ValueError("oversized native source table "+logical)
    return p,{'status':'read','logical':logical,'actual':p.relative_to(root).as_posix(),'sha256':filehash(p,limit)}

def array_rows(root):
    p,meta=source_path(root,'ini/BattleArray.ini',2<<20)
    if p is None:return {},meta
    try:txt=p.read_text(encoding='utf-8-sig',errors='strict')
    except UnicodeError:txt=p.read_text(encoding='gb18030',errors='strict')
    rows={};seen=set();dup=set();current=None
    for line in txt.splitlines():
        if len(line)>8192:raise ValueError("oversized source array row")
        q=line.strip()
        if not q or q.startswith((';','#')):continue
        if q.startswith('[') and q.endswith(']'):
            current=None;key=q[1:-1]
            if key not in KEYS:continue
            if key in seen:rows.pop(key,None);dup.add(key);continue
            seen.add(key);rows[key]=[];current=key
        elif current is not None:rows[current].append(q)
    out={};bad=[]
    for key,seq in rows.items():
        refs={}
        if len(seq)==3:
            for q in seq:
                k,sep,v=q.partition('=')
                if not sep or k not in SLOTS or k in refs or (not GROUP.fullmatch(v) or v.casefold() in ('null','0')):refs={};break
                refs[k]=v
        if len(refs)==3:out[key]=[refs[k] for k in SLOTS]
        else:bad.append(key)
    if filehash(p,2<<20)!=meta['sha256']:raise ValueError('array source changed while scanning')
    meta.update(duplicate_keys=sorted(dup),malformed_keys=sorted(bad))
    return out,meta

def tsv_rows(root,logical,needed,make_key,limit):
    p,meta=source_path(root,logical,limit)
    if p is None:return {},meta
    rows={};seen=set();dup=set()
    with p.open(encoding='utf-8-sig',newline='') as f:
        header=f.readline().rstrip('\r\n').split('\t')
        if any(header.count(k)!=1 for k in needed):raise ValueError("invalid source columns "+logical)
        idx={k:header.index(k) for k in needed}
        for l in f:
            if len(l)>32768:raise ValueError("oversized source TSV row "+logical)
            row=l.rstrip('\r\n').split('\t')
            if len(row)<=max(idx.values()):continue
            key=make_key(row,idx)
            if key not in KEYS:continue
            if key in seen:rows.pop(key,None);dup.add(key);continue
            seen.add(key)
            if len(row)!=len(header):continue
            rows[key]={k:row[i] for k,i in idx.items()}
    if filehash(p,limit)!=meta['sha256']:raise ValueError('TSV source changed while scanning')
    meta['duplicate_keys']=sorted(dup)
    return rows,meta

def skill_key(row,idx):
    sid,grade=row[idx['idType']],row[idx['uLevel']]
    if sid not in FORMS or not grade.isdecimal():return ''
    g=int(grade)
    return sid+f'{g:02d}' if 1<=g<=12 and grade==str(g) else ''

def stage_hint(name):
    # Only words in the ORIGINAL group name. The engine timing/position
    # rules are not in this table and may not follow the apparent name.
    q=name.lower()
    if 'disappear' in q or 'destroy' in q:return 'departure_name_hint'
    if 'persist' in q or 'cyc' in q:return 'persistent_name_hint'
    if 'appear' in q or q.startswith(('lineup2','lineup2-','lineup2_')):return 'appearance_name_hint'
    return 'name_semantics_unknown'

def audit(root,extra=None,dirs=None):
    root=Path(root).absolute();path_guard(root)
    arrays,am=array_rows(root)
    magic,mm=tsv_rows(root,'ini/sdb_tsv/MagicType.tsv',['idType','uLevel']+FIELDS,skill_key,16<<20)
    stats,sm=tsv_rows(root,'ini/sdb_tsv/SkillStatus.tsv',['dwSkillID']+list(ST_FIELDS),lambda r,i:r[i['dwSkillID']],8<<20)
    rows={};all_names=set();eligible=set();used=defaultdict(list)
    for sid in FORMS:
        for g in range(1,13):
            key=sid+f'{g:02d}';rid=sid+':'+str(g);r=magic.get(key,{});st=stats.get(key,{});a=arrays.get(key,[])
            m_ok=[r.get(k) for k in FIELDS]==['8','1','902' if sid in IMMORTAL else '901','0','1','0','0','0','1','1','0','0','1000']
            s_ok=[str(st.get(k,'')).lower() for k in ST_FIELDS]==['noconfirm074','null','0']
            slots=[{'field':field,'raw_name':raw,'group':raw.lower(),'semantics':stage_hint(raw),'timing_position':'unverified'} for field,raw in zip(SLOTS,a)]
            errors=[]
            if len(slots)!=3:errors.append('array_row_missing_or_ambiguous')
            if not m_ok:errors.append('original_formation_skill_row_missing_or_changed')
            if not s_ok:errors.append('independent_zero_turn_status_marker_missing_or_changed')
            rows[rid]={'id':sid,'name':FORMS[sid],'rank':g,'class':'immortal_source' if sid in IMMORTAL else 'ordinary_source','slots':slots,'raw_skill_fields':r,'raw_independent_marker':st,'valid_source_contract':not errors,'errors':errors,'runtime_playback':'not_enabled'}
            for q in slots:
                name=q['group'];all_names.add(name);used[name].append(rid+':'+q['field'])
                if not errors:eligible.add(name)
    sources=[];source=find(root,['c3','effect'])
    if source is not None:sources.append(source)
    if extra is not None:sources.append(Path(extra).absolute())
    dirs=scan_sources(sources) if dirs is None else dirs
    expect=expected(root,all_names);groups={}
    for name in sorted(all_names):
        options=[]
        for si,p in sorted(dirs.get(name,[])):
            f=[x for x in p.iterdir() if x.is_file() and x.suffix.lower() in ('.c3','.dds')]
            options.append({'scope':si,'directory':p.relative_to(sources[si]).as_posix(),'c3':sum(x.suffix.lower()=='.c3' for x in f),'dds':sum(x.suffix.lower()=='.dds' for x in f)})
        first=[o for o in options if o['scope']==options[0]['scope']] if options else []
        groups[name]={'referenced_slots':used[name],'eligible_private_bake':name in eligible,'present_directories':options,'status':'source_group_missing' if not options else 'source_directory_ambiguous' if len(first)>1 else 'source_group_candidate_present','target_manifest_counts':expect.get(name),'runtime_playback':'not_enabled'}
    return {'schema':'kx.formation_media_audit/1','source_tables':{'array':am,'skill':mm,'status':sm},'rows':rows,'groups':groups,'private_lifecycle_bake_groups':sorted(eligible),'summary':{'roots':len(FORMS),'expected_ordinary_rows':len(KEYS),'valid_source_rows':sum(q['valid_source_contract'] for q in rows.values()),'unique_raw_groups':len(all_names),'private_bake_groups':len(eligible),'present_group_candidates':sum(q['status']=='source_group_candidate_present' for q in groups.values()),'target_manifest_groups':len(expect),'target_manifest_files':sum(sum(v.values()) for v in expect.values())},'runtime_playback':'not_enabled','layout_timing_never_inferred':True,'zero_turn_marker_not_lifecycle_duration':True}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root',type=Path,required=True);p.add_argument('--extra-fx',type=Path)
    a=p.parse_args()
    try:print(json.dumps(audit(a.root,a.extra_fx),ensure_ascii=False,indent=2))
    except (ValueError,OSError,UnicodeError) as e:p.error(str(e))
if __name__=='__main__':main()
