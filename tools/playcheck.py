#!/usr/bin/env python3
"""开心OL单机：从原图走到普通战的只读真机体检。不会下载、写档、执行输入目录的程序。"""
import argparse, json, os, subprocess, sys, tempfile
from pathlib import Path
sys.dont_write_bytecode=True
import preflight_local as pre
PROJECT=Path(__file__).resolve().parent.parent
STATES={'absent':'① 源文件缺少','cannot_use':'② 文件存在或组件已识别，但当前不能使用','not_connected':'③ 已读取，玩法未接','tested':'④ 本次实际通过','unchecked':'未测／证据不足'}
def row(f,s,w,first='',next_=''):
    return dict(feature=f,state=s,why=w,first=first,next=next_)
def emit(doc,only_json):
    if not only_json:
        print('本机普通战体检｜'+doc['map']+'（不登录、不存档）')
        for r in doc['rows']:
            print(f"{r['feature']}：{STATES[r['state']]}。{r['why']}")
            if r.get('first'):print('  相对路径／引用：'+r['first'])
            if r.get('next'):print('  下一步：'+r['next'])
        print(doc['boundary'])
    else:print(json.dumps(doc,ensure_ascii=True))
def base(path):
    p=Path(path).expanduser().absolute()
    if not pre.local_disk(p) or p==p.parent or any(pre.islink(q) for q in (p,*p.parents)) or not p.is_dir():raise ValueError('请选择本机普通目录，不跟随网络盘、云占位或路径链接。')
    return p
def walk_guard(base_dir,dirs,limit=600000):
    # Native audio/avatar readers can open a fixed path directly, so guard the asset roots.
    # Deliberately refuse inaccessible data/links without exploring their targets.
    count=0
    def onerr(_):raise ValueError('有目录无法读取；本次没有运行读取器。')
    for path in dirs:
        if not path.exists() and not pre.islink(path):continue
        if pre.islink(path):return str(path.relative_to(base_dir))
        for parent,children,files in os.walk(path,followlinks=False,onerror=onerr):
            for n in (*children,*files):
                count+=1
                if count>limit:raise ValueError('目录超出有界检查范围，未运行引擎；请指定较小的明文根。')
                p=Path(parent)/n
                if pre.islink(p):return str(p.relative_to(base_dir)).replace(os.sep,'/')
    return ''
