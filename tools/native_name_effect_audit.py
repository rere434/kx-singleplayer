"""Read/optionally prepare PRIVATE original strNameEffect candidates.
Not a playable phase, original screen position, trigger or actual animation claim.
DDS-only groups are texture previews, never reconstructed geometry or floating text.
"""
import argparse,csv,gzip,json,os,re,shutil,subprocess,tempfile
from pathlib import Path
from collections import Counter,defaultdict
from plain_config import choose
from fx_group_cache import (Cache,atomic_json,atomic_copy,canonical,filehash,
    guard,is_atlas,linked,path_guard,source_record)
from native_action_attachment_audit import find
from audit_school_visual import route,G,S,A

GROUP=re.compile(r'[A-Za-z0-9_-]{1,96}\Z')
KEY=re.compile(r'[0-9]{1,10}:[1-9][0-9]?\Z')
SHA=re.compile(r'[0-9a-f]{64}\Z')
SEL_SCHEMA='kx.fx-admitted-selection/1'
SCHEMA='kx.name-effect-candidates/1'
TEXTURE_LIMIT=2048

def name_hash(raw):
    if not isinstance(raw,str) or len(raw)>8192:raise ValueError('invalid original strNameEffect')
    return canonical({'field':'strNameEffect','raw':raw})

def read_selected(root,selected):
    """Exact grade selected source rows only, with independently frozen name field proof."""
    table=choose(root,'ini/sdb_tsv/MagicType.tsv')
    if table is None:raise ValueError('missing actual prepared MagicType.tsv')
    before=filehash(table,16<<20);rows={};seen=set();dups=set()
    with table.open(encoding='utf-8-sig',newline='') as f:
        head=f.readline().rstrip('\r\n').split('\t')
        wanted=['idType','uLevel','strNameEffect',*G,*S,*A]
        if any(head.count(k)!=1 for k in wanted):raise ValueError('missing or duplicate MagicType name or original route column')
        for line in f:
            if len(line)>32768:raise ValueError('oversized source MagicType row')
            values=line.rstrip('\r\n').split('\t')
            if len(values)!=len(head):continue
            v=dict(zip(head,values));k=v['idType']+':'+v['uLevel']
            if k not in selected:continue
            if k in seen:rows.pop(k,None);dups.add(k);continue
            seen.add(k);raw=v['strNameEffect']
            try:nh=name_hash(raw)
            except ValueError:nh=''
            rows[k]={'route_sha256':canonical(route(v)),'raw':raw,'name_sha256':nh}
    if filehash(table,16<<20)!=before:raise ValueError('original MagicType changed during read')
    return rows,{'actual_path':table.relative_to(root).as_posix(),'sha256':before,'duplicate_selected_keys':sorted(dups)}

def selection_file(path):
    if not path.is_file() or linked(path) or path.stat().st_size>4<<20:raise ValueError('invalid frozen admitted selection')
    sel=json.loads(path.read_text(encoding='utf-8'));rows=sel.get('rows')
    if sel.get('schema')!=SEL_SCHEMA or not isinstance(rows,dict) or not 1<=len(rows)<=12000:raise ValueError('invalid admitted source-selection schema')
    for key,r in rows.items():
        if not KEY.fullmatch(key) or not isinstance(r,dict) or type(r.get('passive'))!=bool or not SHA.fullmatch(str(r.get('source_route_sha256',''))):raise ValueError('invalid admitted source selection row')
        if 'source_name_effect_sha256' in r and not SHA.fullmatch(str(r['source_name_effect_sha256'])):raise ValueError('invalid admitted name-field proof')
    return sel

def enrich_selection(root,sel):
    """Maintainer upgrade only when every prior actual ordinary route signature matches.
    Normal user material prepare never calls this or accepts a changed source proof.
    """
    raw,meta=read_selected(root,sel['rows'])
    for k,r in sel['rows'].items():
        v=raw.get(k,{})
        if v.get('route_sha256')!=r['source_route_sha256'] or not v.get('name_sha256'):raise ValueError('cannot establish original name field proof '+k)
        r['source_name_effect_sha256']=v['name_sha256']
    return sel,meta

def scan_groups(sources,groups):
    index=defaultdict(list);n=0
    for i,source in enumerate(sources):
        path_guard(source)
        for base,dirs,files in os.walk(source,followlinks=False):
            p=Path(base);seen=set()
            for leaf in dirs+files:
                n+=1;key=leaf.casefold()
                if n>1_000_000:raise ValueError('name-effect directory scan budget exceeded')
                if key in seen or linked(p/leaf):raise ValueError('linked or ambiguous original source art '+str(p/leaf))
                seen.add(key)
            if p.name.casefold() in groups and any(Path(leaf).suffix.casefold() in ('.c3','.dds') for leaf in files):index[p.name.casefold()].append((i,p))
    return index

