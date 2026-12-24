"""Independent reviewed pet media candidates; never proof of paid learning or combat.

Read exact original tables (including the plain overlay), the user's source
files and optional historical target manifest. No generated media or aliases.
"""
import argparse
import csv
import gzip
import json
import hashlib
import math
import re
import struct
from collections import Counter, defaultdict
from pathlib import Path, PurePosixPath

from fx_group_cache import canonical, linked, path_guard, scan_sources, filehash
from plain_config import choose

PROFILE=Path(__file__).with_name('pet_batch_media_profile.json')
SCHEMA='kx.pet-batch-media-source/1'

def profile():
    p=json.loads(PROFILE.read_text(encoding='utf-8'))
    if p.get('schema')!=SCHEMA or p.get('scope')!='independent_pet_source_candidates':
        raise ValueError('invalid independent pet source profile')
    return p['skills']

def _tsv(root,relative,id_col,roots,rank_col=None):
    path=choose(root,relative); rows={};duplicates=set();malformed=set()
    if path is None:return rows,duplicates,malformed
    path_guard(path)
    if not path.is_file() or path.stat().st_size>16<<20:raise ValueError('invalid original pet source table')
    with path.open(encoding='utf-8-sig',newline='') as f:
        read=csv.DictReader(f,delimiter='\t')
        if not read.fieldnames or len(read.fieldnames)!=len(set(read.fieldnames)) or id_col not in read.fieldnames or rank_col and rank_col not in read.fieldnames:
            raise ValueError('ambiguous original pet source columns')
        for i,r in enumerate(read):
            if i>=100000:raise ValueError('original source row budget exceeded')
            token=r.get(id_col,'') or ''
            sid=token if rank_col else token[:-2]
            if sid not in roots:continue
            n=r.get(rank_col,'') if rank_col else token[-2:]
            try:
                grade=int(n)
                if grade not in range(1,10) or n!=(str(grade) if rank_col else f'{grade:02}'):raise ValueError()
            except (TypeError,ValueError):
                malformed.add(sid);continue
            k=f'{sid}:{grade}'
            if k in rows or k in duplicates:
                duplicates.add(k);rows.pop(k,None);continue
            if None in r or None in r.values():duplicates.add(k);continue
            rows[k]=r
    return rows,duplicates,malformed

def _explain(root,roots):
    path=choose(root,'ini/MagicExplain.ini')
    if path is None:return {},set()
    path_guard(path)
    if not path.is_file() or path.stat().st_size>4<<20:raise ValueError('invalid original explain table')
    raw=path.read_bytes()
    if b'\0' in raw:raise ValueError('invalid original explain bytes')
    try:text=raw.decode('utf-8-sig')
    except UnicodeError:text=raw.decode('gb18030')
    out={};invalid=set();current=None
    for line in text.splitlines():
        s=line.strip()
        if s.startswith('[') and s.endswith(']'):
            current=s[1:-1]
            if current in roots:
                if current in out:invalid.add(current)
                out[current]={}
        elif current in roots and '=' in s:
            k,v=s.split('=',1)
            if k in out[current]:invalid.add(current)
            out[current][k]=v
    return out,invalid

