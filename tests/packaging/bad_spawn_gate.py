"""Bad-but-named maps must not consume the only save slot. Original parts are copied only to this private temporary fixture."""
import argparse, os, shutil, struct, subprocess, tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
FILES = [
    "ini/RoleCreateSel.dat", "ini/RoleCreateEudemonSel.dat", "ini/UserManualPointConfigScenario.ini",
    "ini/EudemonType.ini", "ani/EudemonFace.ani", "data/eudemonface/00251.dds", "c3/0003/420/100.c3",
] + [part + "." + ext for part in ("c3/body/1003000100", "c3/head/003117000",
                                   "c3/hair/003119000", "c3/weapon/420000") for ext in ("c3", "dds")]

def make_input(root, source, case):
    for rel in FILES:
        dest = root / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / rel, dest)
    target = root / "map/map/bamboo.dmap"
    target.parent.mkdir(parents=True)
    if case == "bad_header":
        target.write_bytes(b"intentionally invalid test map")
        return
    # Each fixture has valid PUL/ANI references. Only the tested failure should differ.
    width = 2 if case == "bad_dds" else 1
    b = bytearray(276 + 6 * width + 4 + 8)
    struct.pack_into("<I", b, 0, 1005)
    b[8:24] = b"map/puzzle/x.pul"
    struct.pack_into("<IIH", b, 268, width, 1, int(case == "zero_walkable"))
    target.write_bytes(b)
    pu = bytearray(274); pu[:8] = b"PUZZLE2\0"; pu[8:17] = b"ani/x.ani"
    struct.pack_into("<IIH", pu, 264, 1, 1, 1)
    (root / "map/puzzle").mkdir()
    (root / "map/puzzle/x.pul").write_bytes(pu)
    texture = "data/eudemonface/00251.dds"
    if case == "bad_dds":
        texture = "data/fixture/ground.dds"
        (root / texture).parent.mkdir(parents=True)
        (root / texture).write_bytes(b"artificially truncated/non-image test ground")
    (root / "ani/x.ani").write_bytes(("[Puzzle1]\r\nFrame0=" + texture + "\r\n").encode("ascii"))

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--godot", required=True)
    ap.add_argument("--asset-root", required=True)
    a = ap.parse_args(); source = Path(a.asset_root).resolve(strict=True)
    failures = 0
    for case in ("bad_header", "zero_walkable", "bad_dds"):
        with tempfile.TemporaryDirectory(prefix="kx-bad-spawn-") as td:
            home = Path(td); mock = home / "已展开但地图损坏"
            make_input(mock, source, case)
            env = dict(os.environ, HOME=td, XDG_DATA_HOME=str(home/"data"),
                       XDG_CACHE_HOME=str(home/"cache"), XDG_CONFIG_HOME=str(home/"cfg"))
            phases = [("bad",mock)]
            if case == "bad_dds":
                # The same user/slot must still accept that name once the proper root is restored.
                phases.extend([("good",source), ("cold",None)])
            for phase, root in phases:
                cmd = [str(Path(a.godot).resolve(strict=True)), "--headless", "--audio-driver", "Dummy", "--path",
                       str(PROJECT), "--script", "res://tests/packaging/bad_spawn_gate.gd", "--"]
                if root is not None:
                    cmd.append("--asset-root="+str(root))
                res = subprocess.run(cmd, env={**env,"KX_SPAWN_PHASE":phase,"KX_SPAWN_FIXTURE":case}, capture_output=True, text=True, timeout=100)
                log = res.stdout + res.stderr
                print(case, phase, log.strip(),flush=True)
                if res.returncode or "SCRIPT ERROR:" in log or "\nERROR:" in log or "BAD_SPAWN " not in log:
                    failures += 1
                    break
    return int(failures > 0)
if __name__ == "__main__":
    raise SystemExit(main())
