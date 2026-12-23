#!/usr/bin/env python3
"""Check a frozen local Git commit through a clean Godot launch + earned route; no network or original executables."""
import argparse,json,os,re,shutil,subprocess,tempfile
from pathlib import Path
REPO=Path(__file__).resolve().parents[2]
def invoke(args,*,cwd,env=None,seconds=180):
    p=subprocess.run(list(map(str,args)),cwd=cwd,env=env,text=True,encoding='utf-8',errors='replace',stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=seconds)
    if p.returncode or re.search(r'^(?:SCRIPT ERROR|ERROR):',p.stdout,re.M):
        raise RuntimeError(f'{Path(args[0]).name} failed ({p.returncode}): {p.stdout[-1500:]}')
    return p.stdout
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--ref',required=True,help='full local 40-character commit SHA (uncommitted edits never included)')
    ap.add_argument('--godot',required=True,help='trusted local Godot 4.6 Standard executable')
    ap.add_argument('--asset-root',required=True,help='existing local loose client assets; never cloned or copied into project')
    a=ap.parse_args()
    if os.name!='posix':ap.error('this is a Unix/Linux QA harness, not a Windows test')
    if not re.fullmatch(r'[a-fA-F0-9]{40}',a.ref):ap.error('use the full hex commit ID')
    engine=Path(a.godot).resolve(strict=True);assets=Path(a.asset_root).absolute()
    if not assets.is_dir():ap.error('asset root missing')
    with tempfile.TemporaryDirectory(prefix='KX M9 clean ') as td:
        t=Path(td);clone=t/'Dropbox 中文 [本机]'/ '开心 OL';home=t/'全新用户';tmp=t/'临时目录'
        clone.parent.mkdir();home.mkdir();tmp.mkdir()
        env={k:v for k,v in os.environ.items() if not k.startswith('KX_')}
        env.update(HOME=str(home),XDG_DATA_HOME=str(home/'data'),XDG_CONFIG_HOME=str(home/'config'),XDG_CACHE_HOME=str(home/'cache'),TMPDIR=str(tmp),GODOT=str(engine),GIT_TERMINAL_PROMPT='0')
        git=lambda *args,where=clone:invoke(['git',*args],cwd=where,env=env)
        git('clone','--quiet','--local','--no-hardlinks','--no-checkout','--',REPO,clone,where=t)
        git('checkout','--quiet','--detach',a.ref)
        assert git('rev-parse','HEAD').strip()==a.ref.lower()
        assert not git('status','--porcelain')
        version=invoke([engine,'--version'],cwd=t,env=env).strip()
        if not re.match(r'^4\.6(?:[.\-]|$)',version):ap.error('requires Godot 4.6.x')
        invoke([engine,'--headless','--audio-driver','Dummy','--path',clone,'--quit-after','20','--','--asset-root='+str(assets)],cwd=t,env=env)
        data=invoke(['sh',clone/'tests/earned_hero_route.sh','--asset-root='+str(assets)],cwd=clone,env=env,seconds=300)
        receipt=json.loads(next(line.split(' ',1)[1] for line in data.splitlines() if line.startswith('EARNED_HERO_ROUTE ')))
        assert not receipt['failed'] and receipt['passed']>=55 and not git('status','--porcelain')
        print(json.dumps({'schema':'kx.clean-player-start/1','sha':a.ref.lower(),'engine':version,'scope':'Linux headless, clean clone and new save; menu signals and shortened navigation/turn clock; not a Windows or cloud sync test','route_checks':receipt['passed'],'key_steps':[r['step'] for r in receipt['receipts']],'working_tree_clean':True},ensure_ascii=False))
if __name__=='__main__':main()
