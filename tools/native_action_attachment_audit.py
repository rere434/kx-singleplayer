"""Read original motion attachment candidates without guessing the client's wildcard rules.
Explicit look/weapon/action queries are diagnostic, not proof a runtime actor uses that category.
Only exact look+weapon table rows with a same-directory plain original motion may be prepared
as PRIVATE candidate atlases; this tool never enables a runtime playback route.
"""
import argparse,csv,gzip,json,re,stat
from pathlib import Path
from collections import defaultdict
from plain_config import choose,fold
from fx_group_cache import path_guard,linked,filehash,scan_sources

NAMES={'Action3DEffect.ini':(4,4,3,3),'RoleWeapon3DEffect.ini':(4,4,3,3),'ActionSound.ini':(4,3,4)}
GROUP=re.compile(r'[A-Za-z0-9_-]{1,96}\Z')
SOUND=re.compile(r'sound/[A-Za-z0-9_-]{1,96}\Z')
QUERY=re.compile(r'(0001|0003):([0-9]{3}):([0-9]{1,3})\Z')
HEADER=b'MAXFILE C3 00001'

def normalize(queries):
    out=[]
    if len(queries)>32:raise ValueError("at most 32 explicit action queries")
    for s in queries:
        q=QUERY.fullmatch(s)
        if not q or not 1<=int(q[3])<=999:raise ValueError("expected exact player look:weapon directory:action, e.g. 0003:420:610")
        k=f'{q[1]}:{q[2]}:{int(q[3])}'
        if k in out:raise ValueError("duplicate action query "+k)
        out.append(k)
    return sorted(out)

def child(parent,name):
    path_guard(parent)
    if not parent.is_dir():return None
    got=[q for q in parent.iterdir() if fold(q.name)==fold(name)]
    if len(got)>1:raise ValueError("ambiguous source path "+str(parent/name))
    if not got:return None
    p=got[0];path_guard(p)
    return p

def find(root,parts):
    p=root
    for seg in parts:
        p=child(p,seg)
        if p is None:return None
    return p

def motion(root,look,weap,action):
    rel=f'c3/{look}/{weap}/{action:03d}.c3';p=find(root,rel.split('/'))
    if p is None:return {'requested_path':rel,'status':'source_motion_missing'}
    st=p.stat(follow_symlinks=False)
    if linked(p) or not stat.S_ISREG(st.st_mode):raise ValueError("invalid original motion object")
    with p.open('rb') as f:valid=f.read(len(HEADER))==HEADER
    return {'requested_path':rel,'actual_path':p.relative_to(root).as_posix(),'bytes':st.st_size,'sha256':filehash(p),'status':'plain_motion_file' if valid else 'unrecognized_motion_header','runtime_bone_binding':'not_checked'}

def original_rows(root,leaf):
    p=choose(root,'ini/'+leaf);r={};seen=set();dups=set();meta={'logical_path':'ini/'+leaf,'status':'missing'}
    if p is None:return r,meta
    st=p.stat(follow_symlinks=False)
    if st.st_size>2<<20:raise ValueError("oversized source action table")
    widths=NAMES[leaf]
    try:text=p.read_text(encoding='utf-8-sig',errors='strict')
    except UnicodeError:text=p.read_text(encoding='gb18030',errors='strict')
    for row in text.splitlines():
        if len(row)>2048:raise ValueError("oversized source action row")
        key,eq,val=row.strip().partition('=')
        parts=key.split('.')
        if not eq or len(parts)!=len(widths) or any(not part.isascii() or not part.isdecimal() or len(part)!=w for part,w in zip(parts,widths)):continue
        if key in seen:r.pop(key,None);dups.add(key);continue
        seen.add(key)
        val=val.replace('\\','/').lower()
        if (SOUND if leaf=='ActionSound.ini' else GROUP).fullmatch(val):r[key]=val
    meta.update(status='read',actual_path=p.relative_to(root).as_posix(),sha256=filehash(p,2<<20),rows=len(r),duplicate_keys_removed=len(dups))
    return r,meta

def audio_info(root,stem):
    # Exact stem only, no search of unrelated files and no playback.
    rows=[]
    for ext in ('.wav','.ogg'):
        p=find(root,(stem+ext).split('/'))
        if p is None:continue
        st=p.stat(follow_symlinks=False)
        if not stat.S_ISREG(st.st_mode) or linked(p):raise ValueError("invalid original audio object")
        with p.open('rb') as f:head=f.read(12)
        valid=(head[:4]==b'RIFF' and head[8:12]==b'WAVE') if ext=='.wav' else (head[:4]==b'OggS')
        rows.append({'actual_path':p.relative_to(root).as_posix(),'bytes':st.st_size,'sha256':filehash(p),'header_matches':valid})
    return {'source_files':rows,'status':'missing_original_audio_stem' if not rows else 'ambiguous_original_audio_stem' if len(rows)>1 else 'single_original_audio_candidate' if rows[0]['header_matches'] else 'unrecognized_original_audio_header','runtime_playback':'not_enabled','decode_check':'header_only'}

