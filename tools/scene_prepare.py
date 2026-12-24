"""Bake ONLY exact local DMAP type-19 scene group candidates, using recorded mesh/particle frames.
This is independent of combat effects.json. Source files and original client art are never modified.
"""
from __future__ import annotations
import argparse, collections, gzip, csv, hashlib, json, math, os, re, stat, struct, sys, tempfile, ctypes, subprocess, shutil
from pathlib import Path
from PIL import Image
import numpy as np
from fx_baker import c3

SCHEMA = "kx.local.scene-effects/1"
BINDING = "unique_same_name_scene_directory+embedded_texture_basename"
KEY = re.compile(r"[a-z_][a-z0-9_]{0,63}\Z", re.ASCII)
COMP = re.compile(r"[A-Za-z0-9_.+-]{1,120}\Z", re.ASCII)
DEFAULT_MAPS = ["bamboo", "southgate", "hou-pk01", "5topure05-01"]
KINDS = {".c3", ".dds"}
MAX_SIDE, MAX_FRAMES, MAX_ART = 4096, 900, 64 << 20
_raster = None
POLICY = "isometric XY and negative-Z-up; local alpha-over, facing particle billboards; no original scene renderer or blending verified"

def linked(p):
    s = p.stat(follow_symlinks=False)
    return stat.S_ISLNK(s.st_mode) or bool(getattr(s, "st_file_attributes", 0) & 0x400)

def physical_root(p):
    p = Path(os.path.abspath(p))
    for q in [*reversed(p.parents), p]:
        if (q.exists() or q.is_symlink()) and linked(q): raise ValueError("linked path: " + str(q))
    return p

def child(base, name):
    options = [q for q in base.iterdir() if q.name.casefold() == name.casefold()] if base.is_dir() else []
    if len(options) > 1 or (options and linked(options[0])): raise ValueError("ambiguous/linked component: " + name)
    return options[0] if options else None

def resolve(base, parts):
    for part in parts:
        base = child(base, part) if base else None
    return base

def identity(p, base, cap=MAX_ART):
    before = p.stat(follow_symlinks=False)
    if linked(p) or not stat.S_ISREG(before.st_mode) or before.st_size > cap: raise ValueError("non-ordinary/oversized source")
    h = hashlib.sha256()
    with p.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""): h.update(block)
    after = p.stat(follow_symlinks=False)
    if linked(p) or any(getattr(before,k) != getattr(after,k) for k in ("st_size","st_mtime_ns","st_ctime_ns","st_ino","st_dev")): raise ValueError("source changed while reading")
    return {"path":p.relative_to(base).as_posix(),"size":after.st_size,"sha256":h.hexdigest()}

def map_keys(root, ids):
    report, keys = {}, collections.Counter()
    for name in ids:
        if not COMP.fullmatch(name) or name in (".",".."): raise ValueError("bad map id")
        f = resolve(root, ("map", "map", name+".dmap"))
        if not f:
            report[name]={"state":"source_map_missing","placements":0}; continue
        receipt = identity(f,root,256<<20)
        row = {**receipt, "state":"unsupported_object_layout","placements":0,"keys":{}}
        report[name] = row
        b = f.read_bytes()
        if len(b)<276 or struct.unpack_from("<I",b)[0]!=1005: continue
        w,h=struct.unpack_from("<II",b,268)
        p=276+(6*w+4)*h
        if not (0<w<=8192 and 0<h<=8192 and w*h<=4000000 and p+8<=len(b)): continue
        marker,n=struct.unpack_from("<II",b,p);p+=8
        if marker!=0 or n>30000:continue
        own=collections.Counter(); good=True
        for _ in range(n):
            if p+4>len(b):good=False;break
            kind=struct.unpack_from("<I",b,p)[0];width={4:424,15:280,19:100}.get(kind,0)
            if not width or p+width>len(b):good=False;break
            if kind==19:
                raw=b[p+4:p+68]
                try: k=raw[:raw.index(b"\0")].decode("ascii").lower()
                except (UnicodeError,ValueError):good=False;break
                if not KEY.fullmatch(k) or not all(map(math.isfinite,struct.unpack_from("<6f",b,p+76))):good=False;break
                own[k]+=1
            p+=width
        if good and p+4<=len(b) and struct.unpack_from("<I",b,p)[0]<=4096 and identity(f,root,256<<20)==receipt:
            row.update(state="typed",placements=sum(own.values()),keys=dict(sorted(own.items())))
            keys.update(own)
    return report, keys

