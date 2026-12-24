"""Content-addressed, independently resumable local battle atlas records.
Never trusts mtime alone, never reuses a group whose current source directory
is missing, and never changes the last published effects.json.
"""
import contextlib, hashlib, json, os, re, shutil, stat, tempfile
from pathlib import Path

SCHEMA="kx.fx-group-work/1"
KEY=re.compile(r"[A-Za-z0-9_+.-]{1,120}\Z")
ART={".c3",".dds"}
MAX_FILE=128<<20

def linked(p):
    st=p.stat(follow_symlinks=False)
    return stat.S_ISLNK(st.st_mode) or bool(getattr(st,"st_file_attributes",0)&0x400)

def path_guard(p):
    for q in [*reversed(p.parents),p]:
        if (q.exists() or q.is_symlink()) and linked(q):raise ValueError("linked cache/source branch: "+str(q))

def filehash(p,cap=MAX_FILE):
    st=p.stat(follow_symlinks=False)
    if linked(p) or not stat.S_ISREG(st.st_mode) or st.st_size>cap:raise ValueError("invalid source/cache file: "+str(p))
    h=hashlib.sha256()
    with p.open("rb") as f:
        for b in iter(lambda:f.read(1<<20),b""):h.update(b)
    new=p.stat(follow_symlinks=False)
    if linked(p) or any(getattr(st,k)!=getattr(new,k) for k in ("st_size","st_mtime_ns","st_ctime_ns","st_dev","st_ino")):raise ValueError("file changed while hashing: "+str(p))
    return h.hexdigest()

def canonical(v):
    return hashlib.sha256(json.dumps(v,sort_keys=True,ensure_ascii=True,separators=(",",":"),allow_nan=False).encode()).hexdigest()

def scan_sources(sources):
    from collections import defaultdict
    out=defaultdict(list)
    count=0
    for i,source in enumerate(sources):
        path_guard(source)
        for base,dirs,files in os.walk(source,followlinks=False):
            d=Path(base)
            entries={}
            for name in dirs+files:
                count+=1
                if count>1_000_000:raise ValueError("effect directory scan exceeded budget")
                p=d/name;key=name.casefold()
                if key in entries or linked(p):raise ValueError("ambiguous/linked source art: "+str(p))
                entries[key]=p
            if any(Path(n).suffix.casefold()==".c3" for n in files):out[d.name.casefold()].append((i,d))
    return out

def source_record(source,group):
    path_guard(group);rows=[]
    for p in sorted(group.iterdir(),key=lambda q:q.name.casefold()):
        if linked(p):raise ValueError("linked group source: "+str(p))
        if p.suffix.casefold() not in ART or not p.is_file():continue
        if not KEY.fullmatch(p.name) or p.name in (".",".."):raise ValueError("unrecognized art file name")
        rows.append([p.relative_to(source).as_posix(),p.stat().st_size,filehash(p)])
    if not rows or len(rows)>1024:raise ValueError("invalid group source size")
    if len({r[0].casefold() for r in rows})!=len(rows):raise ValueError("ambiguous group material names")
    return rows

def is_atlas(p,digest):
    if not p.is_file() or linked(p):return False
    try:
        with p.open("rb") as f:
            b=f.read(12)
        return b[:4]==b"RIFF" and b[8:12]==b"WEBP" and filehash(p)==digest
    except (OSError,ValueError):return False

def atomic_json(path,obj):
    fd,temp=tempfile.mkstemp(prefix=".record-",suffix=".tmp",dir=path.parent);os.close(fd);t=Path(temp)
    try:
        t.write_text(json.dumps(obj,ensure_ascii=False,separators=(",",":"),allow_nan=False),encoding="utf-8")
        os.replace(t,path)
    finally:
        if t.exists():t.unlink()

def atomic_copy(src,dst):
    fd,temp=tempfile.mkstemp(prefix=".atlas-",suffix=".tmp",dir=dst.parent);os.close(fd);t=Path(temp)
    try:
        shutil.copyfile(src,t);os.replace(t,dst)
    finally:
        if t.exists():t.unlink()