def choose_candidates(tables,look,weap,action):
    ac=f'{action:04d}';out=[]
    for leaf,t in tables.items():
        for key,val in t.items():
            parts=key.split('.')
            l,w,code=(parts[0],parts[1],parts[2]) if leaf=='ActionSound.ini' else (parts[0],parts[2],parts[1])
            if l not in (look,'9999') or w not in (weap,'999') or code!=ac:continue
            exact=l==look and w==weap
            v={'table':leaf,'raw_key':key,'match':'exact_look_weapon_action' if exact else 'wildcard_candidate_not_resolved','runtime_binding':'not_established'}
            if leaf=='ActionSound.ini':v['sound_stem']=val
            else:
                v.update(group=val,raw_context=parts[3],context_interpretation='unverified')
            out.append(v)
    return sorted(out,key=lambda x:(x["table"],x["raw_key"]))

def expected(root,keys):
    p=find(root,['_manifest','manifest_full.tsv.gz'])
    if p is None:return {}
    if not p.is_file() or p.stat().st_size>32<<20:raise ValueError("invalid optional target manifest")
    out=defaultdict(lambda:{'c3':0,'dds':0});total=0
    with gzip.open(p,'rt',encoding='utf-8-sig',newline='') as f:
        def lines():
            nonlocal total
            while row:=f.readline(8193):
                total+=len(row)
                if len(row)>8192 or total>100<<20:raise ValueError("oversized target manifest")
                yield row
        for r in csv.DictReader(lines(),delimiter='\t'):
            name=r.get('path','').replace('\\','/').lower();parts=name.split('/')
            if not name.startswith('c3/effect/') or len(parts)<4 or parts[-2] not in keys or any(x in ('','.','..') or ':' in x for x in parts):continue
            ext=Path(parts[-1]).suffix.lower()
            if ext in ('.c3','.dds'):out[parts[-2]][ext[1:]]+=1
    return dict(out)

def audit(root,queries,extra=None,dirs=None):
    root=Path(root).absolute();path_guard(root);queries=normalize(queries)
    tables={};provenance={}
    for leaf in NAMES:
        tables[leaf],provenance[leaf]=original_rows(root,leaf)
    out=[];keys=set();preparing=set()
    for k in queries:
        look,weap,ac=k.split(':');act=int(ac);mr=motion(root,look,weap,act);cand=choose_candidates(tables,look,weap,act)
        for c in cand:
            if 'sound_stem' in c:c['audio']=audio_info(root,c['sound_stem']);continue
            if 'group' not in c:continue
            keys.add(c['group'])
            eligible=c['match']=='exact_look_weapon_action' and mr['status']=='plain_motion_file'
            c['eligible_for_private_candidate_bake']=eligible
            if eligible:preparing.add(c['group'])
        out.append({'query':k,'motion':mr,'candidates':cand})
    source=find(root,['c3','effect'])
    sources=[source] if source is not None else []
    if extra is not None:sources.append(Path(extra).absolute())
    dirs=scan_sources(sources) if dirs is None else dirs
    expect=expected(root,keys);groups={}
    for name in sorted(keys):
        present=[]
        for si,p in sorted(dirs.get(name,[])):
            q=[x for x in p.iterdir() if x.is_file() and x.suffix.lower() in ('.c3','.dds')]
            present.append({'scope':si,'directory':p.relative_to(sources[si]).as_posix(),'c3':sum(x.suffix.lower()=='.c3' for x in q),'dds':sum(x.suffix.lower()=='.dds' for x in q)})
        groups[name]={'present_directories':present,'target_manifest_counts':expect.get(name),'runtime_playback':'not_enabled'}
    return {'schema':'kx.action_attachment_candidates/1','queries':out,'source_tables':provenance,'groups':groups,'private_candidate_bake_groups':sorted(preparing),'runtime_playback':'not_enabled','wildcard_and_context_order':'not_verified','motion_binding':'file presence/header/hash only; actor bone compatibility is a separate native check'}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root',required=True,type=Path);p.add_argument('--query',action='append',required=True,help='look:weapon:action, exact diagnostic inputs')
    p.add_argument('--extra-fx',type=Path)
    a=p.parse_args()
    try:print(json.dumps(audit(a.root,a.query,a.extra_fx),ensure_ascii=False,indent=2))
    except (OSError,ValueError,UnicodeError) as e:p.error(str(e))
if __name__=='__main__':main()