def scene_dirs(root, keys):
    q=resolve(root,("c3","effect","scene")); found=collections.defaultdict(list); inspected=0
    if not q:return found
    stack=[q]
    while stack:
        path=stack.pop(); local=collections.defaultdict(list)
        for f in path.iterdir():
            inspected+=1
            if inspected>250000:raise ValueError("scene tree exceeds scan limit")
            local[f.name.casefold()].append(f)
        for vs in local.values():
            if len(vs)>1 or any(linked(v) for v in vs):
                # Never allow a seemingly unique candidate from an incomplete search.
                raise ValueError("ambiguous/linked scene path: "+str(vs[0]))
            v=vs[0]
            if v.is_dir():
                if v.name.casefold() in keys:found[v.name.casefold()].append(v)
                stack.append(v)
    return found

def manifest(root,keys):
    path=resolve(root,("_manifest","manifest_full.tsv.gz")); out=collections.defaultdict(dict)
    if path is None:return out
    if path.stat().st_size>32<<20:raise ValueError("oversize source manifest")
    seen=0
    with gzip.open(path,"rt",encoding="utf-8-sig",newline="") as f:
        def bounded():
            nonlocal seen
            while True:
                q=f.readline(8193)
                if not q:return
                seen+=len(q)
                if len(q)>8192 or seen>100<<20:raise ValueError("oversize source manifest rows")
                yield q
        for row in csv.DictReader(bounded(),delimiter="\t"):
            name=row["path"].replace("\\","/").casefold();parts=name.split("/")
            if name.startswith("c3/effect/scene/") and len(parts)>=5 and parts[-2] in keys and Path(name).suffix in KINDS:
                if not all(COMP.fullmatch(v) and v not in (".","..") for v in parts):raise ValueError("bad source manifest path")
                size=int(row["size_bytes"])
                if name in out[parts[-2]] or not 0<size<=MAX_ART:raise ValueError("bad/ambiguous source manifest row")
                out[parts[-2]][name]=size
    return out

def project(pos):
    p=np.asarray(pos)
    return np.stack(((p[...,0]-p[...,1])*.70710678,(p[...,0]+p[...,1])*.35355339+p[...,2]*.8660254),-1)

def use_raster(path):
    global _raster
    lib=ctypes.CDLL(str(path))
    ptr=ctypes.c_void_p;int_=ctypes.c_int
    lib.scene_blend.argtypes=[ptr,int_,int_,ptr,ptr,ptr,int_,ptr,int_,int_,ctypes.c_float,int_]
    lib.scene_blend.restype=None
    _raster=lib

def blend(dst, xy, uv, tri, tex, alpha, wrap=True):
    if _raster is not None:
        x=np.ascontiguousarray(xy,dtype="f4");u=np.ascontiguousarray(uv,dtype="f4")
        t=np.ascontiguousarray(tri,dtype="i4");image=np.ascontiguousarray(tex,dtype="u1")
        h,w=dst.shape[:2];th,tw=image.shape[:2]
        _raster.scene_blend(dst.ctypes.data,w,h,x.ctypes.data,u.ctypes.data,t.ctypes.data,len(t),image.ctypes.data,tw,th,float(alpha),int(wrap))
        return
    return blend_portable(dst,xy,uv,tri,tex,alpha,wrap)

def blend_portable(dst, xy, uv, tri, tex, alpha, wrap=True):
    """Local alpha-over (not the original D3D render state). Coordinates and UV are real source samples."""
    h,w=dst.shape[:2]; th,tw=tex.shape[:2]
    for ids in tri:
        v=xy[ids];a,b,c=v;ab=b-a;ac=c-a
        det=ab[0]*ac[1]-ac[0]*ab[1]
        if abs(det)<1e-5:continue
        x0,y0=np.maximum(np.floor(v.min(0)),0).astype(int)
        x1,y1=np.minimum(np.ceil(v.max(0)),[w-1,h-1]).astype(int)
        if x1<x0 or y1<y0:continue
        yg,xg=np.mgrid[y0:y1+1,x0:x1+1];x=xg+.5-a[0];y=yg+.5-a[1]
        p=(x*ac[1]-y*ac[0])/det;q=(ab[0]*y-ab[1]*x)/det;r=1-p-q
        ok=(r>=0)&(p>=0)&(q>=0)
        if not ok.any():continue
        st=r[ok,None]*uv[ids[0]]+p[ok,None]*uv[ids[1]]+q[ok,None]*uv[ids[2]]
        st=(st%1 if wrap else np.clip(st,0,1))*[tw-1,th-1]
        ix,iy=np.rint(st).astype(np.int32).T
        val=tex[iy,ix]/255.; al=(val[:,3,None]*np.clip(alpha,0.,1.))
        old=dst[yg[ok],xg[ok]]
        dst[yg[ok],xg[ok]]=np.concatenate([val[:,:3]*al+old[:,:3]*(1-al),al+old[:,3,None]*(1-al)],1)