def target_counts(root,groups):
    p=find(root,['_manifest','manifest_full.tsv.gz'])
    if p is None:return {}
    if not p.is_file() or p.stat().st_size>32<<20:raise ValueError('invalid optional target manifest')
    out=defaultdict(Counter);seen=set();total=0
    with gzip.open(p,'rt',encoding='utf-8-sig',newline='') as f:
        head=f.readline(8193)
        if len(head)>8192:raise ValueError('oversized target manifest header')
        header=head.rstrip('\r\n').split('\t')
        if header.count('path')!=1:raise ValueError('target manifest path column missing')
        idx=header.index('path')
        while line:=f.readline(8193):
            total+=len(line)
            if len(line)>8192 or total>100<<20:raise ValueError('oversized target manifest')
            bits=line.rstrip('\r\n').split('\t')
            if len(bits)<=idx:continue
            path=bits[idx].replace('\\','/').casefold();parts=path.split('/')
            if len(parts)<4 or parts[:2]!=['c3','effect'] or parts[-2] not in groups or any(q in ('','.','..') or ':' in q for q in parts):continue
            ext=Path(parts[-1]).suffix
            if ext in ('.c3','.dds') and path not in seen:seen.add(path);out[parts[-2]][ext[1:]]+=1
    return {k:{'c3':v.get('c3',0),'dds':v.get('dds',0)} for k,v in out.items()}

def audit(root,sel,extra=None):
    root=Path(root).absolute();path_guard(root);selected=sel['rows']
    raw,meta=read_selected(root,selected);rows={};by_group=defaultdict(list);counts=Counter()
    for key,r in selected.items():
        if r['passive']:counts['passive_excluded']+=1;continue
        v=raw.get(key,{})
        if v.get('route_sha256')!=r['source_route_sha256']:status='changed_or_missing_original_route'
        elif not r.get('source_name_effect_sha256'):status='independent_name_proof_not_available'
        elif not v.get('name_sha256') or v['name_sha256']!=r['source_name_effect_sha256']:status='changed_invalid_or_missing_name_field'
        elif v['raw'].casefold() in ('','0','null'):status='original_name_field_null'
        elif not GROUP.fullmatch(v['raw']):status='unsafe_original_name_group_ref'
        else:status='exact_name_effect_reference';by_group[v['raw'].casefold()].append(key)
        item={'status':status,'raw_name':v.get('raw'),'source_name_effect_sha256':v.get('name_sha256'),'runtime_playback':'not_enabled'}
        rows[key]=item;counts[status]+=1
    sources=[];main=find(root,['c3','effect'])
    if main is not None:sources.append(main)
    if extra is not None:
        extra=Path(extra).absolute();path_guard(extra)
        if not extra.is_dir():raise ValueError('extra-fx source directory missing')
        sources.append(extra)
    found=scan_groups(sources,set(by_group));target=target_counts(root,set(by_group));groups={}
    for name in sorted(by_group):
        opts=sorted(found.get(name,[]));first=[] if not opts else [v for v in opts if v[0]==opts[0][0]]
        entries=[]
        for i,p in opts:
            files=source_record(sources[i],p)
            entries.append({'scope':i,'directory':p.relative_to(sources[i]).as_posix(),'files':files,'c3':sum(x[0].lower().endswith('.c3') for x in files),'dds':sum(x[0].lower().endswith('.dds') for x in files)})
        primary=entries[0] if len(first)==1 else None
        status='source_group_missing' if not opts else 'source_group_ambiguous' if len(first)>1 else 'native_c3_candidate' if primary['c3'] else 'native_dds_texture_only'
        groups[name]={'exact_selected_ranks':sorted(by_group[name]),'status':status,'physical_candidates':entries,'target_manifest_counts':target.get(name),'runtime_playback':'not_enabled'}
    summary={'active_admitted_ranks':sum(not r['passive'] for r in selected.values()),'rank_results':dict(sorted(counts.items())),'groups':len(groups),'group_status':dict(Counter(v['status'] for v in groups.values())),'target_groups':len(target),'target_c3':sum(v['c3'] for v in target.values()),'target_dds':sum(v['dds'] for v in target.values()),'target_dds_only_groups':sum(not v['c3'] and v['dds']>0 for v in target.values())}
    return {'schema':SCHEMA,'source':meta,'admission_commit':sel.get('verified_commit'),'rows':rows,'groups':groups,'summary':summary,'runtime_playback':'not_enabled','trigger_position_timing':'unverified'},sources,found

