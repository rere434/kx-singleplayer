#!/usr/bin/env python3
"""One-shot *offline* preflight and FX preparation. Never installs dependencies."""
from __future__ import annotations
import argparse, collections, hashlib, importlib.util, json, os, stat, subprocess, sys, tempfile
from pathlib import Path, PurePosixPath
sys.dont_write_bytecode = True
import import_assets, plain_config
import preflight_local

HERE=Path(__file__).resolve().parent
PROJECT=HERE.parent

def say(msg,err=False):
    stream=sys.stderr if err else sys.stdout
    try: print(msg,file=stream,flush=True)
    except UnicodeEncodeError: print(str(msg).encode(stream.encoding or 'utf-8','backslashreplace').decode(stream.encoding or 'utf-8'),file=stream,flush=True)

def default_data_dir():
    if os.name=='nt':
        return Path(os.environ.get('APPDATA',str(Path.home()/'AppData/Roaming')))/'KXOfflineRPG'
    if sys.platform=='darwin':
        return Path.home()/'Library/Application Support/KXOfflineRPG'
    return Path(os.environ.get('XDG_DATA_HOME',str(Path.home()/'.local/share')))/'KXOfflineRPG'

def ab(p):return Path(p).expanduser().resolve()
def overlaps(a,b):return a==b or a in b.parents or b in a.parents
def no_source_writes(outputs,inputs):
    for o in outputs:
        if overlaps(PROJECT,o) or any(overlaps(i,o) for i in inputs):
            raise ValueError('缓存、报告、项目、原素材目录必须分开：'+str(o))
def js(path):return json.loads(path.read_text(encoding='utf-8-sig'))
def emit(data):say(json.dumps(data,ensure_ascii=True,separators=(',',':')))
def filehash(path):
    h=hashlib.sha256()
    with path.open('rb') as f:
        for buf in iter(lambda:f.read(1024*1024),b''):h.update(buf)
    return h.hexdigest()
def linkish(p):
    s=p.stat(follow_symlinks=False)
    return stat.S_ISLNK(s.st_mode) or bool(getattr(s,'st_file_attributes',0)&0x400)
def source_branch_safe(parent,part):
    # The raw inputs are data: refuse junctions/symlinks on the branch passed
    # to the baker; it must not follow a user's link into unrelated folders.
    cur=parent
    for component in part.parts:
        cur=cur/component
        if (cur.exists() or cur.is_symlink()) and linkish(cur):raise ValueError('输入分支含链接，停止：'+str(cur))
def supplement_locations(p):
    if p is None:return None,None
    if not p.is_dir():raise ValueError('补充目录不存在：'+str(p))
    # Only normal, well-known layouts, never a broad drive scan.
    holders=[p,p/'开心OL_DEMO资源包',p/'part2'/'开心OL_DEMO资源包',p/'part5'/'开心OL_DEMO资源包']
    maps=[p]+[h/'02_地图_bamboo' for h in holders]
    effects=[h/'c3'/'effect' for h in holders]+[h/'04_技能特效'/'c3'/'effect' for h in holders]
    if p.name.lower()=='effect':effects.insert(0,p)
    m=next((d for d in maps if (d/'tiles/bg/dds').is_dir() or (d/'data/map/puzzle').is_dir()),None)
    x=next((d for d in effects if d.is_dir()),None)
    for item in (m,x):
        if item is not None:source_branch_safe(p,item.relative_to(p))
    if not m and not x:raise ValueError('没有在此补充目录识别到第二份原资源或 02_地图_bamboo / 04_技能特效；可省略补充目录。')
    return m,x

def select_folder():
    try:
        from tkinter import Tk, filedialog
        ui=Tk();ui.withdraw()
        try:result=filedialog.askdirectory(title='选择已展开的开心OL资源根（含 map、c3、ani、data、ini）',mustexist=True)
        finally:ui.destroy()
        return result or ''
    except Exception as e:raise ValueError('不能打开文件夹选择框；请在命令行传入带引号的资源目录。'+str(e))

