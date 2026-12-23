"""Optional integration check with an owner's supplied readable magic_100008_role.
Reparse authentic curves twice; generated test DDS are deliberately plain markers,
never published, used in the game or represented as recovered art.
"""
import collections
import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from fx_baker import c3

def audit(src):
    from PIL import Image
    assert src.is_dir() and src.name.lower() == "magic_100008_role"
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        group = root / "magic_100008_role"
        out = root / "out"
        out.mkdir(); group.mkdir()
        for file in src.iterdir():
            if file.is_file() and not file.is_symlink() and file.suffix.casefold() in (".c3",".dds"):
                shutil.copyfile(file, group / file.name)
        c3.ROOT = root
        c3.OUT = out
        before = c3.run(group.name,group)
        assert not before["errors"] and len(before["layers"]) == 31
        gap = {l["key"]:l["textureSourceName"].casefold() for l in before["layers"] if not l["texture"]}
        assert collections.Counter(gap.values()) == {"1.tga":1,"7.tga":4}, "expects the supplied partial example (not a future complete export)"
        # No colour or silhouette inferred; these are temporary binding fixtures.
        for name in ("1.DDS","7.DDS"):
            Image.new("RGBA",(4,4),(0,0,0,0)).save(group/name,format="DDS")
        after = c3.run(group.name,group)
        assert len(after["layers"])==len(before["layers"]) and after["missingTextures"]==0
        upgrade=[]
        for a,b in zip(before["layers"],after["layers"]):
            assert a["key"]==b["key"]
            if b["key"] in gap:
                assert b["binding"]=="embedded basename + same effect directory"
            elif b["texture"] != a["texture"]:
                assert "inferred" in a["binding"] and b["binding"] == "embedded basename + same effect directory"
                upgrade.append(b["key"])
        assert upgrade == ["p29"], upgrade
        print("C3_100008: original 26/31 material-bound; supplied source with two synthetic same-name DDS binds remaining five; 25 unaffected and one previously inferred particle upgraded to its explicit texture name; this does not recover original images.")
if __name__=="__main__":
    if len(sys.argv)!=2:raise SystemExit("usage: python test_100008_sources.py PATH/TO/magic_100008_role")
    audit(Path(sys.argv[1]))
