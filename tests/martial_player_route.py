"""Actual fresh/returning game flow using four separate engine processes. No profile fixtures or save edits."""
import argparse,json,os,subprocess,tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--godot',required=True);ap.add_argument('--asset-root',required=True);ap.add_argument('--fx-cache',required=True,help='actual prepared, source-backed cache with 600005')
    a=ap.parse_args()
    src,fx,engine=(Path(i).resolve(strict=True) for i in (a.asset_root,a.fx_cache,a.godot))
    if not (fx/'effects.json').is_file():ap.error('local fx cache with effects.json required')
    with tempfile.TemporaryDirectory(prefix='kx-martial-player-') as td:
        home=Path(td);wrong=home/'不含旧图';(wrong/'map/map').mkdir(parents=True);(wrong/'ani').mkdir()
        (wrong/'map/map/other.dmap').write_bytes(b'fixture: not a map');(wrong/'ani/sample.ani').write_text('[note]\n')
        results=[]
        for phase,root in [('earn',src),('replay',None),('missing',wrong),('recovered',src)]:
            cmd=[engine,'--headless','--audio-driver','Dummy','--path',P,'--script','res://tests/martial_player_route.gd','--']+(['--asset-root='+str(root)] if root is not None else [])
            env={**os.environ,'HOME':str(home),'XDG_DATA_HOME':str(home/'data'),'XDG_CONFIG_HOME':str(home/'config'),'XDG_CACHE_HOME':str(home/'cache'),'KX_FX_CACHE':str(fx),'KX_ROUTE_PHASE':phase}
            r=subprocess.run(cmd,cwd=P,env=env,capture_output=True,text=True,errors='replace',timeout=150)
            log=r.stdout+r.stderr
            if r.returncode or 'SCRIPT ERROR:' in log or '\nERROR:' in log:raise SystemExit(phase+' failed: '+log[-2400:])
            s=json.loads(next(l[15:] for l in log.splitlines() if l.startswith('MARTIAL_PLAYER ')))
            if s['failed']:raise SystemExit(s)
            results.append(s)
        print(json.dumps({'checks':sum(i['passed'] for i in results),'scope':'Linux Godot four cold processes, real controller signals & shortened ordinary battle timer, source-backed FX dispatch; no rendered pixels or physical input/audio checked','phases':results},ensure_ascii=False))
if __name__=='__main__':main()