class Cache:
    def __init__(self,root,staging,policy,backend):
        self.root=root;self.stage=staging
        self.records=root/"group_records";self.atlases=root/"atlases"
        for p in (root,self.records,self.atlases,staging/"atlases"):
            path_guard(p);p.mkdir(parents=True,exist_ok=True)
        self.renderer=canonical({"policy":policy,"backend":backend,"version":SCHEMA,"files":{p.name:filehash(p) for p in sorted((Path(__file__).parent/"fx_baker").glob("*")) if p.is_file() and p.name in ("bake.py","c3.py","material_location.py","raster.cpp")},"wrapper":filehash(Path(__file__))})
        self.reused=0;self.built=0;self.invalid_cache=0
        self.policy=policy;self.backend=backend
    def describe(self,key,si,src,d):
        rows=source_record(src,d)
        fingerprint=canonical({"name":key,"scope":si,"files":rows,"renderer":self.renderer})
        return fingerprint,rows
    def reuse(self,key,signature,rows):
        p=self.records/(signature+".json")
        if not p.is_file():return None
        try:
            if linked(p) or p.stat().st_size>2<<20:raise ValueError("invalid group record")
            v=json.loads(p.read_text(encoding="utf-8"))
            if v["schema"]!=SCHEMA or v["source_files"]!=rows or v["signature"]!=signature or v["name"]!=key:raise ValueError("changed record")
            g=v['group'].copy();ref=g.get('src')
            if v.get('group_sha256')!=canonical(g):raise ValueError('changed group metadata')
            if g["status"] not in ("ready","partial","no_renderable_material"):raise ValueError("invalid status")
            if ref:
                digest=v["atlas_sha256"]
                if not re.fullmatch("[0-9a-f]{64}",digest) or ref!="atlases/"+digest+".webp" or not is_atlas(self.root/ref,digest):raise ValueError("invalid cached atlas")
                dest=self.stage/"atlases"/(key+".webp")
                path_guard(dest)
                if dest!=self.root/ref:
                    atomic_copy(self.root/ref,dest)
                g["src"]="atlases/"+key+".webp"
            elif g["status"]!="no_renderable_material":raise ValueError("unavailable atlas")
            self.reused+=1;return g
        except (OSError,ValueError,TypeError,KeyError):self.invalid_cache+=1;return None
    def publish(self,key,signature,rows,g):
        self.built+=1
        if g.get("status") not in ("ready","partial","no_renderable_material"):return
        # The current original group was rehashed by caller after rendering.
        work=g.copy();digest=""
        if g.get("src"):
            f=self.stage/g["src"];digest=filehash(f)
            dest=self.atlases/(digest+".webp");path_guard(dest)
            if not is_atlas(dest,digest):atomic_copy(f,dest)
            if not is_atlas(dest,digest):raise ValueError("atlas publication failed")
            work["src"]="atlases/"+digest+".webp"
        atomic_json(self.records/(signature+".json"),{"schema":SCHEMA,"name":key,"signature":signature,"source_files":rows,"group":work,"group_sha256":canonical(work),"atlas_sha256":digest})
    def stats(self):return {"groups_reused":self.reused,"groups_baked":self.built,"invalid_group_records":self.invalid_cache,"renderer_fingerprint":self.renderer}

def process_absent(pid):
    """Only positively proved absent owners can have their old marker reclaimed."""
    if not isinstance(pid,int) or pid<=0 or pid>0x7fffffff:return False
    if os.name=="nt":
        # Windows OpenProcess query-only; do NOT use os.kill(pid, 0).
        import ctypes
        k=ctypes.WinDLL("kernel32",use_last_error=True)
        k.OpenProcess.argtypes=[ctypes.c_ulong,ctypes.c_int,ctypes.c_ulong]
        k.OpenProcess.restype=ctypes.c_void_p
        k.CloseHandle.argtypes=[ctypes.c_void_p]
        k.GetExitCodeProcess.argtypes=[ctypes.c_void_p,ctypes.POINTER(ctypes.c_ulong)]
        handle=k.OpenProcess(0x1000,0,pid)
        if not handle:return ctypes.get_last_error()==87 # ERROR_INVALID_PARAMETER: no such PID
        try:
            code=ctypes.c_ulong()
            return bool(k.GetExitCodeProcess(handle,ctypes.byref(code))) and code.value!=259
        finally:k.CloseHandle(handle)
    try:os.kill(pid,0)
    except ProcessLookupError:return True
    except PermissionError:return False
    return False

@contextlib.contextmanager
def guard(root):
    """OS releases the advisory guard on crash; old O_EXCL marker remains compatible.
    Reclaim a legacy marker only after proving its exact recorded PID is absent.
    """
    root.mkdir(parents=True,exist_ok=True)
    permanent=root/".prepare.guard";marker=root/".prepare.lock"
    path_guard(permanent);path_guard(marker)
    lock=permanent.open("a+b")
    own=False;locked=False
    try:
        if os.name=="nt":
            import msvcrt
            if not permanent.stat().st_size:lock.write(b"0");lock.flush()
            lock.seek(0)
            try:msvcrt.locking(lock.fileno(),msvcrt.LK_NBLCK,1)
            except OSError:raise ValueError("FX cache is currently being prepared; no old cache changed")
        else:
            import fcntl
            try:fcntl.flock(lock.fileno(),fcntl.LOCK_EX|fcntl.LOCK_NB)
            except OSError:raise ValueError("FX cache is currently being prepared; no old cache changed")
        locked=True
        if marker.exists():
            if marker.stat().st_size>64:raise ValueError("unreadable legacy FX lock, leave untouched")
            before=marker.read_bytes()
            try:pid=int(before.decode("ascii"))
            except (ValueError,UnicodeError):raise ValueError("ambiguous old FX lock, leave untouched")
            if not process_absent(pid) or marker.read_bytes()!=before:raise ValueError("FX cache owner still active or not verifiably absent; do not remove its lock")
            marker.unlink() # verified dead process; only our cache metadata
        try:
            with marker.open("x") as f:f.write(str(os.getpid()))
            own=True
        except FileExistsError:raise ValueError("another FX preparation just started")
        yield
    finally:
        if own and marker.is_file() and marker.read_text(encoding="ascii")==str(os.getpid()):marker.unlink()
        if locked:
            if os.name=="nt":lock.seek(0);msvcrt.locking(lock.fileno(),msvcrt.LK_UNLCK,1)
            else:fcntl.flock(lock.fileno(),fcntl.LOCK_UN)
        lock.close()
