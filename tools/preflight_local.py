#!/usr/bin/env python3
"""Read-only diagnostic for loose user-supplied KX resources. No conversion, network or original executable."""
import argparse, functools, json, os, re, stat, struct, sys
from pathlib import Path
import plain_config
TABLES={'MagicType.tsv':['idType','uLevel','strIntoneEffect','strAtkEffect','strHitEffect'],'ItemType.tsv':['uID','szName'],'SkillStatus.tsv':['dwSkillID','strStatusName']}
DEFAULT_MAPS=('bamboo','southgate','hou-pk01','5topure05-01')
DOMAINS=('map','ani','data','c3','ini','sound','music')
ID=re.compile('[A-Za-z0-9_-]{1,80}')
CAP=32<<20
def islink(p):
    try:
        s=p.lstat()
        return stat.S_ISLNK(s.st_mode) or bool(getattr(s,'st_file_attributes',0)&(0x400|0x1000|0x40000|0x400000))
    except OSError:return False
class Reader:
    def __init__(self,path):
        self.root=Path(os.path.abspath(os.path.expanduser(path))); self.dups=set(); self.denied=set(); self.errors=set()
    @functools.lru_cache(1024)
    def entries(self,p):
        if p is None or not p.is_dir() or islink(p):return {}
        names={}
        try:
            with os.scandir(p) as ds:
                for idx,ent in enumerate(ds):
                    if idx>=90000:
                        self.errors.add('directory_limit');return {}
                    k=ent.name.casefold()
                    if k in names:self.dups.add(str((p/ent.name).relative_to(self.root)));names[k]=None
                    else:names[k]=ent.name
        except OSError:self.errors.add('directory_unreadable');return {}
        return names
    @functools.lru_cache(8192)
    def path(self,rel):
        parts=rel.replace('\\','/').split('/')
        if len(parts)>18 or any(not c or c in {'.','..'} or ':' in c for c in parts):return None
        if len(parts)>1 and parts[0].casefold()=='ini' and '.' in parts[-1]:
            try:return plain_config.choose(self.root,'/'.join(parts))
            except (ValueError,OSError) as exc:
                self.errors.add('config_path_refused');self.denied.add(rel);return None
        now=self.root
        for s in parts:
            n=self.entries(now).get(s.casefold())
            if n is None:return None
            now=now/n
            if islink(now):
                self.denied.add(str(now.relative_to(self.root)));return None
        return now
    def read(self,rel,cap,header=False):
        p=self.path(rel)
        if p is None or not p.is_file():return b''
        try:
            if not header and p.stat().st_size>cap:return b''
            with p.open('rb') as f:return f.read(cap)
        except OSError:self.errors.add('file_unreadable');return b''
def cstr(b):return b.split(b'\x00',1)[0].decode('ascii','replace').replace('\\','/').lower()
def header(r,rel):
    b=r.read(rel,160,True);ext=rel.casefold().rsplit('.',1)[-1]
    if ext=='dds':return len(b)>=128 and b[:8]==b'DDS |\0\0\0' and all(0<x<=8192 for x in struct.unpack_from('<II',b,12))
    if ext=='png':return b.startswith(b'\x89PNG\r\n\x1a\n')
    if ext in ('jpeg','jpg'):return b.startswith(b'\xff\xd8\xff')
    if ext=='c3':return len(b)>=24 and b.startswith(b'MAXFILE C3 ')
    if ext=='wav':return len(b)>=12 and b[:4]==b'RIFF' and b[8:12]==b'WAVE'
    if ext=='ogg':return b.startswith(b'OggS\0')
    return False
def safe_ref(v,prefix):
    v=v.replace('\\','/').strip().lower()
    return v if v.startswith(prefix) and len(v)<360 and all(x not in ('','.','..') and ':' not in x for x in v.split('/')) else ''
