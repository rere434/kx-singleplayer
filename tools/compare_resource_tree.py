#!/usr/bin/env python3
"""Count local loose data against a user-supplied target list, without opening individual game files."""
import argparse, collections, gzip, json, os, stat, sys, unicodedata, zlib
from pathlib import Path
DOMAINS=("ani","map","c3","ini","data","music","sound","ec")
MAX_INPUT=96<<20
MAX_TEXT=384<<20
MAX_ROWS=800000
MAX_LINE=65536
def fold(s): return unicodedata.normalize("NFC",s).casefold()
def safe_rel(path):
    p=path.replace("\\","/")
    if len(p)>1024 or any(ord(c)<32 or c in ':<>|"?*' for c in p): return ""
    parts=p.split("/")
    if any(not v or v in (".","..") or v.startswith(".") or v.endswith((" ",".")) for v in parts) or len(parts)>32:return ""
    return p
def normal(s):
    mode=s.st_mode
    return (stat.S_ISDIR(mode) or stat.S_ISREG(mode)) and not(stat.S_ISLNK(mode) or getattr(s,"st_file_attributes",0)&(0x400|0x1000|0x40000|0x400000))
def local(path, directory):
    raw=str(path)
    if raw.startswith(("//","\\\\")): raise ValueError("仅允许本机普通目录或文件，不检查网络路径。")
    p=Path(os.path.abspath(os.path.expanduser(raw)))
    if directory and p==p.parent:raise ValueError("不要选择整个磁盘；请选择具体游戏资源根。")
    if os.name=="nt":
        import ctypes
        if ctypes.windll.kernel32.GetDriveTypeW(p.anchor)==4:raise ValueError("不读取映射网络盘。")
    for part in [*reversed(p.parents),p]:
        if not normal(part.lstat()):raise ValueError("链接、占位符、设备文件不读取。")
    if (directory and not p.is_dir()) or (not directory and not p.is_file()):raise ValueError("目录或清单类型不符。")
    return p
def read_manifest(file):
    expected={};amb=set();orphans=0;outside=collections.Counter();total=0;bytecount=0;duplicates=0;unsafe=0
    if file.stat().st_size>MAX_INPUT:raise ValueError("清单超过允许大小。")
    opener=gzip.open if file.suffix.lower()==".gz" else open
    with opener(file,"rb") as f:
        hdr=f.readline(512).decode("utf-8-sig").rstrip("\r\n")
        if hdr!="path\tsize_bytes\tincluded\tmeta":raise ValueError("目标清单表头不符，不猜测字段。")
        for idx in range(MAX_ROWS+1):
            line=f.readline(MAX_LINE+1)
            if not line:break
            bytecount+=len(line)
            if bytecount>MAX_TEXT or len(line)>MAX_LINE or idx==MAX_ROWS:raise ValueError("目标清单超出展开行数或长度上限。")
            # Original metadata may include stray newlines and tabs; only the first three columns affect identity.
            fields=line.rstrip(b"\r\n").split(b"\t",3)
            if len(fields)<3:orphans+=1;continue
            if not fields[1].isdigit() or len(fields[1])>16 or fields[2] not in (b"0",b"1"):
                orphans+=1;continue
            name=safe_rel(fields[0].decode("utf-8","strict"));total+=1
            if not name:unsafe+=1;continue
            top=fold(name.split("/",1)[0])
            if top not in DOMAINS or "/" not in name:
                outside[top if top in ("ini_明文","data2") else "other"]+=1;continue
            k=fold(name);rec=(name,int(fields[1]),fields[2]==b"1")
            if k in expected:
                duplicates+=1;amb.add(k)
            else:expected[k]=rec
    return expected,amb,{"path_rows":total,"nonpath_lines":orphans,"unsafe_ignored":unsafe,"duplicate_keys":duplicates,"outside_supported_roots":dict(outside)}