def audit_source(root,selected=None):
    """Match complete exact source row hashes, sequentially I..IX for each
    root. A changed/absent grade cuts that root's candidate sequence; unrelated
    source roots remain intact. Resource presence is independent of admission."""
    root=Path(root);spec=profile();roots=set(spec) if selected is None else set(spec)&set(selected)
    magic,mp_dup,mp_bad=_tsv(root,'ini/sdb_tsv/MagicType.tsv','idType',roots,'uLevel')
    status,st_dup,st_bad=_tsv(root,'ini/sdb_tsv/SkillStatus.tsv','dwSkillID',roots)
    ex,ex_bad=_explain(root,roots)
    matched={};missing={};skills={};groups=set();statuses={};adds={};blocked={}
    for sid in sorted(roots):
        p=spec[sid];bad=sid in mp_bad|st_bad|ex_bad
        if all(q['status_sha256'] is None for q in p['ranks'].values()) and any(k.startswith(sid+':') for k in (*status,*st_dup)):bad=True
        cut=''
        for n in range(1,10):
            k=f'{sid}:{n}';proof=p['ranks'][str(n)];r=magic.get(k);s=status.get(k)
            if bad:cut='malformed_original_root'
            elif not cut and (k in mp_dup or k in st_dup):cut='duplicate_original_row'
            elif not cut and (r is None or canonical(r)!=proof['magic_sha256']):cut='magic_source_missing_or_changed'
            elif not cut and (canonical(s) if s is not None else None)!=proof['status_sha256']:cut='status_source_missing_or_changed'
            elif not cut and canonical([ex.get(sid,{}).get('Name'),ex.get(sid,{}).get('Explain'+str(n))])!=proof['explain_sha256']:cut='explain_source_missing_or_changed'
            if cut:
                missing[k]=cut;continue
            matched[k]={'scope':'independent_pet_source_candidate','cohort':p['cohort'],'mp':int(r['dwCostMp']),'motion':p['source_motion'],'target_motion':p['target_motion']}
            for g in p['active_groups']:groups.add(g['name'])
            status_refs=[q for q in (p['status_group'],p['event_group']) if q!='NULL']
            if status_refs:
                statuses[sid if n==1 else k]=status_refs
                groups.update(status_refs)
            if p.get('add_group','NULL')!='NULL':
                adds[sid if n==1 else k]=[p['add_group']]
                groups.add(p['add_group'])
            blocked.update(p.get('binding_unresolved',{}))
        skills[sid]={k:p[k] for k in ('cohort','species','source_motion','target_motion','name_group','active_groups','inactive_groups','status_group','event_group','add_group','binding_unresolved')}
        skills[sid]['camera_routes']=p.get('camera_routes',{})
        skills[sid]['matched_grades']=[int(k.split(':')[1]) for k in matched if k.startswith(sid+':')]
    active=sorted({g['name'] for sid,p in skills.items() if p['matched_grades'] for g in p['active_groups']})
    return {'schema':SCHEMA,'scope':'independent_pet_source_candidates_only','skills':skills,'matched':matched,'cohorts':dict(Counter(v['cohort'] for v in matched.values())),'missing_or_changed':missing,'active_groups':active,'required_groups':sorted(groups),'status_dependencies':statuses,'add_dependencies':adds,'binding_unresolved':blocked}

def audit_or_empty(root,selected=None):
    try:return audit_source(root,selected)
    except (OSError,UnicodeError,ValueError,KeyError) as err:
        # Source failures close only these independent candidates.
        return {'schema':SCHEMA,'scope':'independent_pet_source_candidates_only','skills':{},'matched':{},'missing_or_changed':{},'active_groups':[],'required_groups':[],'status_dependencies':{},'add_dependencies':{},'binding_unresolved':{},'cohorts':{},'source_error':type(err).__name__}

def exact_path(root,rel):
    cur=root
    try:
        path_guard(cur)
        for part in rel.split('/'):
            if not cur.is_dir():return None
            candidates=[p for p in cur.iterdir() if p.name.casefold()==part.casefold()]
            if len(candidates)!=1 or linked(candidates[0]):return None
            cur=candidates[0]
        return cur
    except (OSError,ValueError):return None

def target_files(root,group_names,body_ids):
    p=exact_path(root,'_manifest/manifest_full.tsv.gz')
    out={'status':'absent','groups':{},'bodies':{}}
    if p is None or not p.is_file() or p.stat().st_size>32<<20:return out
    g=defaultdict(list);b=defaultdict(set)
    try:
        with gzip.open(p,'rt',encoding='utf-8-sig',newline='') as f:
            total=0
            def bounded():
                nonlocal total
                while line:=f.readline(8193):
                    total+=len(line)
                    if len(line)>8192 or total>100<<20:raise ValueError('target tree budget exceeded')
                    yield line
            for r in csv.DictReader(bounded(),delimiter='\t'):
                rel=r['path'].replace('\\','/');parts=rel.lower().split('/')
                if any(not q or q in ('.','..') or ':' in q for q in parts):continue
                if parts[:2]==['c3','effect'] and len(parts)>=4 and parts[-2] in group_names and Path(parts[-1]).suffix in ('.c3','.dds'):
                    g[parts[-2]].append(rel)
                if parts[:2]==['c3','monster'] and len(parts)==4 and parts[2] in body_ids:b[parts[2]].add(parts[-1])
        return {'status':'historical_target_not_current_files','groups':dict(g),'bodies':{k:sorted(v) for k,v in b.items()}}
    except (OSError,UnicodeError,ValueError,KeyError,EOFError):
        out['status']='invalid_optional_manifest';return out