def checkmap(r,id_):
    report={'map':id_,'grade':'dmap_missing_or_unsupported','layers':[],'errors':[]}
    rel='map/map/'+id_+'.dmap';f=r.path(rel);p=r.read(rel,276,True)
    if len(p)!=276 or int.from_bytes(p[:4],'little')!=1005:return report
    w,h=struct.unpack_from('<II',p,268); end=276+(w*6+4)*h; size=f.stat().st_size
    if not (0<w<=8192 and 0<h<=8192 and w*h<=4000000 and end+8<=size<=256<<20):return report
    pri=safe_ref(cstr(p[8:268]),'map/puzzle/');report.update(grid=[w,h],grade='layout_incomplete')
    tail_complete=size-end<=8<<20
    with f.open('rb') as fd:fd.seek(end);tail=fd.read(8<<20)
    refs=[pri]+sorted({safe_ref(cstr(m.group(0)),'map/puzzle/') for m in re.finditer(br'map[\\/]puzzle[\\/][A-Za-z0-9_./\\-]{1,210}\.pul(?=\x00)',tail,re.I)}-{pri,''})
    if not tail_complete:report['errors'].append('tail_scan_limit')
    if len(refs)>40:report['errors'].append('layer_limit')
    for rel in refs[:40]:
        item={'pul':rel,'ani':'','tile_records':0,'with_image_header':0,'missing_examples':[]}
        report['layers'].append(item);b=r.read(rel,CAP) if rel else b''
        if len(b)<272 or not b[:8].startswith(b'PUZZLE'):
            report['errors'].append('pul_missing_or_unsupported');continue
        x,y=struct.unpack_from('<II',b,264)
        if not (0<x<=16384 and 0<y<=16384 and x*y<=8000000 and 272+2*x*y<=len(b)):
            report['errors'].append('pul_layout_unsupported');continue
        an=safe_ref(cstr(b[8:264]),'ani/');item['ani']=an
        a=r.read(an,CAP) if an else b''; table={};k=None
        if not a:report['errors'].append('ani_missing_or_unreadable')
        for line in a.splitlines():
            l=line.strip().lower()
            if l.startswith(b'['):
                n=re.fullmatch(rb'\[puzzle(\d{1,5})\]',l);k=int(n[1]) if n else None
            elif k is not None and l.startswith(b'frame0='):
                table[k]=safe_ref(cstr(l[7:]),'data/')
        hits={}
        for (i,) in struct.iter_unpack('<H',memoryview(b)[272:272+2*x*y]):
            if i!=65535:hits[i]=hits.get(i,0)+1
        for i,n in hits.items():
            name=table.get(i,'');item['tile_records']+=n
            if name and header(r,name):item['with_image_header']+=n
            elif len(item['missing_examples'])<4:item['missing_examples'].append(name or ('Puzzle'+str(i)+':Frame0'))
    layers=report['layers']
    if not report['errors'] and any(t['tile_records'] for t in layers):
        report['grade']='tile_headers_present' if all(t['tile_records']==t['with_image_header'] for t in layers) else 'tile_images_incomplete'
    return report
def istab(r,path,cols):
    line=r.read(path,16384,True).split(b'\n',1)[0]
    if not line:return 'missing_or_unreadable'
    try: hdr=line.decode('utf-8-sig').rstrip('\r').split('\t')
    except UnicodeDecodeError:return 'unsupported_header'
    return 'header_present' if set(cols)<=set(hdr) else 'unsupported_header'
def pieces(id_):
    if id_ in ('0001','0003'):
        f=id_=='0001'; arm='001' if f else '003'
        parts=['c3/body/100'+('1' if f else '3')+'000100','c3/head/'+arm+('117100' if f else '117000'),'c3/hair/'+arm+'119000','c3/weapon/420000'];motion='c3/'+id_+'/420/'
    else:motion='c3/monster/'+id_+'/';parts=[motion+'1']
    return [p+s for p in parts for s in ('.c3','.dds')]+[motion+k+'.c3' for k in ['100','110','120','401','320','330','520']]
def local_disk(root):
    if os.name!='nt':return True
    import ctypes
    return not str(root).startswith('\\\\') and ctypes.windll.kernel32.GetDriveTypeW(str(root.anchor))!=4

def root_hint(r,top,domains):
    if r.root.name.casefold() in DOMAINS and len(domains)<2:
        return 'inside_resource_subfolder',['你选的是资源根里面的 '+r.root.name+'，请退回能同时看见 map、ani、c3、data、ini 的上一层。']
    # A launcher/wrapper can itself have a top-level data/ holding only logs.
    # Do not let that one name mask an otherwise complete Client below it.
    # A usable map or other concrete primary branch takes precedence over children.
    if len(domains)>=2 or any(r.path(n) is not None for n in ('map/map','ani/Control.Ani','c3/3dbattle','ini/sdb_tsv','data/map/puzzle')):return None
    # Look only for the familiar names or a single wrapper directly under the selected folder.
    # Never traverse an arbitrary collection of siblings, or infer a root from one map/cache directory.
    names=[r.root.name,'input','Client','KXClient','开心OL','开心OL_DEMO资源包']
    if len(top)<=12:
        names.extend(n for n in top.values() if n and not n.startswith('.'))
    hits=[]
    for n in dict.fromkeys(names):
        p=r.path(n)
        if not p or not p.is_dir():continue
        e=r.entries(p)
        if sum(not islink(p/e[k]) and (p/e[k]).is_dir() for k in ('ani','c3','map','ini','data') if e.get(k))>=2:hits.append(p.name)
    if hits:return 'parent_of_loose_root',['选下一级：'+'、'.join(dict.fromkeys(hits))+'。目录名可以是中文或带空格。']
    return None