def recipe_catalog(catalog):
    """Explicit optional/missing state; refuse ambiguous or unstable recipe entries."""
    found={k:None for k in sorted(import_assets.FX_RECIPE_TABLES)}
    buckets={}
    for k,v in catalog['entries'].items():
        key=import_assets.fold(plain_config.logical(k))
        if key in found:buckets.setdefault(key,{}).setdefault(k.split('/')[0].casefold(),[]).append((k,v))
    for name,by_source in buckets.items():
        options=by_source.get(plain_config.OVERLAY,by_source.get('ini',[]))
        if len(options)!=1:raise ValueError('配方表大小写/Unicode有歧义：'+name)
        k,v=options[0];digest=v.get('sha256')
        if v.get('parse') in ('read_error','source_changed'):raise ValueError('配方表读取不稳定：'+k)
        if v.get('bytes')==0:digest=hashlib.sha256(b'').hexdigest()
        if not isinstance(digest,str) or len(digest)!=64:raise ValueError('配方表未取得内容哈希：'+k)
        found[name]=[k,digest,v['bytes']]
    return found

def live_recipes(root):
    """Only the defined plain input recipe tables, no broad tree or per-atlas rehash."""
    found={}
    for rel in sorted(import_assets.FX_RECIPE_TABLES):
        path=plain_config.choose(root,rel)
        if path is None:found[rel]=None;continue
        before=path.stat(follow_symlinks=False)
        if not stat.S_ISREG(before.st_mode):raise ValueError('配方表不是普通文件：'+str(path))
        digest=filehash(path);after=path.stat(follow_symlinks=False)
        if linkish(path) or any(getattr(before,k)!=getattr(after,k) for k in ('st_dev','st_ino','st_size','st_mtime_ns','st_ctime_ns')):
            raise ValueError('配方表读取期间改变：'+str(path))
        found[rel]=[path.relative_to(root).as_posix(),digest,after.st_size]
    return found

def verify_recipes(root,expected):
    if live_recipes(root)!=expected:
        raise ValueError('特效配方在准备期间改变；请重新运行。旧缓存未替换。')

def fingerprint(catalog,extra,skills):
    h=hashlib.sha256(b'kx.prepare/3\0'); h.update(str(catalog['root_id']).encode())
    h.update(json.dumps(recipe_catalog(catalog),sort_keys=True,ensure_ascii=True).encode())
    for src in [HERE/'fx_prepare.py',HERE/'fx_group_cache.py',HERE/'native_effect_lists.py',HERE/'native_status_candidates.py',HERE/'fx_admitted_rows.json',HERE/'plain_config.py',*sorted((HERE/'fx_baker').glob('*.py')),*sorted((HERE/'fx_baker').glob('*.cpp'))]:
        h.update(filehash(src).encode())
    for k,v in sorted(catalog['entries'].items()):
        lower=k.casefold()
        if lower.startswith(('c3/effect/','music/','sound/')):
            if v.get('parse') in ('read_error','source_changed'):raise ValueError('源文件读取不稳定：'+k)
            h.update(json.dumps([k,v.get('sha256'),v.get('bytes')],ensure_ascii=True).encode())
    if extra:
        h.update(str(extra).encode('utf-8'))
        for parent,ds,fs in os.walk(extra,followlinks=False):
            base=Path(parent)
            for n in ds+fs:
                if linkish(base/n):raise ValueError('特效补充源含链接，停止：'+str(base/n))
            for n in sorted(fs):
                f=base/n
                if f.suffix.casefold() in {'.c3','.dds'}:
                    h.update(f.relative_to(extra).as_posix().encode('utf-8'));h.update(filehash(f).encode())
            ds.sort()
    h.update(json.dumps(sorted(skills or [])).encode())
    return h.hexdigest()

def valid_manifest(cache,full_hashes=None):
    m=js(cache/'effects.json')
    if m.get('version')!=1 or not m.get('routes') or not isinstance(m.get('groups'),dict):raise ValueError('effects.json 结构无效')
    atlases={}
    for group in m['groups'].values():
        name=group.get('src')
        if name is None:continue
        p=PurePosixPath(name)
        if len(p.parts)!=2 or p.parts[0]!='atlases' or p.suffix.lower()!='.webp' or any(s in name for s in ('\\','..',':')):raise ValueError('不合法的图集路径')
        a=cache/p
        if linkish(a) or not a.is_file() or a.stat().st_size<=12:raise ValueError('图集缺失：'+name)
        with a.open('rb') as f:
            b=f.read(12)
        if not (b.startswith(b'RIFF') and b[8:12]==b'WEBP'):raise ValueError('图集头损坏：'+name)
        digest=filehash(a)
        if full_hashes is not None and digest!=full_hashes.get(name):raise ValueError('图集校验不符：'+name)
        atlases[name]=digest
    return m,atlases