def run(opts):
    doc={'schema':'kx.playcheck/1','map':opts.map,'rows':[],'facts':{},'boundary':'按本次所选地图和固定示范技能报告。无头不等于 Windows 画面、用户存档或扬声器验收。','read_only_source':True}
    rows=doc['rows']
    if not pre.ID.fullmatch(opts.map) or opts.map!=opts.map.lower():
        rows.append(row('地图代号','unchecked','需要小写英文、数字、下划线或减号。'));return doc,2
    try:
        root=base(opts.root);rd=pre.Reader(root);top=rd.entries(root)
        dom=[d for d in pre.DOMAINS if (p:=rd.path(d)) and p.is_dir()]
        hint=pre.root_hint(rd,top,dom)
        if hint:
            rows.append(row('素材根','unchecked','当前目录层级不是生产游戏可直接使用的位置。','',' '.join(hint[1])));return doc,2
        if not dom:rows.append(row('素材根','absent','未见目标根的普通资源目录。','map/map','选含 map、ani、c3 等的本机已展开层；不会解压或运行原程序。'));return doc,2
        if not opts.godot:
            m=pre.checkmap(rd,opts.map);rf='map/map/'+opts.map+'.dmap'
            if rd.path(rf) is None:rows.append(row('原图入口','absent','此根未找到目标地形文件。',rf,'选择正确的版本和目录。'));return doc,1
            rows.append(row('普通战整条路线','unchecked','已找到指定地形；静态结果 '+m['grade']+'，不是可玩证明。',rf,'附 --godot 指向你自己信任的 Godot 4.6 Standard 可执行文件，进行实际读取与战斗。'));return doc,3
        extra=base(opts.supplement_root) if opts.supplement_root else None
        cache=None;media_issue=None
        if opts.fx_cache:
            requested=Path(opts.fx_cache).expanduser().absolute()
            if not pre.local_disk(requested):
                media_issue=row('指定技能缓存','unchecked','未读取网络位置；继续核对地图和普通战。','effects.json','改成本机普通目录。')
            elif not requested.exists():
                media_issue=row('指定技能缓存','absent','指定缓存目录不存在；没有因此跳过战斗。','effects.json','传含 effects.json 和 atlases 的目录，或重新准备缓存。')
            else:
                try:cache=base(requested)
                except ValueError:
                    media_issue=row('指定技能缓存','unchecked','路径链接或占位缓存未读取；继续核对战斗。','effects.json','选本机完整缓存副本。')

        engine=Path(opts.godot).expanduser().absolute()
        if not engine.is_file() or not engine.name.lower().startswith('godot') or any(p in (engine,*engine.parents) for p in [root,*([extra] if extra else []),*([cache] if cache else [])]):
            raise ValueError('显式选择位于独立可信工具目录的 Godot 4.6 Standard；不会尝试启动客户端或缓存里的程序。')
        for b,branches in [(root,[rd.path(d) for d in pre.DOMAINS]),(extra,[extra]),(cache,[cache])]:
            if b is None:continue
            denied=walk_guard(b,[p for p in branches if p is not None])
            if denied or (b==root and rd.denied):raise ValueError('目录含链接/占位条目：'+(denied or sorted(rd.denied)[0])+'；请选普通本地副本。')
        if cache:
            manifest=cache/'effects.json'
            if manifest.is_file():
                try:m=json.loads(manifest.read_bytes()) if manifest.stat().st_size<=32<<20 else None
                except (ValueError,OSError):m=None
                if not isinstance(m,dict) or m.get('version')!=1 or not isinstance(m.get('routes'),dict) or not isinstance(m.get('groups'),dict):
                    media_issue=row('指定技能缓存','cannot_use','effects.json 存在但不是兼容的清单；未用它驱动演出，战斗仍检测。','effects.json','用本机准备工具重建此版本技能缓存。');cache=None
        with tempfile.TemporaryDirectory(prefix='kx-readonly-playcheck-') as td:
            env={**os.environ,'HOME':td,'USERPROFILE':td,'XDG_DATA_HOME':td,'XDG_CONFIG_HOME':td,'XDG_CACHE_HOME':td,
                 'APPDATA':td,'LOCALAPPDATA':td,'GODOT_SILENCE_ROOT_WARNING':'1','KX_FX_CACHE':str(cache or (Path(td)/'absent'))}
            v=subprocess.run([str(engine),'--version'],capture_output=True,text=True,timeout=15,env=env).stdout.strip()
            if not v.startswith('4.6.') or '.mono.' in v:raise ValueError('要求独立可信 Godot 4.6 Standard（检测到版本不符）。')
            args=[str(engine),'--headless','--audio-driver','Dummy','--path',str(PROJECT),'--log-file',str(Path(td)/'engine.log'),'--script','res://tools/probe_play_route.gd','--','--asset-root='+str(root),'--map='+opts.map]
            if extra:args.append('--supplement-root='+str(extra))
            if cache:args.append('--fx-cache='+str(cache))
            p=subprocess.run(args,env=env,capture_output=True,encoding='utf-8',errors='replace',timeout=140)
            marks=[s.partition('KX_PLAYCHECK ')[2] for s in p.stdout.splitlines() if s.startswith('KX_PLAYCHECK ')]
            if p.returncode or len(marks)!=1 or 'SCRIPT ERROR:' in p.stderr:
                raise ValueError('本次未获得完整引擎证据。请确认你在包含 project.godot 和 tools/probe_play_route.gd 的同版完整源码中运行。')
            evidence=json.loads(marks[0]);doc.update(evidence);doc['engine_version']=v
        if media_issue:doc['rows'].append(media_issue)
        if not doc['rows']:raise ValueError('引擎没有返回可用结果。')
        if not any(v['feature']=='普通战斗' for v in doc['rows']):
            doc['rows']+=[row('原战场／战斗音画','unchecked','以上关卡链未通过；没有绕过地图直接创建一场对战来冒充实测。')]
        return doc,(1 if any(x['state']!='tested' for x in doc['rows']) else 0)
    except (ValueError,OSError,subprocess.SubprocessError) as exc:
        # Avoid leaking source paths from raw OS errors if a report is shared.
        text=str(exc) if isinstance(exc,ValueError) else type(exc).__name__
        rows.append(row('运行前条件','unchecked',text,'','使用本机普通目录和可信引擎；关闭同步占位后重试。'));return doc,2
def main(argv=None):
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--root',required=True);ap.add_argument('--map',default='bamboo');ap.add_argument('--godot');ap.add_argument('--fx-cache');ap.add_argument('--supplement-root');ap.add_argument('--json',action='store_true')
    ns=ap.parse_args(argv);doc,rc=run(ns);emit(doc,ns.json);return rc
if __name__=='__main__':raise SystemExit(main())