def effect_cache(path):
    out={'state':'not_checked','declared_groups':0,'groups_with_atlas':0,'atlas_headers_present':0}
    if not path:return out
    r=Reader(path)
    if not local_disk(r.root) or r.root.parent==r.root or any(islink(p) for p in [r.root,*r.root.parents]):
        return dict(out,state='location_unavailable')
    if not r.root.is_dir() or not r.path('effects.json'):return dict(out,state='missing')
    data=r.read('effects.json',32<<20)
    try:m=json.loads(data)
    except (ValueError, UnicodeError, RecursionError):return dict(out,state='manifest_invalid')
    if not isinstance(m,dict) or m.get('version')!=1 or not isinstance(m.get('groups'),dict) or len(m['groups'])>10000 or not isinstance(m.get('routes'),dict) or not m['routes']:
        return dict(out,state='manifest_invalid')
    out['declared_groups']=len(m['groups'])
    for obj in m['groups'].values():
        if not isinstance(obj,dict):return dict(out,state='manifest_invalid')
        src=obj.get('src')
        if src is None:continue
        out['groups_with_atlas']+=1
        if not isinstance(src,str) or not re.fullmatch(r'atlases/[A-Za-z0-9_.-]{1,200}\.webp',src) or '..' in src:continue
        d=r.read(src,16,True)
        if len(d)>=16 and d[:4]==b'RIFF' and d[8:12]==b'WEBP':out['atlas_headers_present']+=1
    good=out['atlas_headers_present'];n=out['groups_with_atlas']
    out['state']='declared_atlas_headers_present' if n and good==n else 'atlas_incomplete' if n else 'no_renderable_groups'
    return out

def city_scene(r):
    result={'logic_map':1000,'map':None,'map_grade':'mapping_unavailable'}
    entries=[]
    section=''
    for line in r.read('ini/GameMap.dat',16<<20).splitlines():
        raw=line.strip().decode('ascii','replace')
        if raw.startswith('['):section=raw.lower()
        elif section=='[1000]' and raw.lower().startswith('file='):
            m=re.fullmatch(r'map/map/([a-z0-9_-]{1,80})\.dmap',raw[5:].strip().replace(chr(92),'/').lower())
            if m:entries.append(m[1])
    if len(entries)==1:
        result.update(map=entries[0],map_grade=checkmap(r,entries[0])['grade'])
    return result

def player_report(out,cache):
    sc=out.get('source_checks',{});steps=[{'feature':'原创练习场','state':'与外部素材无关','action':'没有素材也可开练习场；练习不发普通胜场奖励。'}]
    if sc:
        worlds=sc['tested_worlds'];full=[w['map'] for w in worlds if w['grade']=='tile_headers_present'];part=[w['map'] for w in worlds if w['grade']=='tile_images_incomplete']
        field=('优先试 '+('5topure05-01（洞窟）' if '5topure05-01' in full else full[0])+'，该图非空格引用的图块文件头齐全。') if full else '先检查 tested_worlds 中缺少的地形、拼图或贴图。'
        steps.append({'feature':'原图探索','state':'有图可试' if full else '缺页／未核实','action':field+(' 缺页：'+'、'.join(part)+'。' if part else '')+' 不保证装饰或NPC完整。'})
        city=sc['city_scene'];g=city['map_grade'];name=city['map'] or '未定位'
        steps.append({'feature':'仙隐城','state':'地形素材可另验' if g=='tile_headers_present' else '不能确认完整城市','action':('本机地图 1000 → '+name+'。')+('地形头齐全也不等于商店/NPC已接。' if g=='tile_headers_present' else '不要把饰品铺快捷入口当作可探索的完整城市。')})
        units=sc['unit_recipe_headers'];n=sum(not v['missing_or_invalid'] for v in units.values())
        steps.append({'feature':'两角色、两幻兽、两敌人','state':str(n)+'/6 套源文件头齐','action':'人物从本机原模型和动作直接读，不用先做角色缓存；缺项见 unit_recipe_headers。'})
        arena=all(sc['arena_6000_source_headers'].values())
        steps.append({'feature':'普通斗法','state':'战场源文件头齐' if arena else '战场源文件不齐','action':'原图探索 → 进入斗法；战场地形、角色、技能画面分别核对，缺特效缓存不等于无法打。'})
    st=cache['state'];n=cache['groups_with_atlas'];h=cache['atlas_headers_present']
    action='命令加 --fx-cache "本机缓存目录"；没有缓存时运行 Prepare-Local.cmd "已展开根"。'
    if st=='declared_atlas_headers_present':action=f'有图集的组 {n} 个，文件头匹配 {h} 个。没有图集的源组不算；不同版本缓存不确保匹配。'
    elif st!='not_checked':action='没有发现完整可用的技能图集清单。指定正确缓存或运行 Prepare-Local.cmd "已展开根" 重建；不影响原创练习。'
    states={'not_checked':'未检查缓存','missing':'缓存未找到','location_unavailable':'缓存不是可读的本机普通目录','manifest_invalid':'图集清单无效','no_renderable_groups':'清单没有可播放组','atlas_incomplete':'有图集缺少或文件头损坏','declared_atlas_headers_present':'有图集的组已核对文件头'}
    steps.append({'feature':'技能特效','state':states[st],'action':action})
    return steps