def scan(root):
    seen={};blocked=set();pending=[(root,"")];n=0
    while pending:
        base,rel=pending.pop()
        try:
            with os.scandir(base) as entries:
                batch=collections.defaultdict(list)
                for ent in entries:
                    n+=1
                    if n>MAX_ROWS*2:raise ValueError("本机目录项过多；请选单个明确的游戏资源根。")
                    if rel or fold(ent.name) in DOMAINS:batch[fold(ent.name)].append(ent)
        except OSError:
            if not rel:raise
            blocked.add(fold(rel));continue
        for key,lst in batch.items():
            first=lst[0];r=(rel+"/" if rel else "")+first.name
            if len(lst)>1 or not safe_rel(r):blocked.add(fold(r));continue
            try:st=first.stat(follow_symlinks=False)
            except OSError:blocked.add(fold(r));continue
            if not normal(st):blocked.add(fold(r));continue
            if stat.S_ISDIR(st.st_mode):pending.append((Path(first.path),r))
            elif rel:seen[fold(r)]=(r,st.st_size)
            else:blocked.add(fold(r))
    return seen,blocked
def blocked_path(path,denied):
    if not denied:return False
    parts=path.split("/")
    return any("/".join(parts[:i]) in denied for i in range(1,len(parts)+1))
def compare(root,manifest,limit=3):
    root=local(root,True);manifest=local(manifest if manifest else root/"_manifest"/"manifest_full.tsv.gz",False)
    expected,amb,meta=read_manifest(manifest);seen,denied=scan(root)
    totals=collections.Counter();domains=collections.defaultdict(collections.Counter);by_sample={"marked_in_sample":collections.Counter(),"not_marked_in_sample":collections.Counter()};examples=collections.defaultdict(list)
    def add(state,d,name,mark=None):
        totals[state]+=1;domains[d][state]+=1
        if mark is not None:by_sample["marked_in_sample" if mark else "not_marked_in_sample"][state]+=1
        if limit>0 and state!="same_path_size" and len(examples[state])<limit:examples[state].append(name)
    for k,(name,n,inc) in expected.items():
        if k in amb:state="ambiguous_manifest"
        elif blocked_path(k,denied):state="blocked_or_ambiguous_local"
        elif k not in seen:state="absent"
        elif n!=seen[k][1]:state="different_size"
        else:state="same_path_size"
        add(state,k.split("/",1)[0],name,inc)
    for k,(name,_) in seen.items():
        if k not in expected:add("additional_local",k.split("/",1)[0],name)
    return {"schema":"kx.local-target-tree/1","scope":list(DOMAINS),"manifest":meta,"unique_target_keys":len(expected),"local_regular_files":len(seen),"local_skipped_entries":len(denied),"counts":dict(totals),"by_domain":dict(domains),"by_pack_flag":by_sample,"examples":dict(examples),"note":"只核路径与字节数，不检查原文件内容，也不表示能解析、已入玩法或原服还原。清单 included 是打包标记，不是本机状态。未归入八类根的文件不要求补齐。"}
def main(argv=None):
    a=argparse.ArgumentParser(description=__doc__);a.add_argument("--root",required=True);a.add_argument("--manifest");a.add_argument("--examples",type=int,default=3);a.add_argument("--json",action="store_true");opt=a.parse_args(argv)
    if not 0<=opt.examples<=30:a.error("--examples must be in [0,30]")
    try:d=compare(opt.root,opt.manifest,opt.examples)
    except (ValueError,OSError,EOFError,zlib.error) as e:
        print(json.dumps({"status":"cannot_compare","reason":str(e) if isinstance(e,ValueError) and not isinstance(e,UnicodeError) else "清单或资源目录不可读取，检查所选本机绝对路径及UTF-8表头。"},ensure_ascii=False));return 2
    if opt.json:print(json.dumps(d,ensure_ascii=False,indent=2))
    else:
        print("已比较本机 8 类资源目录｜仅路径和大小，不是可玩率")
        for key,label in [("same_path_size","同路径同大小"),("different_size","同路径但大小不同"),("absent","清单有、本机未找到"),("additional_local","本机额外"),("ambiguous_manifest","目标清单重名"),("blocked_or_ambiguous_local","链接/重名/读取受限")]:
            print(f"{label}: {d['counts'].get(key,0)}")
        print("不属八类资源根:",sum(d["manifest"]["outside_supported_roots"].values()),"；非路径行:",d["manifest"]["nonpath_lines"]);print(d["note"])
    return 0
if __name__=="__main__":raise SystemExit(main())