def art(key, d, root, local, cache, ppu, fps):
    # Parser's old same-number fallback is *not* an authorized scene binding.
    # The intermediate lives only in a fresh private temp dir.
    with tempfile.TemporaryDirectory(prefix="kx-scene-c3-") as tmp:
        c3.ROOT=root;c3.OUT=Path(tmp)
        data=c3.run(key,d)
        layers=data["layers"]
        bindings=[{"model":x["source"],"texture":x.get("texture"),"binding":x.get("binding"),"format":x["type"],"frames":x["frames"]} for x in layers]
        result={"bindings":bindings,"source_errors":data["errors"],"unbound":data["unboundChunks"],"camera_tracks_not_applied":len(data.get("cameraTracks",[])),"source_frames":data["frames"]}
        # Unsupported data cannot silently disappear from a supposedly ready group.
        if data["errors"] or data["unboundChunks"] or any(x["type"] not in ("mesh","particles") for x in layers):
            return {**result,"status":"unsupported_or_bad_data"}
        if not layers or any(not x.get("texture") or x.get("binding")!="embedded basename + same effect directory" for x in layers):
            return {**result,"status":"missing_or_unproven_material"}
        n=data["frames"]
        if not 1<=n<=MAX_FRAMES:return {**result,"status":"frame_budget_exceeded"}
        # A faulty or unexpectedly dense effect must not block the user's launcher.
        triangles=sum(l.get("triangles",0)*l["frames"]+2*l.get("particleSamples",0) for l in layers)
        if triangles>2_000_000:return {**result,"status":"draw_budget_exceeded"}
        with np.load(Path(tmp)/(key+".npz"),allow_pickle=False) as a: arrays={k:a[k] for k in a.files}
        lo=np.array([0.,0.]);hi=lo.copy();parts=[]
        for l in layers:
            k=l["key"]; xy=project(arrays[k+"_pos"])*ppu; shape=l["type"]
            if not np.isfinite(xy).all():return {**result,"status":"bad_geometry"}
            if xy.size:
                pts=xy.reshape(-1,2)
                if shape=="particles":
                    size=np.abs(arrays[k+"_size"])*ppu/2
                    lower=pts-size[:,None];upper=pts+size[:,None]
                else:lower=upper=pts
                lo=np.minimum(lo,lower.min(0));hi=np.maximum(hi,upper.max(0))
            # Authored STEP gives two actual texture increments. Their use per
            # recorded frame is a local presentation convention, not proof of
            # client update cadence. Unknown discrete draw/texture-index tracks
            # remain hard blockers; no source layers are silently left out.
            if shape=="mesh":
                step=l.get("uvStepRaw",[0.,0.])
                if l.get("textureKeyValues") or l.get("drawKeys",0)>0 or len(step)!=2 or not all(math.isfinite(v) and abs(v)<=1. for v in step):
                    return {**result,"status":"unsupported_mesh_tracks"}
            tex_path=root/l["texture"]
            if shape=="mesh" and not np.isfinite(arrays[k+"_uv"]).all():
                return {**result,"status":"bad_uv"}
            if tex_path not in local or tex_path.parent!=d or tex_path.suffix.casefold()!=".dds":raise ValueError("unexpected material path")
            with Image.open(tex_path) as im:
                if im.width*im.height>16_777_216 or im.width>4096 or im.height>4096:raise ValueError("oversize DDS")
                tex=np.asarray(im.convert("RGBA")).copy()
            parts.append((l,xy,tex))
        if not np.isfinite([lo,hi]).all() or np.max(hi-lo)>4096:return {**result,"status":"projection_budget_exceeded"}
        lo=np.floor(lo-2);hi=np.ceil(hi+2);world=hi-lo
        # Keep full sequence and the actual model origin; uniformly reduce raster density
        # to fit one bounded atlas rather than crop, recenter, or discard tracks.
        cols=min(n,max(1,math.ceil(math.sqrt(n*world[1]/world[0]))));rows=math.ceil(n/cols)
        raster=min(1.,256/max(world),MAX_SIDE/(cols*world[0]),MAX_SIDE/(rows*world[1]))
        cw=max(1,int(math.floor(world[0]*raster)));ch=max(1,int(math.floor(world[1]*raster)))
        if cw*cols>MAX_SIDE or ch*rows>MAX_SIDE:return {**result,"status":"projection_budget_exceeded"}
        atlas=Image.new("RGBA",(cw*cols,ch*rows));visible=0
        scale=np.array([cw/world[0],ch/world[1]])
        quad=np.array([[-.5,-.5],[.5,-.5],[.5,.5],[-.5,.5]])
        uvq=np.array([[0.,0.],[1.,0.],[1.,1.],[0.,1.]])
        triq=[[0,1,2],[0,2,3]]
        for f in range(n):
            dst=np.zeros((ch,cw,4),dtype=np.float32)
            for l,xy,tex in parts:
                if f>=l["frames"]:continue # no fabricated samples past the recorded layer
                k=l["key"]
                if l["type"]=="mesh":
                    du,dv=l.get("uvStepRaw",[0.,0.])
                    uv=arrays[k+"_uv"]+np.array([du,-dv])*f # C3 source V was flipped in the reader
                    blend(dst,(xy[f]-lo)*scale,uv,arrays[k+"_tri"],tex,arrays[k+"_alpha"][f])
                else:
                    i,j=arrays[k+"_offsets"][f:f+2]
                    for pos,sz in zip(xy[i:j],arrays[k+"_size"][i:j]):
                        if sz>0:blend(dst,(pos-lo+quad*float(sz)*ppu)*scale,uvq,triq,tex,1.,False)
            a=dst[:,:,3];rgb=dst[:,:,:3]/np.maximum(a[:,:,None],1e-8)
            px=np.rint(np.clip(np.dstack((rgb,a)),0,1)*255).astype("uint8")
            if np.any(px[:,:,3]>0):visible+=1
            atlas.paste(Image.fromarray(px,"RGBA"),(f%cols*cw,f//cols*ch))
        if not visible:return {**result,"status":"no_renderable_material"}
        # Compare actual source identities before publishing ANY ready atlas.
        if [identity(x,root) for x in local]!=[local[x] for x in local]:raise ValueError("scene source changed during bake")
        # Output path is derived from a strict ASCII key and validated separate cache.
        path=cache/"atlases"/(key+".webp")
        fd,tmpname=tempfile.mkstemp(prefix=key+"-",suffix=".webp",dir=path.parent);os.close(fd)
        staging=Path(tmpname)
        try:
            atlas.save(staging,format="WEBP",lossless=True,method=3)
            meta=identity(staging,cache)
            os.replace(staging,path)
        finally:
            if staging.exists():staging.unlink()
        return {**result,"status":"ready","src":"atlases/"+key+".webp","sha256":meta["sha256"],"cellW":cw,"cellH":ch,"cols":cols,"frames":n,"fps":fps,"duration":n/fps,"anchor":(-lo/world).tolist(),"map_width":float(world[0]),"map_height":float(world[1]),"visible_frames":visible,
                "binding":BINDING,"projection":{"pixels_per_unit":ppu,"convention":POLICY,"timing":"local FPS, original scene clock and render states unverified","uv_step":"authored STEP increments, local per-recorded-frame cadence"}}

def default_cache():
    if os.environ.get("KX_SCENE_FX_CACHE"):return Path(os.environ["KX_SCENE_FX_CACHE"])
    if os.name=="nt":home=Path(os.environ.get("APPDATA",str(Path.home()/"AppData/Roaming")))
    elif sys.platform=="darwin":home=Path.home()/"Library/Application Support"
    else:home=Path(os.environ.get("XDG_DATA_HOME",str(Path.home()/".local/share")))
    return home/"KXOfflineRPG"/"kx_scene_fx"

def main(argv=None):
    # Windows/default no-compiler environments remain fully portable, with
    # the same source-frame data and alpha-over rule.
    global _raster
    _raster=None
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--root",type=Path,required=True)
    p.add_argument("--cache",type=Path,default=default_cache(),help="Separate local cache; KX_SCENE_FX_CACHE or user://kx_scene_fx")
    p.add_argument("--maps",nargs="+",default=DEFAULT_MAPS)
    p.add_argument("--pixels-per-unit",type=float,default=.5)
    p.add_argument("--fps",type=float,default=30.)
    p.add_argument("--portable",action="store_true",help="Use NumPy only; no local C++ compiler")
    a=p.parse_args(argv)
    try:
        root=physical_root(a.root);cache=physical_root(a.cache);project_root=Path(__file__).resolve().parents[1]
        if not root.is_dir() or any(cache==q or cache in q.parents or q in cache.parents for q in (root,project_root)):raise ValueError("cache and original source/project must not overlap")
        if not (.05<=a.pixels_per_unit<=4 and 1<=a.fps<=60):raise ValueError("local projection/timing outside safe range")
        if cache.exists() and (cache/"effects.json").exists():raise ValueError("use a separate scene cache, not combat cache")
        maps,keys=map_keys(root,list(dict.fromkeys(a.maps)))
        dirs=scene_dirs(root,keys);wanted=manifest(root,keys)
        physical_root(cache/"atlases");physical_root(cache/"scene_effects.json");cache.mkdir(parents=True,exist_ok=True);(cache/"atlases").mkdir(exist_ok=True)
        if dirs and os.name=="posix" and not a.portable and shutil.which("c++"):
            try:
                with tempfile.TemporaryDirectory(prefix="kx-scene-raster-") as tmp:
                    out=Path(tmp)/"scene.so"
                    native=Path(__file__).with_name("fx_baker")/"scene_raster.cpp"
                    subprocess.run(["c++","-std=c++17","-O3","-shared","-fPIC",str(native),"-o",str(out)],check=True,timeout=60)
                    use_raster(out)
            except (OSError,subprocess.SubprocessError):_raster=None
        groups={}
        for key,n in sorted(keys.items()):
            paths=dirs[key]; expectation=wanted[key]; row={"placements":n,"manifest_count":len(expectation)}
            if len(paths)>1:
                groups[key]={**row,"status":"ambiguous_scene_group"};continue
            if not paths:
                groups[key]={**row,"status":"source_group_missing","missing_listed":sorted(expectation)};continue
            d=paths[0];row["source_dir"]=d.relative_to(root).as_posix()
            if len(d.relative_to(root).parts) not in (4,5):
                groups[key]={**row,"status":"unsupported_scene_directory_depth"};continue
            actual={q:identity(q,root) for q in sorted(d.iterdir()) if q.suffix.casefold() in KINDS and q.is_file()}
            row["sources"]=list(actual.values())
            exact={v["path"].casefold():v["size"] for v in actual.values()}
            if sum(exact.values())>MAX_ART or len(actual)>256 or any(not COMP.fullmatch(x) for q in actual for x in q.relative_to(root).parts):
                groups[key]={**row,"status":"asset_budget_or_path"};continue
            if (expectation and set(expectation)!=set(exact)) or any(exact.get(x)!=v for x,v in expectation.items()):
                groups[key]={**row,"status":"manifest_mismatch","missing_listed":sorted(set(expectation)-set(exact))};continue
            if not any(q.suffix.casefold()==".c3" for q in actual):
                groups[key]={**row,"status":"source_model_missing"};continue
            try:groups[key]={**row,**art(key,d,root,actual,cache,a.pixels_per_unit,a.fps)}
            except (ValueError,AssertionError,OSError,UnicodeError,OverflowError,struct.error,TypeError,IndexError) as e:groups[key]={**row,"status":"unsupported_or_bad_data","error":str(e) or type(e).__name__}
        counts=collections.Counter(x["status"] for x in groups.values())
        result={"schema":SCHEMA,"maps":maps,"groups":groups,"coverage":{"placements":sum(keys.values()),"unique_keys":len(keys),"ready":counts.get("ready",0),"states":dict(counts)}}
        fd,tmpname=tempfile.mkstemp(prefix="scene-index-",suffix=".json",dir=cache);os.close(fd)
        tmp=Path(tmpname)
        try:
            tmp.write_text(json.dumps(result,ensure_ascii=False,separators=(",",":"),allow_nan=False),encoding="utf-8")
            os.replace(tmp,cache/"scene_effects.json")
        finally:
            if tmp.exists():tmp.unlink()
        print(json.dumps(result["coverage"],ensure_ascii=False));return 0
    except (ValueError,OSError,KeyError,UnicodeError,EOFError) as e:
        print(json.dumps({"error":str(e)},ensure_ascii=False),file=sys.stderr);return 2

if __name__=="__main__":raise SystemExit(main())