def _examine_root(path,ids):
    r=Reader(path);out={'schema':'kx.local.preflight/1','read_only':True,'source_class':'','map_reference_scope':'DMAP1005 / base + discovered tail PUL / ANI Frame0 / image headers only. Not GPU, props, passability, or gameplay proof.','source_checks':{},'next':[],'exit_code':2}
    root=r.root
    if os.name=='nt':
        import ctypes
        if str(root).startswith('\\\\') or ctypes.windll.kernel32.GetDriveTypeW(str(root.anchor))==4:
            out.update(source_class='network_location_not_checked',next=['请改选本机磁盘。']);return out
    if not root.is_dir() or root.parent==root or any(islink(p) for p in [root,*root.parents]):
        out['source_class']='not_usable_directory';out['next']=['选择含 map、ani、c3、data、ini 的资源文件夹本身，不是 EXE、压缩包、盘符或链接。若是网盘云文件，请先自行离线保存至本机普通文件夹。'];return out
    top=r.entries(root)
    domains=[d for d in DOMAINS if (p:=r.path(d)) and p.is_dir()]
    if 'ini' not in domains and (p:=r.path(plain_config.OVERLAY)) and p.is_dir():domains.append('ini')
    packed={s:sum(1 for n in top if n.endswith(s)) for s in ('.wdf','.wdb','.dnp','.pak','.zip','.7z','.exe')};packed={k:v for k,v in packed.items() if v}
    out.update(domains=domains,top_name_markers=packed)
    hint=root_hint(r,top,domains)
    if hint:
        out['source_class'],out['next']=hint;return out
    if not domains:
        out['source_class']='installed_or_archived_layout' if packed else 'empty_or_wrong_root'
        out['next']= ['这里只看到封装文件或程序，未发现可读资源目录。选另一份已合法展开的明文资源根；本工具不运行、打开或转换封装。'] if packed else ['检查是否选中已展开素材那一层；本工具不扫描整块磁盘。']
        return out
    tabs={t:istab(r,'ini/sdb_tsv/'+t,c) for t,c in TABLES.items()}
    alt=istab(r,'ini_明文/sdb_tsv/MagicType.tsv',TABLES['MagicType.tsv'])
    available=[n for n in r.entries(r.path('map/map')) if n.endswith('.dmap')]
    work=[checkmap(r,id_) for id_ in ids]
    units={}
    for id_ in ('0001','0003','101','146','469','470'):
        wanted=pieces(id_);missing=[rel for rel in wanted if not header(r,rel)]
        units[id_]={'required_files':len(wanted),'valid_headers':len(wanted)-len(missing),'missing_or_invalid':missing,'rig_or_animation_tested':False}
    arena_paths=['c3/3dbattle/6000/'+i+s for i in ('1','2') for s in ('.c3','.dds')]
    arena={k:header(r,k) for k in arena_paths}
    aud={}
    for d in ('music','sound'):
        names=[n for n in r.entries(r.path(d)) if n.endswith(('.wav','.ogg'))]
        aud[d]={'named':len(names),'recognized_headers_first_64':sum(header(r,d+'/'+n) for n in sorted(names)[:64]),'sample_limit':64,'playback_tested':False}
    fxp=r.path('c3/effect');fxds=[n for n in r.entries(fxp) if (p:=r.path('c3/effect/'+n)) and p.is_dir()]
    out['source_checks']={'tables':tabs,'alternate_magic_table':alt,'loose_dmap_filenames':len(available),'tested_worlds':work,'unit_recipe_headers':units,'arena_6000_source_headers':arena,'audio':aud,'fx_source_groups_top_dirs':len(fxds),'city_scene':city_scene(r),'fx_cache_baked':None,'workbook_imported':None}
    selected={t:(p.relative_to(root).as_posix() if (p:=r.path('ini/sdb_tsv/'+t)) is not None else None) for t in TABLES}
    out['source_checks']['table_files']=selected
    if any(v and v.split('/')[0].casefold()==plain_config.OVERLAY for v in selected.values()):out['next'].append('使用已有 ini_明文 中对应的本机配置；未提供的文件仍从 ini 读取，不用覆盖或复制。')
    if not all(v=='header_present' for v in tabs.values()):out['next'].append('缺失或不兼容的外部表见 tables；没有 ini/sdb_tsv/MagicType.tsv 不能新烘技能缓存。')
    if not all(m['grade']=='tile_headers_present' for m in work):out['next'].append('地图缺项见 tested_worlds。若仅竹林缺图，可在 Prepare-Local.cmd 第二个参数给同版本的竹林补充资源；此诊断只统计主根。')
    if any(v['missing_or_invalid'] for v in units.values()):out['next'].append('角色/幻兽外观和动作不足：见 unit_recipe_headers；文件存在也不代表蒙皮相容。')
    if not all(arena.values()):out['next'].append('原战斗底图 6000 两个组件的模型或贴图缺失，详见 arena_6000_source_headers。')
    if not fxds or not all(v['recognized_headers_first_64'] for v in aud.values()):out['next'].append('音效或特效源目录有缺项；目录或文件头存在也不等于对应技能有素材。')
    out['next'].append('有明文资源可在 EXE 中选该主根；需生成技能缓存时运行 Prepare-Local.cmd "你的资源根"。可选宝典 XLSX/CSV 单独传 --codex。')
    out['warnings']={'case_conflicts':sorted(r.dups)[:12],'links_skipped':sorted(r.denied)[:12],'unreadable_or_limit':sorted(r.errors)}
    loose=bool(available or any(s=='header_present' for s in tabs.values()) or any(v['valid_headers'] for v in units.values()) or any(v['recognized_headers_first_64'] for v in aud.values()))
    enough=all(m['grade']=='tile_headers_present' for m in work) and all(v=='header_present' for v in tabs.values()) and all(not v['missing_or_invalid'] for v in units.values()) and all(v['recognized_headers_first_64'] for v in aud.values()) and bool(fxds) and all(arena.values()) and not any(out['warnings'].values())
    out['source_class']='loose_marker_checks_passed' if enough else 'partial_loose_root' if loose else 'no_supported_loose_inputs'
    if not loose:out['next']=['检测到一些目录，但没有发现受支持的明文样本：改选已展开目录，或无外部资源启动原创练习场。']
    out['exit_code']=0 if enough else 1 if loose else 2
    return out
