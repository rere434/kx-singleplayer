"""Isolated Linux Godot host test; no uploads, real player saves, or Windows-run claim."""
import argparse, hashlib, json, os, subprocess, tempfile
from pathlib import Path
P=Path(__file__).resolve().parents[1]
def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument("--godot",required=True);ap.add_argument("--asset-root",required=True);ap.add_argument("--legacy-project",help="optional M11 checkout to genuinely create the legacy slot")
    a=ap.parse_args();engine=Path(a.godot).resolve(strict=True);src=Path(a.asset_root).resolve(strict=True);checks=[]
    def ok(c,desc):
        if not c:raise AssertionError(desc)
        checks.append(desc)
    with tempfile.TemporaryDirectory(prefix="kx-slots-") as tmp:
        h=Path(tmp);u=h/"data"/"KXOfflineRPG"
        env={**os.environ,"HOME":str(h),"XDG_DATA_HOME":str(h/"data"),"XDG_CONFIG_HOME":str(h/"config"),"XDG_CACHE_HOME":str(h/"cache")}
        def sums(n=None):
            files=sorted(u.glob("slot-*") if n is None else u.glob("slot-%02d.*"%n))
            return {f.name:(hashlib.sha256(f.read_bytes()).hexdigest() if f.is_file() else "dir") for f in files}
        def launch(phase,num,options=(),legacy=False):
            proj=Path(a.legacy_project).resolve(strict=True) if legacy and a.legacy_project else P
            cmd=[engine,"--headless","--audio-driver","Dummy","--path",proj,"--script",str(P/"tests/local_slots.gd"),"--","--asset-root="+str(src),*options]
            r=subprocess.run(cmd,env={**env,"KX_SLOT_CASE":phase,"KX_SLOT_NUMBER":str(num)},capture_output=True,text=True,timeout=125)
            out=r.stdout+r.stderr
            if r.returncode or "SCRIPT ERROR:" in out or "\nERROR:" in out:raise RuntimeError(phase+" "+str(options)+": "+out[-1700:])
            result=json.loads(next(s.split(' ',1)[1] for s in out.splitlines() if s.startswith("CREATED_SCHOOL_ROUTE ")))
            ok(not result['failures'],phase+str(num)); print(phase,num,json.dumps(result['observed'],ensure_ascii=False),flush=True)
        launch("legacy",1,legacy=True);saved1=sums(1);ok("slot-01.json" in saved1,"01 original path")
        launch("birth",2,["--save-slot=2"]);ok(sums(1)==saved1,"02 initial save/award/lesson never touched 01")
        saved2=sums(2);ok("slot-02.json.bak" in saved2,"02 backup is independent")
        launch("resume",2,["--save-slot=02"]);launch("resume",1)
        ok(sums(1)==saved1 and sums(2)==saved2,"reading both kept byte hashes")
        for n in [3,4,5,6]:launch("empty",n,["--save-slot="+str(n)])
        all_before=sums()
        for before,after in [([],["--save-slot=0"]),([],["--save-slot=7"]),([],["--save-slot=../slot-01.json"]),([],["--save-slot="]),([],["--save-slot=2","--save-slot=2"]),([],["--save-slot=1","--save-slot=2"]),([],["--save-slot","2"]),([],["--save_slot=2"]),(["--save-slot=2"],[])]:
            r=subprocess.run([engine,"--headless","--audio-driver","Dummy","--path",P,"--quit-after","5",*before,"--",*after],env=env,capture_output=True,text=True,timeout=30)
            ok(r.returncode==2 and "KX_SLOT_INVALID" in r.stderr and all_before==sums(),"explicit invalid rejection "+str(before+after))
        # Only damages a test fixture in this disposable user home, never a genuine save.
        (u/"slot-02.json").write_bytes(b'incomplete role fixture')
        truncated=sums(2);launch("bad",2,["--save-slot=2"]);launch("resume",1)
        ok(sums(1)==saved1 and sums(2)==truncated,"bad 02 retained including its back-up; default 01 unaffected")
        if os.name!="nt":
            (u/"slot-03.json").symlink_to(u/"slot-01.json");launch("bad",3,["--save-slot=3"])
            ok(sums(1)==saved1 and (u/"slot-03.json").is_symlink(),"redirect not read/replaced by host")
        ps=(P/"tools/launch_windows.ps1").read_text();cmd=(P/"Start-Windows.cmd").read_text()
        ok('CmdletBinding(PositionalBinding=$false)' in ps and '-cnotmatch' in ps and '"--save-slot="+$Slot' in ps and '& $localExe -- @runArgs' in ps and '& $exe --path $repo -- @runArgs' in ps and '" %*' in cmd,"Windows launcher contracts only (PowerShell binding, allowlist, packaged and source)")
    print(json.dumps({"passed":len(checks),"legacy_source":bool(a.legacy_project),"checks":checks},ensure_ascii=False))
if __name__=="__main__":main()