def camera_preflight(root,audit):
    """Exact original route variants/EC samples are diagnostic only. Neither
    a selected variant nor model/phase anchor is inferred for actual casts."""
    root=Path(root)
    requested=[(sid,p) for sid,p in audit.get('skills',{}).items() if p['matched_grades'] and p.get('camera_routes')]
    if not requested:return []
    p=choose(root,'ini/CameraTrack.ini');table=defaultdict(set)
    if p is not None:
        try:
            path_guard(p)
            if not p.is_file() or p.stat().st_size>262144:raise ValueError()
            before=filehash(p,262144);text=p.read_text(encoding='ascii')
            if filehash(p,262144)!=before:raise ValueError('changed camera table')
            for line in text.splitlines():
                row=line.strip().split('	')
                if len(row)!=4 or row[3] not in ('1','2'):continue
                rel=row[1].replace('\\','/')
                if not re.fullmatch(r'ec/[A-Za-z0-9_().-]{1,123}\.ec',rel,re.IGNORECASE) or rel.split('/')[-1].startswith('.'):continue
                table[(row[0],row[3])].add(rel)
        except (OSError,UnicodeError,ValueError):table.clear()
    results=[]
    for sid,spec in requested:
        for phase,route in sorted(spec['camera_routes'].items()):
            variants=[]
            for v in ('1','2'):
                rels=sorted(table.get((route,v),set()))
                r={'source_variant':int(v),'state':'missing_original_camera_route' if not rels else 'ambiguous_original_camera_route' if len(rels)!=1 else 'source_camera_missing','paths':rels}
                if len(rels)==1:
                    path=exact_path(root,rels[0])
                    if path is not None and path.is_file():
                        try:
                            if not 36<=path.stat().st_size<=4+32*4096:raise ValueError()
                            raw=path.read_bytes()
                            count=struct.unpack_from('<I',raw)[0]
                            if not 1<=count<=4096 or len(raw)!=4+count*32:raise ValueError()
                            previous=-1
                            for i in range(count):
                                ms,fov,*coords=struct.unpack_from('<I7f',raw,4+i*32)
                                if i==0 and ms!=0 or not previous<ms<=180000 or not math.isfinite(fov) or not 1<=fov<=165 or any(not math.isfinite(x) for x in coords):raise ValueError()
                                eye=coords[:3];focus=coords[3:]
                                if math.dist(eye,[0,0,0])>100000 or math.dist(focus,[0,0,0])>100000 or sum((a-b)**2 for a,b in zip(eye,focus))<.0001:raise ValueError()
                                previous=ms
                            sha=hashlib.sha256(raw).hexdigest()
                            if filehash(path,4+32*4096)!=sha:raise ValueError('changed original EC')
                            r.update(state='original_ec_valid_samples',keys=count,duration_ms=previous,source_sha256=sha)
                        except (OSError,ValueError,struct.error):r['state']='invalid_original_ec'
                variants.append(r)
            results.append({'skill':sid,'matched_grades':spec['matched_grades'],'source_phase':int(phase),'source_route':route,'variants':variants,'runtime_camera_authority':False})
    return results