def examine(path,ids,cache=None):
    out=_examine_root(path,ids)
    cached=effect_cache(cache);out['fx_cache']=cached;out['player_start']=player_report(out,cached)
    return out
def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('--root',required=True);a.add_argument('--map',action='append',help='specific map ID; repeat for additional maps; default: four known sample IDs');a.add_argument('--fx-cache',help='只读核对选定的本地技能图集缓存；不指定表示未检查，不等于没有缓存');a.add_argument('--json',action='store_true');x=a.parse_args()
    ms=list(dict.fromkeys(x.map or DEFAULT_MAPS))
    if not 1<=len(ms)<=16 or not all(ID.fullmatch(i) for i in ms):a.error('expected 1 to 16 simple map IDs')
    try:out=examine(x.root,ms,x.fx_cache)
    except (OSError,ValueError) as e:out={'source_class':'read_failed','read_only':True,'next':['检查本机权限或文件是否正被更换：'+type(e).__name__],'exit_code':2}
    if x.json:print(json.dumps(out,ensure_ascii=True))
    else:
        print(out['source_class'])
        for m in out.get('source_checks',{}).get('tested_worlds',[]):
            print(m['map'],m['grade'],sum(t['with_image_header'] for t in m['layers']),'/',sum(t['tile_records'] for t in m['layers']))
        for f in out.get('player_start',[]):print(f["feature"]+"："+f["state"]+"。"+f["action"])
        for s in out['next']:print(s)
    return out['exit_code']
if __name__=='__main__':sys.exit(main())
