"""Exercise an earned local slot. Child works only on a read-only input copy."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for opt in ("asset-root", "fx-cache", "slot", "godot"):
        parser.add_argument("--" + opt, required=True, type=Path)
    parser.add_argument("--supplement-root", type=Path, help="Optional original map supplement.")
    args = parser.parse_args()
    extra = []
    if args.supplement_root:
        supplement = args.supplement_root.resolve(strict=True)
        if not supplement.is_dir():
            parser.error("Invalid map supplement folder.")
        extra = ["--supplement-root=" + str(supplement)]
    slot = args.slot.resolve(strict=True)
    project = Path(__file__).resolve().parents[2]
    if not slot.is_file() or slot.stat().st_size > 64 * 1024 * 1024:
        parser.error("Expected a player slot smaller than 64 MiB.")
    game = args.godot.resolve(strict=True)
    assets = args.asset_root.resolve(strict=True)
    cache = args.fx_cache.resolve(strict=True)
    if not game.is_file() or not assets.is_dir() or not cache.is_dir():
        parser.error("Missing executable, resource root or FX cache folder.")
    digest = hashlib.sha256(slot.read_bytes()).hexdigest()
    with tempfile.TemporaryDirectory(prefix="kx-ghost-media-") as base:
        home = Path(base).resolve()
        data = home / "data"
        for d in (data, home / "cache", home / "config"):
            d.mkdir()
        target = data / "KXOfflineRPG"
        target.mkdir()
        shutil.copyfile(slot, target / "slot-01.json")
        env = dict(os.environ, HOME=str(home), XDG_DATA_HOME=str(data),
                   XDG_CACHE_HOME=str(home / "cache"), XDG_CONFIG_HOME=str(home / "config"),
                   APPDATA=str(data), LOCALAPPDATA=str(data), KX_PRESENTATION_MODE="native",
                   KX_GHOST_MEDIA_HOME=str(home), KX_FX_CACHE=str(cache))
        # Do not rely on redirectable per-OS application-data folders. The
        # Godot script independently refuses to instantiate the game UI
        # unless its resolved user slot is physically inside this temp root.
        r = subprocess.run([str(game), "--headless", "--audio-driver", "Dummy",
                            "--log-file", str(home / "godot.log"), "--path", str(project), "--script",
                            "res://tests/fx/shura_ghost_revival_live.gd",
                            "--", "--asset-root=" + str(assets), "--fx-cache=" + str(cache), *extra],
                           env=env, timeout=600, check=False, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, encoding='utf-8', errors='replace')
        print(r.stdout, end='')
        receipts = [ln.split(' ', 1)[1] for ln in r.stdout.splitlines()
                    if ln.startswith('GHOST_LIVE_MEDIA ')]
        if len(receipts) != 1:
            print('ERROR: Godot did not produce exactly one completed audit.', file=sys.stderr)
            return 2
        result = json.loads(receipts[0])
        if r.returncode == 0 and result.get('status') != 'PASS':
            print('ERROR: cannot report success without a real positive receipt.', file=sys.stderr)
            return 2
    if hashlib.sha256(slot.read_bytes()).hexdigest() != digest:
        print("ERROR: input slot changed independently during the diagnostic.")
        return 2
    return r.returncode


if __name__ == "__main__":
    raise SystemExit(main())
