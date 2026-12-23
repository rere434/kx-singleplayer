"""Read-only bamboo DMAP/PUL audit and optional hand-measured original anchor check.

No original game image is sent anywhere. No game files, settings or saves are modified.
Python dependencies: NumPy and Pillow. Output is derived statistics/plain JSON, not a new map.
Reconstructed from the previous audit transcript, not a byte-verified restored original.
"""
import argparse
import csv
import hashlib
import io
import json
import math
from pathlib import Path
import re
import struct
import sys
from collections import Counter, deque
import numpy as np
from PIL import Image, ImageFilter

# Comparison hypotheses, not recovered original coordinate parameters.
BASELINE = (28., 14., 750., -215.)
SOURCE_SCALE_CANDIDATES = [
    ("comparison_center", (32., 16., 768., -384.)),
    ("height_border_center", (32., 16., 768., -368.)),
    ("half_cell_border_hypothesis", (32., 16., 768., -360.)),
]

def read_fixed(root, rel, cap=1 << 21):
    path = root
    for part in rel.split("/"):
        if part in ("", ".", ".."):
            raise ValueError("unsafe relative input")
        if not path.is_dir():
            raise FileNotFoundError("missing input directory")
        names = []
        for p in path.iterdir():
            names.append(p)
            if len(names)>65536:raise ValueError("input directory exceeds scan limit")
        matches = [p for p in names if p.name.casefold() == part.casefold()]
        if not matches:
            raise FileNotFoundError("missing input: " + rel)
        if len(matches) != 1 or matches[0].is_symlink():
            raise ValueError("case-ambiguous or linked input: " + rel)
        path = matches[0]
    if not path.is_file() or not path.resolve().is_relative_to(root) or path.stat().st_size > cap:
        raise ValueError("unavailable/oversized input: " + rel)
    return path.read_bytes()