def texture_preview(cache,p,source_digest,policy,stage):
    # Entire original DDS file is decoded, never painted onto new geometry or
    # called a timed animation. The source digest, output digest and backend
    # are recorded; a changed/missing DDS cannot reappear from stale work.
    from PIL import Image
    sig=canonical({'kind':'name_dds_preview','source_sha256':source_digest,'policy':policy})
    records=cache/'texture_records';outputs=cache/'name-textures'
    for q in (records,outputs):path_guard(q);q.mkdir(exist_ok=True)
    rec=records/(sig+'.json')
    if rec.is_file() and not linked(rec) and rec.stat().st_size<4096:
        try:
            v=json.loads(rec.read_text(encoding='utf-8'));dg=v['preview_sha256'];ref=v['src']
            if v.get('record_sha256')==canonical({k:x for k,x in v.items() if k!='record_sha256'}) and v.get('status')=='actual_texture_preview_only' and v['signature']==sig and v['source_sha256']==source_digest and type(v.get('width'))==int and 1<=v['width']<=TEXTURE_LIMIT and type(v.get('height'))==int and 1<=v['height']<=TEXTURE_LIMIT and SHA.fullmatch(dg) and ref=='name-textures/'+dg+'.webp' and is_atlas(cache/ref,dg):
                return dict(v,reused=True)
        except (OSError,ValueError,KeyError,TypeError):pass
    try:
        if p.stat().st_size>32<<20:return {'status':'texture_exceeds_preview_limit','source_sha256':source_digest}
        with Image.open(p) as im:
            w,h=im.size
            if im.format!='DDS' or not 1<=w<=TEXTURE_LIMIT or not 1<=h<=TEXTURE_LIMIT:return {'status':'unrecognized_or_oversize_texture','source_sha256':source_digest}
            im.load();raw=im.convert('RGBA')
        out=stage/(sig+'.webp');raw.save(out,format='WEBP',lossless=True)
        dg=filehash(out);dest=outputs/(dg+'.webp');path_guard(dest)
        if not is_atlas(dest,dg):atomic_copy(out,dest)
        if not is_atlas(dest,dg):raise ValueError('texture preview publication failed')
        if filehash(p)!=source_digest:raise ValueError('source DDS changed during preview')
        v={'signature':sig,'source_sha256':source_digest,'preview_sha256':dg,'src':'name-textures/'+dg+'.webp','width':w,'height':h,'status':'actual_texture_preview_only','runtime_playback':'not_enabled'}
        v['record_sha256']=canonical(v);atomic_json(rec,v);return dict(v,reused=False)
    except Exception:return {'status':'unsupported_or_invalid_original_texture','source_sha256':source_digest}