def bake(root,extra,cache,signature,skills,portable,recipes,incremental=False,admitted_only=False,allow_inferred_materials=False):
    verify_recipes(root,recipes)
    cache.mkdir(parents=True,exist_ok=True)
    marker=cache/'prepare_receipt.json'
    selection=sorted(skills or []) if not admitted_only else ['admitted-verified-source']
    if selection and (cache/'effects.json').is_file():
        try:old=js(marker)
        except (ValueError,OSError):old={}
        if not old.get('selection') and old.get('signature')!=signature:
            raise ValueError('该目录已有全量或未标识的缓存；单招测试请另建空目录，未替换原 effects.json。')
    reusable=None
    if marker.is_file():
        try:
            old=js(marker)
            if old['signature']==signature and old['manifest_sha256']==filehash(cache/'effects.json'):
                m,a=valid_manifest(cache,old['atlases'])
                if a:reusable=m
        except (TypeError,KeyError,ValueError,OSError):pass
    if reusable is not None and not incremental:
        verify_recipes(root,recipes)
        return 'reused_verified',reusable
    # NumPy/Pillow are for generating new atlases, not for playing an existing cache.
    missing=[pkg for mod,pkg in [('numpy','numpy'),('PIL','Pillow')] if importlib.util.find_spec(mod) is None]
    if missing:raise ImportError('缺少 '+', '.join(missing)+'；可自行运行 py -3 -m pip install numpy Pillow。工具不会安装，也不会联网。')
    from fx_group_cache import guard
    with guard(cache):
        with tempfile.TemporaryDirectory(prefix='.kx-stage-',dir=cache) as d:
            stage=Path(d)
            cmd=[sys.executable,'-B',str(HERE/'fx_prepare.py'),'--root',str(root),'--cache',str(stage)]
            if extra:cmd.extend(['--extra-fx',str(extra)])
            if skills:cmd.extend(['--skills',*skills])
            if incremental:cmd.extend(['--resume-root',str(cache)])
            if admitted_only:cmd.append('--admitted-only')
            if allow_inferred_materials:cmd.append('--allow-inferred-materials')
            if portable or os.name=='nt':cmd.append('--portable')
            # No shell; source files are never executed.
            result=subprocess.run(cmd,check=False)
            if result.returncode:raise ValueError('特效预处理退出码 '+str(result.returncode)+'；原缓存未替换')
            m,a=valid_manifest(stage)
            if not a:
                # A complete incremental audit can legitimately find none. A
                # previous ready cache must NOT keep advertising assets now absent.
                # Old legacy fake-child / unknown formats remain fail closed.
                if not incremental or not isinstance(m.get('incremental'),dict):raise ValueError('没有生成可播放图集；原缓存未替换。可先用 --check-only 盘点。')
            verify_recipes(root,recipes)
            out=cache/'atlases'
            if out.is_symlink():raise ValueError('图集输出不可为链接')
            out.mkdir(exist_ok=True)
            unique={}
            for g in m['groups'].values():
                old=g.get('src')
                if old is None:continue
                digest=a[old];target='atlases/'+digest+'.webp'
                dest=cache/target
                # Never overwrite unrelated content; address by checksum, then atomically publish manifest last.
                if not dest.exists() or filehash(dest)!=digest:os.replace(stage/old,dest)
                unique[target]=digest;g['src']=target
            verify_recipes(root,recipes)
            import_assets.dump(cache/'effects.json',m)
            import_assets.dump(marker,{'signature':signature,'selection':selection,'recipe_tables':recipes,'atlases':unique,'manifest_sha256':filehash(cache/'effects.json'),'incremental':m.get('incremental',{})})
            same=reusable is not None and m.get('incremental',{}).get('groups_baked',-1)==0
            return 'reused_verified' if same else 'prepared',m