def original_roots(root, supplement):
    dmap = read_fixed(root, "map/map/bamboo.dmap")
    if dmap[:8] != struct.pack("<II", 1005, 0) or len(dmap) < 284:
        raise ValueError("not supported ordinary bamboo DMAP 1005")
    if dmap[8:268].split(b"\0",1)[0].replace(b"\\",b"/").lower() != b"map/puzzle/bamboo.pul":
        raise ValueError("unexpected main puzzle")
    w,h = struct.unpack_from("<II",dmap,268)
    if (w,h)!=(44,44):
        raise ValueError("different bamboo layout; collect a separate audit")
    g=np.zeros((h,w,3),np.int32)
    checks=0
    for y in range(h):
        p=276+y*(6*w+4)
        if p+6*w+4>len(dmap):raise ValueError("truncated grid")
        c=0
        for x in range(w):
            va,s,e=struct.unpack_from("<HHh",dmap,p+6*x)
            g[y,x]=(va,s,e); c+=(s+y+1)*va+(s+x+1)*(e+2)
        checks+=int((c&0xffffffff)==struct.unpack_from("<I",dmap,p+6*w)[0])
    if checks!=h:raise ValueError("row check mismatch: refuse interpretation")
    tail=dmap[276+h*(6*w+4):]
    # Exact match to the known unprotected bamboo shape; no general binary scanning.
    layer={"verified_structure":False,"interpreted_external_comparison":False}
    if (len(tail)==588 and struct.unpack_from("<III",tail,0)==(0,1,15)
            and tail[12:272].split(b"\0",1)[0].replace(b"\\",b"/").lower()==b"sound/fallingwater01-loop.wav"
            and struct.unpack_from("<III",tail,288)==(1,0,4)
            and struct.unpack_from("<II",tail,320)==(1,8)
            and tail[328:588].split(b"\0",1)[0].replace(b"\\",b"/").lower()==b"map/puzzle/bamboo-bg.pul"):
        layer={"verified_structure":True,
               "movement_rate_raw":list(struct.unpack_from("<II",tail,300)),
               "uninterpreted_fields":list(struct.unpack_from("<III",tail,308)),
               "sound_position_raw":list(struct.unpack_from("<II",tail,272)),
               "sound_other_raw":list(struct.unpack_from("<II",tail,280)),
               "interpreted_external_comparison":True,
               "anchor_or_percentage_formula_verified":False}
    ani=read_fixed(root,"ani/bamboo.ani",1<<18).decode("ascii","strict")
    refs={}
    for m in re.finditer(r"\[Puzzle(\d+)\]\s*FrameAmount=1\s*Frame0=([^\r\n]+)",ani,re.I):
        n=int(m[1]);v=m[2].strip().replace("\\","/").lower()
        if n in refs or not re.fullmatch(r"data/map/puzzle/bamboo/(scene|bg)/01/pic[0-9]{4}\.dds",v):
            raise ValueError("duplicate or nonlocal tile reference")
        refs[n]=v
    if len(refs)!=120:raise ValueError("unexpected single-frame bamboo ANI index")
    def read_puzzle(name,kind,first,allow_missing=False):
        b=read_fixed(root,"map/puzzle/"+name,1<<16)
        if not b[:8].startswith(b"PUZZLE") or b[8:264].split(b"\0",1)[0].replace(b"\\",b"/").lower()!=b"ani/bamboo.ani":
            raise ValueError("wrong puzzle reference")
        w,h=struct.unpack_from("<II",b,264)
        if (w,h)!=(12,5) or len(b) not in (392,400):raise ValueError("wrong puzzle dimensions")
        im=Image.new("RGBA",(1536,640));present=0
        for i,n in enumerate(struct.unpack_from("<"+"H"*60,b,272)):
            if n!=first+i or not refs[n].startswith("data/map/puzzle/bamboo/"+kind+"/"):
                raise ValueError("different tile order or layer")
            path=refs[n]
            try: raw=read_fixed(root,path,1<<19)
            except FileNotFoundError:
                if supplement is None:
                    if allow_missing:continue
                    raise
                try:raw=read_fixed(supplement,"tiles/"+kind+"/dds/"+path.split("/")[-1],1<<19)
                except FileNotFoundError:
                    if allow_missing:continue
                    raise
            obj=Image.open(io.BytesIO(raw))
            if obj.size!=(128,128):raise ValueError("unexpected tile dimensions")
            im.alpha_composite(obj.convert("RGBA"),((i%12)*128,(i//12)*128));present+=1
        return im,{"magic":b[:8].rstrip(b"\0").decode(),"columns":w,"rows":h,"present":present,"expected":60}
    fg,fp=read_puzzle("bamboo.pul","scene",60)
    bg,bp=read_puzzle("bamboo-bg.pul","bg",0,True)
    mini=Image.open(io.BytesIO(read_fixed(root,"data/minimap/bamboo.jpg",1<<19)))
    if mini.size!=(450,188):raise ValueError("unexpected reference minimap")
    gm=read_fixed(root,"ini/GameMap.dat",1<<21).decode("gb18030","strict")
    record=gm.split("[202]",1)[1].split("\r\n[",1)[0]
    ff=read_fixed(root,"ini/GroundEffect.ini",1<<18).decode("gb18030","strict")
    if not ("PuzzleGridSize=128" in record and "File=map/map/bamboo.DMap" in record and "Oblique=-30" in record and "1.0.0=mouse-grass" in ff and "10.2.350=mouse-dimple" in ff and "jumpfall_water" in ff):
        raise ValueError("could not corroborate map/layer and ground labels")
    return fg,bg,mini,g,{"DMAP_version":1005,"dimensions":[44,44],"rows_matching_checksum":checks,"logical_map":202,"puzzle_grid_pixels":128,"oblique_raw":-30,"puzzle":[bp,fp],"tail":layer,"DMAP_sha256":hashlib.sha256(dmap).hexdigest(),"no_cell_rule_changes":True}

def visible_masks(fg):
    r,g,b,a=np.asarray(fg,dtype=np.int32).transpose(2,0,1)
    def stable(mask):
        return np.asarray(Image.fromarray(mask.astype("uint8")*255).filter(ImageFilter.BoxBlur(4)))>194
    return stable((g>r+20)&(b>r+32)&(b>g*.83)&(a>230)),stable(a<40),stable((g>r+12)&(g>b+23)&(a>230))

def examine(fg,grid):
    W,S,L=visible_masks(fg)
    y,x=np.indices((44,44))
    u=(x-y).ravel();v=(x+y).ravel();c=grid.reshape(-1,3)
    grass=(c[:,0]==0)&(c[:,1]==1);water=c[:,1]==10;open_=c[:,0]==0
    rows={(int(a),int(b),int(d)):int(n) for (a,b,d),n in Counter(map(tuple,c)).items()}
    open_land=open_&~water
    component={(22,22)};q=deque(component)
    while q:
        a,b=q.popleft()
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
            n=(a+dx,b+dy)
            if 0<=n[0]<44 and 0<=n[1]<44 and open_land[n[1]*44+n[0]] and n not in component:component.add(n);q.append(n)
    train=(u>=-7)&(u<=12)&(v>=37)&(v<=54)
    holdout={"west_upper":(u<=-8)&(v<=44),"west_lower":(u<=-8)&(v>=45),
             "rear":(u>=-7)&(v<=36),"east_bank":(u>=13)&(v>=37),
             "bottom_center":(u>=-7)&(u<=12)&(v>=55)}
    def sample(cand):
        sx,sy,ox,oy=cand
        px=np.rint(ox+sx*u).astype(int);py=np.rint(oy+sy*v).astype(int)
        inside=(px>=0)&(px<1536)&(py>=0)&(py<640)
        xx=np.clip(px,0,1535);yy=np.clip(py,0,639)
        wet=inside&W[yy,xx];sky=inside&S[yy,xx];land=inside&L[yy,xx]
        return grass&(wet|sky|~inside),water&wet,open_&sky,grass&~inside,wet,sky,land
    def counts(name,cand):
        bad,wet_hits,sky_open,out,ww,ss,ll=sample(cand)
        i=20*44+34
        return {"name":name,"params":list(cand),
            "grass_mismatch":[int(bad.sum()),int(grass.sum())],
            "water_cyan":[int(wet_hits.sum()),int(water.sum())],
            "accessible_on_transparency":[int(sky_open.sum()),int(open_.sum())],
            "grass_outside":int(out.sum()),
            "cell_34_20":{"pixel":[cand[2]+14*cand[0],cand[3]+54*cand[1]],"stable_cyan":bool(ww[i]),"stable_green":bool(ll[i]),"stable_transparent":bool(ss[i])},
            "holdout":{k:{"grass_mismatch":[int((bad&r).sum()),int((grass&r).sum())],
                          "water_cyan":[int((wet_hits&r).sum()),int((water&r).sum())]} for k,r in holdout.items()}}
    # Fit ONLY centre; counts in the five other regions are unobserved by this objective.
    fits=[];wt=int((water&train).sum())
    for sx in range(24,35):
        for ox in range(704,833,8):
            for oy in range(-416,-95,8):
                p=(sx,sx/2,ox,oy);bad,hits,*_=sample(p)
                b=int((bad&train).sum());q=int((hits&train).sum())
                fits.append((b+1.5*(wt-q),b,q,p))
    fits.sort()
    candidates=[counts("current_local_projection",BASELINE)]
    candidates.extend(counts(name,c) for name,c in SOURCE_SCALE_CANDIDATES)
    candidates.extend(counts("central_only_fit_"+str(i+1),f[3]) for i,f in enumerate(fits[:3]))
    pts=[tuple(map(int,c[20*44+34])),tuple(map(int,fg.getpixel((1142,541))))]
    elevated=c[:,2]==1000
    bounds=([[int(u[elevated].min()),int(u[elevated].max())],[int(v[elevated].min()),int(v[elevated].max())]]
            if elevated.any() else None)
    return {"triplet_counts":{",".join(map(str,k)):v for k,v in rows.items()},
        "raw_accessible":int(open_.sum()),"excluding_water":int(open_land.sum()),"spawn_connected":len(component),
        "cell_34_20_triplet":pts[0],"current_cell_34_20_RGBA":pts[1],
        "elevation_1000_bounds_uv":bounds,
        "method":"9x9 high-confidence cyan/alpha/green pixel heuristics, not authoritative collision or a source coordinate fit. Central-only score excludes all reported holdout regions.",
        "central_fit_top3": [{"score":s,"grass_mismatch":b,"water_matches":q,"params":list(p)} for s,b,q,p in fits[:3]],
        "candidates":candidates,"decision":"uncalibrated: do not change production projection or collision"}

def fit_anchors(points,space="screen",tol=4.):
    """No inferred screenshot registration: screen-space points from one unchanged camera only."""
    if space not in ("screen","picture") or not math.isfinite(tol) or not 1<=tol<=12:raise ValueError("invalid anchor space/tolerance")
    if not 2<=len(points)<=32:raise ValueError("need 2–32 independent coordinates")
    a=np.asarray(points,dtype=float)
    if a.shape!=(len(points),4) or not np.isfinite(a).all() or (a[:,:2]<0).any() or (a[:,:2]>=44).any() or (a[:,:2]!=np.floor(a[:,:2])).any() or (a[:,2:]<0).any() or (a[:,2:]>=20000).any() or len(set(map(tuple,a[:,:2])))!=len(points):
        raise ValueError("invalid or duplicate cell and pixel anchor")
    if space=="picture" and (a[:,2:]>=np.array([1536,640])).any():raise ValueError("picture anchors outside the 1536×640 source pixel bounds")
    def fit(rows):
        u=rows[:,0]-rows[:,1];v=rows[:,0]+rows[:,1]
        if np.ptp(u)<3 or np.ptp(v)<3:return None
        sx,ox=np.linalg.lstsq(np.column_stack((u,np.ones(len(rows)))),rows[:,2],rcond=None)[0]
        sy,oy=np.linalg.lstsq(np.column_stack((v,np.ones(len(rows)))),rows[:,3],rcond=None)[0]
        if not 0<sx<=500 or not 0<sy<=500:return None
        return [float(sx),float(sy),float(ox),float(oy)]
    def predict(row,p):return np.asarray([p[2]+(row[0]-row[1])*p[0],p[3]+(row[0]+row[1])*p[1]])
    combined=fit(a)
    report={"space":space,"count":len(points),"tolerance_pixels":tol,"fitted":[round(x,5) for x in combined] if combined else None,
            "parameter_order":["half_width","half_height","origin_x","origin_y"],"leave_one_out":[],"safe_to_apply":False,
            "note":"No save, map, or project change. Screen space is not puzzle pixel space; unknown camera zoom and offset cannot be recovered from it." if space=="screen" else "Input pixels must be registered to the unscaled 1536x640 picture; results are diagnostic only."}
    if combined is None:report["status"]="insufficient_spread_or_axis_mismatch";return report
    if len(points)==2:report["status"]="two_points_no_independent_validation";return report
    errors=[];missing=0
    for i,r in enumerate(a):
        p=fit(np.delete(a,i,axis=0))
        e=None if p is None else float(np.linalg.norm(predict(r,p)-r[2:]))
        if e is None:missing+=1
        else:errors.append(e)
        report["leave_one_out"].append({"cell":[int(x) for x in r[:2]],"error_pixels":round(e,4) if e is not None else None})
    report["status"]=("inconsistent" if any(e>tol for e in errors) else
        "insufficient_independent_spread" if missing else
        "small_screen_candidate_not_map_calibration" if space=="screen" else "small_registered_candidate_needs_more_landmarks")
    return report

def parse_anchors(path):
    if path.is_symlink() or not path.is_file() or path.stat().st_size>8192:raise ValueError("invalid anchor CSV")
    with path.open(encoding="utf-8-sig",newline="") as f:
        rd=csv.DictReader(f)
        names=["cell_x","cell_y","foot_x","foot_y"]
        if rd.fieldnames!=names:raise ValueError("CSV columns: "+",".join(names))
        points=[]
        for r in rd:
            if set(r)!=set(names) or len(points)>=32 or any(r[k] is None for k in names):raise ValueError("invalid anchor row count/columns")
            points.append([float(r[k]) for k in names])
    return points

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",type=Path);p.add_argument("--supplement",type=Path)
    p.add_argument("--anchors",type=Path);p.add_argument("--anchor-space",choices=("screen","picture"),default="screen")
    p.add_argument("--tolerance",type=float,default=4.)
    a=p.parse_args()
    if a.root is None and a.anchors is None:p.error("provide --root and/or --anchors")
    if not math.isfinite(a.tolerance) or not 1<=a.tolerance<=12:p.error("tolerance must be 1–12 pixels")
    result={}
    if a.root is not None:
        fg,bg,mini,grid,meta=original_roots(a.root.resolve(strict=True),a.supplement.resolve(strict=True) if a.supplement else None)
        if meta["puzzle"][0]["present"]==60:
            composite=Image.alpha_composite(bg,fg).convert("RGB").resize(mini.size,Image.Resampling.LANCZOS)
            diff=np.abs(np.asarray(composite,dtype=np.int16)-np.asarray(mini.convert("RGB"),dtype=np.int16))
            meta["static_minimap_mean_absolute_rgb_error"]=round(float(diff.mean()),3)
            meta["static_minimap_quadrant_error"]=[round(float(q.mean()),3) for q in (diff[:94,:225],diff[:94,225:],diff[94:,:225],diff[94:,225:])]
        result["source"]=meta;result["projection"]=examine(fg,grid)
    if a.anchors is not None:result["anchors"]=fit_anchors(parse_anchors(a.anchors),a.anchor_space,a.tolerance)
    print(json.dumps(result,ensure_ascii=False,indent=2))

if __name__=="__main__":
    try:main()
    except (ValueError,KeyError,IndexError,OSError,UnicodeError,struct.error) as e:
        print(json.dumps({"error":str(e)},ensure_ascii=False),file=sys.stderr)
        sys.exit(2)
