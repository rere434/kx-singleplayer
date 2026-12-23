"""Black-box Godot menu/navigation test across new roles. No original assets or existing saves are copied or modified."""
import argparse, concurrent.futures, json, os, subprocess, tempfile
from pathlib import Path
HERE = Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--godot",required=True);ap.add_argument("--asset-root",required=True)
    ap.add_argument("--school",type=int,choices=range(1,7),help="default: test every school in its own empty slot")
    a=ap.parse_args()
    engine=Path(a.godot).resolve(strict=True);assets=Path(a.asset_root).resolve(strict=True)
    def run(sid):
        with tempfile.TemporaryDirectory(prefix="kx-shortcut-") as work:
            h=Path(work)
            env={**os.environ,"KX_SHORTCUT_SCHOOL":str(sid),"HOME":str(h),"XDG_DATA_HOME":str(h/"data"),"XDG_CONFIG_HOME":str(h/"config"),"XDG_CACHE_HOME":str(h/"cache")}
            r=subprocess.run([engine,"--headless","--audio-driver","Dummy","--path",HERE,"--script","res://tests/school_shortcut.gd","--","--asset-root="+str(assets)],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=150)
            if r.returncode or "SCRIPT ERROR:" in r.stdout or "\nERROR:" in r.stdout:raise RuntimeError(str(sid)+": "+r.stdout[-1100:])
            row=json.loads(next(x.split(" ",1)[1] for x in r.stdout.splitlines() if x.startswith("CREATED_SCHOOL_ROUTE ")))
            print(json.dumps(row,ensure_ascii=False),flush=True);return row["passed"]
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
        print("SHORTCUT_CHECKS",sum(ex.map(run,[a.school] if a.school else range(1,7))))
if __name__=="__main__":main()