def prepare_scene_effects(root,cache,maps,portable=False):
    # Independent optional scene art: a missing map group cannot prevent
    # ordinary combat or resource preparation. No automatic network/install.
    cmd=[sys.executable,'-B',str(HERE/'scene_prepare.py'),'--root',str(root),'--cache',str(cache)]
    if maps:cmd.extend(['--maps',*maps])
    if portable:cmd.append('--portable')
    try:
        r=subprocess.run(cmd,check=False)
        if r.returncode:return {'state':'unavailable','exit_code':r.returncode,'cache':str(cache)}
        report=js(cache/'scene_effects.json')
        if report.get('schema')!='kx.local.scene-effects/1':raise ValueError('invalid independent scene cache')
        return {'state':'prepared','cache':str(cache),'coverage':report['coverage']}
    except (OSError,ValueError,KeyError) as e:return {'state':'unavailable','error':str(e),'cache':str(cache)}

def main(argv=None):
    args=list(sys.argv[1:] if argv is None else argv)
    # Use argparse of the independent read-only route, never fall through to the writer.
    if '--puzzle-review' in args:
        import map_puzzle_compare
        args.remove('--puzzle-review')
        return map_puzzle_compare.main(args)
    if '--story-ready' in args:
        import story_readiness
        args.remove('--story-ready')
        return story_readiness.main(args)
    if '--quest-coverage' in args:
        import quest_coverage
        args.remove('--quest-coverage')
        return quest_coverage.main(args)
    if '--school-waypoint' in args:
        import school_waypoint
        args.remove('--school-waypoint')
        return school_waypoint.main(args)
    if '--school-procurement' in args:
        import school_procurement
        args.remove('--school-procurement')
        return school_procurement.main(args)
    if '--city-buildings' in args:
        import city_buildings
        args.remove('--city-buildings')
        return city_buildings.main(args)
    if '--scene-parts' in args:
        import scene_parts
        args.remove('--scene-parts')
        return scene_parts.main(args)
    if '--compare-tree' in args:
        import compare_resource_tree
        args.remove('--compare-tree')
        return compare_resource_tree.main(args)
    if '--playcheck' in args:
        import playcheck
        args.remove('--playcheck')
        return playcheck.main(args)
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('source',nargs='?',help='已展开的原资源根')
    ap.add_argument('extra',nargs='?',help='第二份资源或旧竹林/特效样本的共同目录')
    ap.add_argument('--root',help='原资源根（与位置参数二选一）')
    ap.add_argument('--supplement',help='可选第二份资源目录')
    ap.add_argument('--pick',action='store_true',help='图形选择原资源文件夹')
    ap.add_argument('--codex',action='append',help='可选：本机宝典 xlsx、CSV合集zip或目录；两份可重复传 --codex')
    ap.add_argument('--reviewed-bridges',action='store_true',help='明确使用已人工多源核对的魔灯宝典桥，须同时指定 --codex；默认关闭')
    ap.add_argument('--doctor',action='store_true',help='只读开局体检：显示可尝试的地图、普通斗法、角色和技能缓存；不写索引、不生成素材')
    ap.add_argument('--puzzle-review',action='store_true',help='只读本地图块候选与对应原小地图的像素对照；不自动开门')
    ap.add_argument('--story-ready',action='store_true',help='只读剧情三图地表、原任务点及可选真实档步行；独立 --story-ready --help')
    ap.add_argument('--quest-coverage',action='store_true',help='只读两份原任务书、逐条原依赖与已有本机合同；独立 --quest-coverage --help')
    ap.add_argument('--school-waypoint',action='store_true',help='只读空满聚灵瓶、原采集格及门派受领证据；独立 --school-waypoint --help')
    ap.add_argument('--school-procurement',action='store_true',help='只查师门原采购任务、柜台、物品和任务路标；独立 --school-procurement --help')
    ap.add_argument('--city-buildings',action='store_true',help='只查原建筑外观、方向、内景依赖；独立 --city-buildings --help')
    ap.add_argument('--scene-parts',action='store_true',help='只读建筑/场景部件、ANI、MSK与本机可选像素核对；独立 --scene-parts --help')
    ap.add_argument('--compare-tree',action='store_true',help='只查目标树与本机各份素材文件名和大小；单独使用 --compare-tree --help')
    ap.add_argument('--playcheck',action='store_true',help='可选原生读图到战斗体检；用 --playcheck --help 查看独立的只读参数')
    ap.add_argument('--check-only',action='store_true',help='只生成盘点报告，不更改游戏设置/特效缓存')
    ap.add_argument('--data-dir',help='独立测试数据目录；正式使用勿设')
    ap.add_argument('--fx-cache','--cache',dest='fx_cache',help='自定义本地独立特效缓存；默认 KX_FX_CACHE 或 user://kx_fx')
    ap.add_argument('--skills',nargs='+',help='只生成列出的技能ID（必须选独立 --fx-cache）')
    ap.add_argument('--admitted-only',action='store_true',help='只构建当前实际已核准入阶的准确演出（需单独 --fx-cache）')
    ap.add_argument('--allow-inferred-materials',action='store_true',help='显式允许旧同编号猜测材质预览，仍标部分/推断，不标原绑定')
    ap.add_argument('--portable',action='store_true',help='使用纯 NumPy 光栅器；Windows 默认')
    ap.add_argument('--scene-effects',action='store_true',help='同时准备可确切绑定的原DMAP景物组，独立于战斗特效')
    ap.add_argument('--scene-cache',help='独立地图景物缓存目录，默认 KX_SCENE_FX_CACHE 或 user://kx_scene_fx')
    ap.add_argument('--scene-maps',nargs='+',help='指定原地图ID（需 --scene-effects）')
    ap.add_argument('--force-index',action='store_true',help='忽略索引缓存，重新读取')
    a=ap.parse_args(argv)
    try:
        if a.root and a.source or a.extra and a.supplement:raise ValueError('请勿同时给出位置参数和同义命名参数')
        name=a.root or a.source or (select_folder() if a.pick else '')
        if not name:raise ValueError('未选资源目录。用法：Prepare-Local.cmd "D:\\KXClient" ["D:\\补充目录"]')
        if a.doctor:
            if a.check_only or a.extra or a.supplement or a.codex or a.reviewed_bridges or a.skills or a.data_dir or a.portable or a.force_index or a.scene_effects or a.scene_cache or a.scene_maps or a.admitted_only or a.allow_inferred_materials:
                raise ValueError('--doctor 只接受资源根和可选 --fx-cache；它不写索引、补充素材或设置。')
            report=preflight_local.examine(name,preflight_local.DEFAULT_MAPS,a.fx_cache)
            for f in report['player_start']:say(f['feature']+'：'+f['state']+'。'+f['action'])
            for line in report['next']:say(line)
            emit(report)
            return report['exit_code']
        if a.skills and (not a.fx_cache or not all(s.isdecimal() for s in a.skills)):raise ValueError('--skills 需数字ID和单独的 --fx-cache，避免覆盖默认全量。')
        if a.admitted_only and (a.skills or not a.fx_cache):raise ValueError('--admitted-only 需独立 --fx-cache，不和 --skills 同用；全量默认已按已准入优先。')
        if (a.scene_cache or a.scene_maps) and not a.scene_effects:raise ValueError('--scene-cache / --scene-maps 需 --scene-effects')
        if a.scene_effects and a.check_only:raise ValueError('--scene-effects 会写独立本地缓存，不能与 --check-only 同时使用')
        root=ab(name)
        books=[ab(x) for x in (a.codex or [])]
        if a.reviewed_bridges and (not books or a.check_only):raise ValueError('--reviewed-bridges 只适用明确的宝典正式导入；先用 import_codex.py --preview-reviewed 只读预览。')
        for b in books:
            if not b.is_dir() and (not b.is_file() or b.suffix.casefold() not in ('.zip','.xlsx')):
                raise ValueError('宝典输入不存在或不是 xlsx / CSV合集zip / 目录，现有宝典未变：'+str(b))
        if not root.is_dir():raise ValueError('资源目录不存在：'+str(root))
        extra=ab(a.supplement or a.extra) if a.supplement or a.extra else None
        sm,ef=supplement_locations(extra)
        data=ab(a.data_dir) if a.data_dir else ab(default_data_dir())
        cache=ab(a.fx_cache or os.environ.get('KX_FX_CACHE') or data/'kx_fx')
        out=data/'kx_catalog'
        scene_cache=None
        if a.scene_effects:
            scene_cache=ab(a.scene_cache or os.environ.get('KX_SCENE_FX_CACHE') or data/'kx_scene_fx')
            no_source_writes([scene_cache],[root]+([extra] if extra else [])+books)
            if overlaps(scene_cache,cache) or overlaps(scene_cache,out) or scene_cache==data:raise ValueError('地图景物缓存、战斗缓存、索引和游戏数据根须分开')
        no_source_writes([cache,data,out],[root]+([extra] if extra else [])+books)
        if books and not (HERE/'import_codex.py').is_file():raise ValueError('未找到 tools/import_codex.py；请使用含宝典导入工具的版本，现有宝典未变。')
        if overlaps(out,cache) or data==cache:raise ValueError('特效缓存目录须独立，不能覆盖索引或数据根目录')
        say('正在只读盘点，首次需读取素材。报告写到：'+str(out))
        r=import_assets.scan(root,out,a.force_index)
        high={'schema':1,'ok':r['ok'],'status':r['status'],'counts':r['counts'],'version':r['version'],
              'root':str(root),'catalog':str(out),'supplement_map':str(sm or ''),'supplement_fx':str(ef or ''),'fx_cache':str(cache)}
        if not r['ok'] or a.check_only:
            high['mode']='check_only';emit(high);return 0 if r['ok'] else 2
        if plain_config.choose(root,'ini/sdb_tsv/MagicType.tsv') is None:
            raise ValueError('没有已展开的 ini/sdb_tsv/MagicType.tsv；无法生成特效路由。索引已保存；可直接启动游戏，不会尝试读取受保护替代物。')
        for part in ['c3/effect','sound','music']:
            source_branch_safe(root,Path(part))
        catalog=js(out/'catalog.json')
        if any(d.get('code')=='link_not_followed' and str(d.get('path','')).casefold().startswith(('c3/effect/','music/','sound/')) for d in catalog.get('diagnostics',[])):
            raise ValueError('特效/音效源含链接；请准备无重解析点、无符号链接的已展开数据目录')
        recipes=recipe_catalog(catalog)
        high['fx_recipe_files']={k:v[0] if v else None for k,v in recipes.items()}
        verify_recipes(root,recipes)
        sig=fingerprint(catalog,ef,a.skills)
        sig=hashlib.sha256((sig+'|'+str(a.admitted_only)+'|'+str(a.allow_inferred_materials)).encode()).hexdigest()
        if books:
            # Importer validates the input first and atomically replaces catalog.json only on success.
            bcmd=[sys.executable,'-B',str(HERE/'import_codex.py'),'--output',str(data/'kx_codex'),'--local-root',str(root)]
            for item in books:bcmd.extend(['--source',str(item)])
            if a.reviewed_bridges:bcmd.append('--reviewed-bridges')
            cr=subprocess.run(bcmd,check=False)
            if cr.returncode:raise ValueError('宝典导入失败（'+str(cr.returncode)+'）；原宝典不被替换。')
            high['codex_cache']=str(data/'kx_codex')
        mode,m=bake(root,ef,cache,sig,a.skills,a.portable,recipes,incremental=True,admitted_only=a.admitted_only,allow_inferred_materials=a.allow_inferred_materials)
        if scene_cache is not None:
            say('准备独立的原地图景物缓存；不足组保持不显示。')
            high['scene_effects']=prepare_scene_effects(root,scene_cache,a.scene_maps,a.portable)
        # Publish settings only after a successful preparation. Never touch the save slot.
        cfg=data/'connection.json'
        prior=js(cfg) if cfg.is_file() else {}
        if not isinstance(prior,dict):raise ValueError('原 connection.json 无法安全更新，请先检查')
        prior['root']=str(root);prior['supplement']=str(sm or '');import_assets.dump(cfg,prior)
        high.update(mode=mode,coverage=m['coverage'],admission=m.get('admission',{}),incremental=m.get('incremental',{}),raw_status_candidates=m.get('rawStatusCandidates',{}).get('summary',{}),material_policy=m.get('materialPolicy',''),missing_audio=len(m.get('missingAudio',[])),group_status=dict(collections.Counter(g.get('status','unknown') for g in m['groups'].values())))
        import_assets.dump(data/'prepare.local.json',high)
        emit(high);return 0
    except ImportError as e:say(str(e),True);emit({'ok':False,'status':'dependency_missing'});return 3
    except (OSError,ValueError,KeyError) as e:say(str(e),True);emit({'ok':False,'status':'preparation_failed'});return 2

if __name__=='__main__':sys.exit(main())
