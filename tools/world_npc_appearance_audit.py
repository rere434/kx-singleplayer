"""Read-only cross-check of loose NPC identity, icon, and face tables. No client code is run."""
import argparse
import collections
import json
from pathlib import Path
import re
import sys

def local(root, relative):
    p = root
    for part in relative.replace("\\", "/").split("/"):
        if not part or part in (".", "..") or ":" in part:
            return None
        match = [i for i in p.iterdir() if i.name.lower() == part.lower() and not i.is_symlink()] if p.is_dir() else []
        if len(match) != 1:
            return None
        p = match[0]
    return p if p.is_file() and p.stat().st_size <= 16*1024*1024 else None

def sections(root, rel):
    p = local(root, rel)
    if not p:
        return {}
    b = p.read_bytes()
    if b"\x00" in b:
        return {}
    try:
        text = b.decode("utf-8-sig", errors="strict")
    except UnicodeError:
        text = b.decode("gb18030", errors="replace")
    found = collections.defaultdict(list)
    current = None
    for l in text.splitlines():
        l = l.strip()
        if l.startswith("[") and l.endswith("]"):
            current = {}; found[l[1:-1].lower()].append(current)
        elif current is not None and "=" in l and not l.startswith(("//", ";")):
            k,v = l.split("=",1)
            if len(k)<65:
                current.setdefault(k.strip().lower(),[]).append(v.strip())
    return found

def one(d,k):
    a=d.get(k,[])
    return a[0] if len(a)==1 else ""

def audit(root, map_id, npc_ids):
    flags=sections(root,"ini/MapFlagNPC.ini"); quests=sections(root,"ini/Questinfo.dat"); face=sections(root,"ani/NpcFace.Ani"); names=sections(root,"ini/NpcID.dat"); kinds=sections(root,"ini/NpcX.ini")
    out=[]
    for npc in npc_ids:
        f=flags.get(npc,[]);f=f[0] if len(f)==1 and one(f[0],"mapid")==map_id else {}
        xy=one(f,"pos"); anchor_names=set(); qids=set()
        for key, rr in quests.items():
            if not f or len(rr)!=1:continue
            for k in ("beginnpcid","finishnpcid"):
                ss=re.fullmatch(r"\[([^\[\] ]+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\]",one(rr[0],k))
                if not ss:continue
                n, i, mp, x, y=ss.groups()
                if (i,mp,x+","+y)==(npc,map_id,xy):anchor_names.add(n);qids.add(key)
        # None of the sampled map-marker rows has a pointer to a portrait. A numeric
        # collision against [FaceN] or [NpcX N] alone is never an appearance binding.
        explicit=one(f,"faceid");portrait=None
        if explicit and explicit.isascii() and explicit.isdecimal() and len(anchor_names)==1:
            fs=face.get("face"+explicit,[])
            link=one(fs[0],"frame0") if len(fs)==1 else ""
            if link.lower().replace("\\","/").startswith("data/npcface/") and local(root,link):
                portrait={"proof":"MapFlagNPC.FaceID → NpcFace[FaceID].Frame0", "file":link}
        out.append({"npc_id":npc,"map":map_id,"map_cell":xy or None,"quest_validated_names":sorted(anchor_names),"exact_quest_anchors":sorted(qids),"marker_icon_not_a_portrait":one(f,"ani") or None,"numeric_only_matches_ignored":{"NpcID_section":npc in names,"NpcX_section":npc in kinds,"NpcFace_section":"face"+npc in face},"verified_portrait":portrait,"verified_model":None,"verified_motion":None})
    return {"schema":"kx.npc-appearance-audit/1","rows":out,"limits":"Missing joins are unproven, not a claim no such original NPC or model exists. No name/number guessing and no renderer fallback character."}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",required=True,type=Path);p.add_argument("--map",required=True);p.add_argument("--npc",required=True,action="append")
    a=p.parse_args()
    if not a.root.is_dir() or not a.map.isascii() or not a.map.isdecimal() or any(not i.isascii() or not i.isdecimal() for i in a.npc):p.error("请输入可读本机目录和十进制地图/NPC编号")
    print(json.dumps(audit(a.root,a.map,a.npc),ensure_ascii=False,indent=2))
if __name__=="__main__":main()
