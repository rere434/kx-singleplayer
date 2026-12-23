"""Linux acceptance probe of a mixed-case clear local game folder; copies four legal input files to temp only."""
import argparse, os, pathlib, shutil, subprocess, tempfile

def main():
    a=argparse.ArgumentParser()
    a.add_argument("--godot", required=True)
    a.add_argument("--asset-root", type=pathlib.Path, required=True)
    cfg=a.parse_args()
    project=pathlib.Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory(prefix="kx-arena-casing-") as t:
        temp=pathlib.Path(t); src=temp/"Case copy"; bad=temp/"Ambiguous"
        geom=src/"C3/3DBATTLE/6000"; geom.mkdir(parents=True); (src/"MaP").mkdir()
        badroot=bad/"C3/3dBattle/6000"; badroot.mkdir(parents=True)
        for i in (1,2):
            for ext,out in (("c3","C3"),("dds","DdS")):
                original=cfg.asset_root/"c3/3dbattle/6000"/f"{i}.{ext}"
                if original.is_symlink() or not original.is_file(): raise SystemExit(f"Missing clear input: {original.name}")
                shutil.copyfile(original,geom/f"{i}.{out}")
        (badroot/"1.c3").write_bytes(b"1"); (badroot/"1.C3").write_bytes(b"2")
        if len(list(badroot.iterdir()))!=2: raise SystemExit("This negative test requires a case-sensitive filesystem.")
        (badroot/"2.dds").symlink_to(geom/"2.DdS")
        p=subprocess.run([cfg.godot,"--headless","--path",str(project),"--script","res://tests/arena_case_paths.gd","--",str(src),str(bad)],env={**os.environ,"HOME":str(temp),"XDG_DATA_HOME":str(temp/"data"),"XDG_CONFIG_HOME":str(temp/"config"),"XDG_CACHE_HOME":str(temp/"cache")},capture_output=True,text=True,timeout=60)
        print(p.stdout,p.stderr);return p.returncode or int("ARENA_CASE " not in p.stdout or "SCRIPT ERROR" in p.stderr)

if __name__=="__main__":raise SystemExit(main())
