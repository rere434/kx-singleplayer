"""Black-box CLI root-switch regression: only read the actual persisted settings after a genuine main scene launch."""
import argparse,json,os,subprocess,tempfile
from pathlib import Path
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--godot',required=True);p.add_argument('--project',default=str(Path(__file__).resolve().parents[2]));a=p.parse_args()
    passed=[];failed=[]
    with tempfile.TemporaryDirectory(prefix='kx root-switch ') as td:
        d=Path(td);A=d/'主根 A';B=d/'主根 B';Ax=d/'补包 A';Bx=d/'补包 B'
        for root in [A,B]:
            (root/'ani').mkdir(parents=True);(root/'data').mkdir()
            (root/'ani/x.ani').write_text('[x]\nFrame0=data/x.png\n');(root/'data/x.png').write_bytes(b'not visual - only native catalogue test')
        Ax.mkdir();Bx.mkdir()
        for key,args,expected_root,expected_supp in [
            ('saved root reused',[],A,Ax),('same explicit root keeps supplement',['--asset-root='+str(A)],A,Ax),
            ('new root drops old supplement',['--asset-root='+str(B)],B,None),
            ('new root plus explicit supplement',['--asset-root='+str(B),'--supplement-root='+str(Bx)],B,Bx),
            ('new root plus explicit supplement reversed',['--supplement-root='+str(Bx),'--asset-root='+str(B)],B,Bx)]:
            h=d/key;data=h/'data';profile=data/'KXOfflineRPG';profile.mkdir(parents=True);cfg=profile/'connection.json'
            cfg.write_text(json.dumps({'root':str(A),'supplement':str(Ax)},ensure_ascii=False))
            (profile/'prepare.local.json').write_text(json.dumps({'root':str(A),'supplement_map':str(Ax)},ensure_ascii=False))
            env=dict(os.environ,HOME=str(h),XDG_DATA_HOME=str(data),XDG_CONFIG_HOME=str(h/'config'),XDG_CACHE_HOME=str(h/'cache'))
            run=subprocess.run([a.godot,'--headless','--audio-driver','Dummy','--path',a.project,'--quit-after','110','--',*args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=50,env=env)
            actual=json.loads(cfg.read_text())
            valid=not run.returncode and b'SCRIPT ERROR:' not in run.stdout and b'\nERROR:' not in run.stdout and actual.get('root')==str(expected_root) and actual.get('supplement')==(str(expected_supp) if expected_supp else '')
            if valid:passed.append(key)
            else:failed.append({'case':key,'root_correct':actual.get('root')==str(expected_root),'old_supplement_leaked':expected_supp is None and actual.get('supplement')==str(Ax),'errors':sum(run.stdout.count(s) for s in [b'SCRIPT ERROR:',b'\nERROR:'])})
    print(json.dumps({'passed':passed,'failed':failed}));return 1 if failed else 0
if __name__=='__main__':raise SystemExit(main())