def prepare(root,cache,extra,sel,portable,limit=None):
    from PIL import __version__ as pillow
    import numpy as np
    from fx_baker import c3,bake
    root=Path(root).absolute();cache=Path(cache).absolute();project=Path(__file__).resolve().parents[1]
    for p in [root,project,*([Path(extra).absolute()] if extra else [])]:
        if p==cache or p in cache.parents or cache in p.parents:raise ValueError('name diagnostic cache must be separate from source/project trees')
    path_guard(cache);cache.mkdir(parents=True,exist_ok=True)
    with guard(cache):
        if (cache/'effects.json').exists() or (cache/'formation-effects.json').exists() or (cache/'scene_effects.json').exists():raise ValueError('choose a distinct name-effect cache, not a playable/formation/scene cache')
        marker=cache/'.name-candidate-cache-v1';path_guard(marker)
        if not marker.exists():
            if (cache/'group_records').exists() or (cache/'atlases').exists():raise ValueError('existing unclassified FX cache; choose a new dedicated name-effect folder')
            with marker.open('x') as f:f.write(SCHEMA)
        elif not marker.is_file() or marker.stat().st_size!=len(SCHEMA) or marker.read_text()!=SCHEMA:raise ValueError('ambiguous name-effect cache marker')
        report,sources,dirs=audit(root,sel,extra);initial=report['source']['sha256']
        with tempfile.TemporaryDirectory(prefix='.name-stage-',dir=cache) as sd,tempfile.TemporaryDirectory(prefix='kx-namefx-') as td:
            stage=Path(sd);work=Path(td);backend='numpy'
            if os.name=='posix' and not portable and shutil.which('c++'):
                out=work/'raster.so';subprocess.run(['c++','-O3','-shared','-fPIC',str(Path(bake.__file__).with_name('raster.cpp')),'-o',str(out)],check=True);bake.accel(out);backend='native'
            policy={'strict_materials':True,'numpy':np.__version__,'pillow':pillow}
            gc=Cache(cache,stage,policy,backend);bake.A=stage/'atlases';bake.I=work/'mesh';bake.I.mkdir();bake.Q=work
            for name,g in report['groups'].items():
                if g['status'] not in ('native_c3_candidate','native_dds_texture_only'):continue
                i,d=sorted(dirs[name])[0];current=g['physical_candidates'][0]['files']
                if g['status']=='native_dds_texture_only':
                    text=[]
                    for rel,size,digest in current:
                        if not rel.lower().endswith('.dds'):continue
                        tex=texture_preview(cache,sources[i]/Path(rel),digest,policy,stage);tex['original_path']=rel;text.append(tex)
                    g['texture_previews']=text;continue
                sig,actual=gc.describe(name,i,sources[i],d)
                if actual!=current:raise ValueError('name group changed during audit '+name)
                candidate=gc.reuse(name,sig,actual)
                if candidate is None:
                    if limit is not None and gc.built>=limit:return {'checkpoint_paused':True,'next_group':name,'published':False,'incremental':gc.stats()}
                    try:
                        c3.ROOT=bake.SRC=sources[i];c3.OUT=bake.I;bake.readtex.cache_clear()
                        m=c3.run(name,d);_,candidate=bake.bake(name,strict_materials=True)
                        candidate.update(status='ready' if 'src' in candidate else 'no_renderable_material',source=('root/c3/effect/' if i==0 else 'extra-fx/')+d.relative_to(sources[i]).as_posix(),sourceErrors=m['errors'],sourceUnbound=m['unboundChunks'],source_content_signature=sig)
                        if (m['errors'] or m['unboundChunks'] or candidate.get('missing') or candidate.get('extra',{}).get('sourceShapes') or candidate.get('extra',{}).get('inferMaterialLayers')) and 'src' in candidate:candidate['status']='partial'
                        if source_record(sources[i],d)!=actual:raise ValueError('original name group changed during bake')
                        gc.publish(name,sig,actual,candidate)
                    except Exception as err:candidate={'status':'unsupported_or_bad_data','error':str(err)}
                    finally:
                        for p in (bake.I/(name+'.npz'),bake.I/(name+'.json'),bake.Q/(name+'.png')):
                            if p.is_file():p.unlink()
                if candidate.get('src'):candidate['src']='atlases/'+filehash(stage/candidate['src'])+'.webp'
                g['animation_preview']=candidate;g['animation_preview_is_native_timing_claim']=False
            # Exact source and physical directories must remain the same until commit.
            latest,_,_=audit(root,sel,extra)
            if latest['source']['sha256']!=initial or latest['rows']!=report['rows'] or any(any(latest['groups'].get(name,{}).get(k)!=g[k] for k in ('physical_candidates','target_manifest_counts')) for name,g in report['groups'].items()):raise ValueError('original name media source changed during preparation, retry')
            report['incremental']=gc.stats()
            report['summary']['texture_previews']=sum(q.get('status')=='actual_texture_preview_only' for g in report['groups'].values() for q in g.get('texture_previews',[]))
            report['summary']['c3_preview_groups']=sum('src' in g.get('animation_preview',{}) for g in report['groups'].values())
            atomic_json(cache/'name-effects.json',report)
            return report['summary']

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root',required=True,type=Path);p.add_argument('--extra-fx',type=Path)
    p.add_argument('--selection',type=Path,default=Path(__file__).with_name('fx_admitted_rows.json'))
    p.add_argument('--prepare-cache',type=Path,help='separate, private diagnostic output; never playable effects.json')
    p.add_argument('--portable',action='store_true');p.add_argument('--limit-new-groups',type=int)
    a=p.parse_args()
    try:
        if a.limit_new_groups is not None and (a.limit_new_groups<1 or not a.prepare_cache):raise ValueError('positive group limit requires private prepare')
        sel=selection_file(a.selection)
        if a.prepare_cache:
            result=prepare(a.root,a.prepare_cache,a.extra_fx,sel,a.portable,a.limit_new_groups)
            print(json.dumps(result,ensure_ascii=False));return 3 if result.get('checkpoint_paused') else 0
        report,_,_=audit(a.root,sel,a.extra_fx);print(json.dumps(report,ensure_ascii=False,indent=2));return 0
    except (OSError,ValueError,UnicodeError,KeyError,subprocess.SubprocessError) as e:p.error(str(e))
if __name__=='__main__':raise SystemExit(main())