def preflight(root,audit,extra_fx=None,dirs=None,prepared=None):
    """Inventory only; ready/partial material decode comes exclusively from the
    actual baker receipts, not a filename or an assumed numeric texture."""
    root=Path(root)
    names={g for p in audit['skills'].values() if p['matched_grades'] for g in ([x['name'] for x in p['active_groups']+p['inactive_groups']]+[p['name_group'],p['status_group'],p['event_group'],p['add_group']]) if g!='NULL'}
    body_ids={b for p in audit['skills'].values() if p['matched_grades'] for b in p['species'].values()}
    target=target_files(root,names,body_ids)
    sources=[p for p in [exact_path(root,'c3/effect'),Path(extra_fx) if extra_fx is not None else None] if p is not None and p.is_dir()]
    # fx_prepare already obtains its validated source list and group locations;
    # use only same original group directories, never a nearby spelling/number.
    if dirs is None:dirs=scan_sources(sources) if sources else {}
    from native_effect_lists import texture_only_dirs
    texture_only=texture_only_dirs(sources,names,dirs)
    media={};bodies={}
    for name in sorted(names):
        choices=dirs.get(name,[]);facts=Counter()
        for _,d in choices:
            for p in d.iterdir():
                if p.is_file() and not linked(p) and p.suffix.lower() in ('.c3','.dds'):facts[p.suffix.lower()]+=1
        declared=target['groups'].get(name,[])
        st='ambiguous_original_group' if len(choices)>1 else 'source_present_unbaked' if facts['.c3'] else 'source_group_missing'
        # DDS-only candidates (names, but also any actual group whose C3 is
        # missing) remain an explicit separate diagnostic.
        if not choices:
            if texture_only.get(name):st='source_texture_only_no_c3'
        row={'state':st,'source_c3':facts['.c3'],'source_local_dds':facts['.dds'],'expected_files':sorted(declared),'target_group_directories':sorted({str(PurePosixPath(q).parent) for q in declared})}
        if name in audit['binding_unresolved']:row['binding_state']='unresolved_original_parent_paths';row['binding_reason']=audit['binding_unresolved'][name]
        if prepared is not None and name in prepared:
            g=prepared[name]
            row['baker_state']=g.get('status','unreported')
            row['inferred_materials']=bool(g.get('extra',{}).get('inferMaterialLayers',0))
            if 'extra' in g:
                row['material_receipt']={k:v for k,v in g['extra'].items() if k in ('missingMaterialLayers','exactMaterialLayers','inferMaterialLayers','unsupportedLayers','sourceLayers','renderableLayers')}
        media[name]=row
    for sid,p in audit['skills'].items():
        if not p['matched_grades']:continue
        for species,look in p['species'].items():
            required=['1.c3','1.dds','100.c3','110.c3','120.c3','320.c3','330.c3','401.c3']
            motion=f"{p['source_motion']}.c3"
            if motion not in required:required.append(motion)
            found=[];missing=[]
            for leaf in required:
                path=exact_path(root,f'c3/monster/{look}/{leaf}')
                (found if path is not None and path.is_file() else missing).append(leaf)
            bodies[species]={'skill':sid,'look':look,'required_cast_action':p['source_motion'],'present_files_not_decoded':found,'missing_files':missing,'target_listed_cast_action':motion in target['bodies'].get(look,[]) if target['status']=='historical_target_not_current_files' else None,'target_missing_default_binding_files':[k for k in required if k not in target['bodies'].get(look,[])] if target['status']=='historical_target_not_current_files' else None,'state':'candidates_present_not_decoded' if not missing else 'source_files_missing'}
    return {**audit,'inventory_only':True,'source_target_manifest':target['status'],'media':media,'body_candidates':bodies,'camera_candidates':camera_preflight(root,audit)}


def prepared_proofs(audit,groups,verified,sources,strict,staging):
    """Only real root source groups and their actual freshly verified atlas
    bytes authorize a direct runtime presentation. Extras remain diagnostic."""
    out={}
    for key in audit['required_groups']:
        g=groups.get(key,{});row={'status':g.get('status','source_group_missing'),'source_bound':False}
        proof=verified.get(key)
        if key in audit.get('binding_unresolved',{}):
            row['binding_reason']=audit['binding_unresolved'][key];out[key]=row;continue
        if proof and g.get('src'):
            si,folder,files=proof
            row.update(source_scope='root' if si==0 else 'extra_fx',source_group_path=folder.relative_to(sources[si]).as_posix(),source_files=files)
            if si==0 and strict and g.get('status') in ('ready','partial') and not g.get('extra',{}).get('inferMaterialLayers') and any(x[0].lower().endswith('.c3') for x in files):
                row.update(atlas_sha256=filehash(staging/g['src']),source_bound=True)
        out[key]=row
    return out

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--root',type=Path,required=True);p.add_argument('--extra-fx',type=Path);p.add_argument('--skills',nargs='+')
    args=p.parse_args();root=args.root.resolve()
    print(json.dumps(preflight(root,audit_or_empty(root,args.skills),args.extra_fx),ensure_ascii=False,indent=2))

if __name__=='__main__':main()
