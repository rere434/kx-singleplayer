#!/usr/bin/env python3
"""Isolated invented ID fixture only. Never creates or edits files in the player's source."""
from pathlib import Path
import argparse,os,subprocess,tempfile
from egg_auto_admission import P,make_fixture,ordinary,put
def main():
    p=argparse.ArgumentParser();p.add_argument("--asset-root",required=True,type=Path);p.add_argument("--godot",required=True,type=Path);x=p.parse_args();src=x.asset_root.resolve(strict=True)
    with tempfile.TemporaryDirectory(prefix="kx-offer-readonly-fixture-") as tmp:
        t=Path(tmp)
        for kind in ("one_missing","no_bridge_file","bad_dds","zero_hp","ambiguous","no_item_file","duplicate_face"):
            r=t/kind;make_fixture(src,r)
            put(r,"ani/EudemonFace.ani",b"[Face400]\r\nFrameAmount=1\r\nFrame0=data/eudemonface/00400.dds\r\n")
            rel="data/eudemonface/00400.dds";put(r,rel,ordinary(src,rel).read_bytes())
            if kind=="one_missing":(r/"c3/monster/400/520.c3").unlink()
            if kind=="no_bridge_file":(r/"ini/SynPetEgg.ini").unlink()
            if kind=="bad_dds":put(r,rel,b"this is not an image")
            if kind=="zero_hp":
                f=(r/"ini/EudemonType.ini").read_bytes().split(b"\t");f[2]=f[3]=b"0";put(r,"ini/EudemonType.ini",b"\t".join(f))
            if kind=="ambiguous":
                h=r/"ini/SynPetEgg.ini";h.write_bytes(h.read_bytes()+b"bad\t1\t150\t908070601\r\n")
            if kind=="duplicate_face":
                h=r/"ani/EudemonFace.ani";h.write_bytes(h.read_bytes()+b"[Face400]\r\n")
            if kind=="no_item_file":(r/"ini/sdb_tsv/ItemType.tsv").unlink()
        env=dict(os.environ,HOME=tmp,XDG_DATA_HOME=str(t/"userdata"),XDG_CACHE_HOME=str(t/"cache"),XDG_CONFIG_HOME=str(t/"cfg"))
        return subprocess.run([str(x.godot.resolve(strict=True)),"--headless","--path",str(P),"--script","res://tests/egg_offer_audit_variants.gd","--",tmp],env=env,timeout=150).returncode
if __name__=="__main__":raise SystemExit(main())
