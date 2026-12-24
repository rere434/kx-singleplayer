"""All extra IDs are invented test identifiers, not a newly recovered original pet."""
import argparse,os,subprocess,tempfile
from pathlib import Path
from egg_auto_admission import make_fixture,ordinary,put,P

def main():
    parser=argparse.ArgumentParser();parser.add_argument("--asset-root",type=Path,required=True);parser.add_argument("--godot",type=Path,required=True);parser.add_argument("--verified-slot",type=Path,required=True);parser.add_argument("--legacy-slot",type=Path,action="append",default=[]);args=parser.parse_args()
    src=args.asset_root.resolve(strict=True);slot=args.verified_slot.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="kx-auto-direct-") as tmp:
        home=Path(tmp);fixture=home/"fixture";make_fixture(src,fixture)
        # Refer only to the unmodified real local reference portrait for a fictional test row;
        # never expose these private game bytes in the repository or publish the fixture.
        put(fixture,"ani/EudemonFace.ani",b"[Face400]\r\nFrameAmount=1\r\nFrame0=data/eudemonface/00400.dds\r\n")
        rel="data/eudemonface/00400.dds";put(fixture,rel,ordinary(src,rel).read_bytes())
        env=dict(os.environ,HOME=str(home),XDG_DATA_HOME=str(home/"data"),XDG_CONFIG_HOME=str(home/"config"),XDG_CACHE_HOME=str(home/"cache"))
        result=subprocess.run([str(args.godot.resolve(strict=True)),"--headless","--path",str(P),"--script","res://tests/auto_direct_egg_source.gd","--","--asset-root="+str(src),"--fixture-root="+str(fixture),"--verified-slot="+str(slot)]+["--legacy-slot="+str(p.resolve(strict=True)) for p in args.legacy_slot],env=env,timeout=180)
        return result.returncode
if __name__=="__main__":raise SystemExit(main())
