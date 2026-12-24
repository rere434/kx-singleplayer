"""Read-only KX local .scene definitions → exact ANI frames. No client code, publishing, or decoder for unknown masks."""
import argparse, collections, csv, gzip, hashlib, json, re, struct, sys
from pathlib import Path, PurePosixPath

MAXF=32<<20
def linked(p):return p.is_symlink() or bool(getattr(p.lstat(),"st_file_attributes",0)&0x400)
def normalized(value):
    v=value.replace("\\","/").casefold()
    if not v or not v.isascii() or len(v)>512 or any(not p or p in {".",".."} or ":" in p or any(ord(c)<32 for c in p) for p in v.split("/")):raise ValueError("invalid source reference")
    return v
def cstr(b):
    q,sep,_=b.partition(b"\0")
    if not sep or not q or any(c<32 or c>126 for c in q):raise ValueError("invalid terminated scene field")
    return q.decode("ascii")
def parse(b,include_cells=False):
    if not 4<=len(b)<=MAXF:raise ValueError("bad scene size")
    count,=struct.unpack_from("<I",b);p=4
    if not 1<=count<=512:raise ValueError("invalid scene part count")
    output=[]
    for i in range(count):
        if p+356>len(b):raise ValueError("truncated scene part")
        ani=normalized(cstr(b[p:p+256]));name=cstr(b[p+256:p+320]).casefold()
        if not re.fullmatch(r'ani/[a-z0-9_.-]+\.ani',ani) or not re.fullmatch(r'[a-z0-9_.-]+',name):raise ValueError("unsupported ANI binding")
        x,y,v332,w,h,v344,v348,v352,_=struct.unpack_from("<9i",b,p+320)
        if not (1<=w<=512 and 1<=h<=512) or p+356+12*w*h>len(b):raise ValueError("invalid scene footprint")
        cells=memoryview(b)[p+356:p+356+12*w*h]
        output.append({"part":i,"ani":ani,"section":name,"raw_offset":[x,y],"grid_size":[w,h],"raw_values":[v332,v344,v348,v352],"grid_sha256":hashlib.sha256(cells).hexdigest(),"grid_cells":w*h})
        if include_cells:
            if sum(row['grid_cells'] for row in output)>131072:raise ValueError("selected full footprint exceeds 131072 cells")
            output[-1]["cell_triplets"]=[list(v) for v in struct.iter_unpack("<3i",cells)]
        p+=356+12*w*h
    if p!=len(b):raise ValueError("unknown trailing scene data")
    return output

class Local:
    def __init__(self,root):
        self.root=Path(root).absolute()
        if not self.root.is_dir() or any(linked(x) for x in [self.root,*self.root.parents]):raise ValueError("missing/linked asset root")
        self.index={};self.ani={};self.count=0
    def children(self,d):
        if d in self.index:return self.index[d]
        if not d or not d.is_dir():return {}
        names={}
        for p in d.iterdir():
            self.count+=1
            if self.count>350000:raise ValueError("directory scan limit")
            k=p.name.casefold()
            names[k]=None if k in names or linked(p) else p
        self.index[d]=names;return names
    def path(self,rel):
        d=self.root
        for item in normalized(rel).split("/"):
            d=self.children(d).get(item)
            if d is None:return None
        return d
    def data(self,p,max_n=MAXF):
        if not p or not p.is_file() or linked(p) or p.stat().st_size>max_n:raise ValueError("source missing/too large")
        with p.open("rb") as f:
            b=f.read(max_n+1)
        if len(b)>max_n:raise ValueError("source too large")
        return b
    def anitable(self,rel):
        if rel in self.ani:return self.ani[rel]
        p=self.path(rel)
        if not p:self.ani[rel]={};return {}
        txt=self.data(p).decode("latin1");tables={};bad=set();section=None
        for line in txt.splitlines():
            line=line.strip()
            if not line or line[0] in ";#":continue
            if line.startswith("["):
                section=None
                if not line.endswith("]"):continue
                section=line[1:-1].strip().casefold()
                if section in tables:bad.add(section)
                else:tables[section]={}
            elif section is not None:
                k,sep,v=line.partition("=");k=k.strip().casefold()
                if not sep or k in tables[section]:bad.add(section)
                else:tables[section][k]=v.strip()
        done={}
        for k,t in tables.items():
            if k in bad:done[k]=None;continue
            n=t.get('frameamount','')
            if not re.fullmatch(r'[1-9][0-9]{0,2}',n) or int(n)>128:done[k]=None;continue
            try:frames=[normalized(t['frame'+str(i)]) for i in range(int(n))]
            except (KeyError,ValueError):done[k]=None;continue
            done[k]=frames if len(t)==len(frames)+1 and all(s.startswith("data/map/scene/") for s in frames) else None
        self.ani[rel]=done;return done

def listed(local):
    p=local.path("_manifest/manifest_full.tsv.gz"); out={}
    if not p:return out
    if not p.is_file() or p.stat().st_size>MAXF:raise ValueError("invalid optional manifest")
    with gzip.open(p,"rt",encoding="utf-8-sig",newline="") as gz:
        total=0
        def lines():
            nonlocal total
            while True:
                l=gz.readline(8193)
                if not l:return
                total+=len(l)
                if total>100<<20 or len(l)>8192:raise ValueError("manifest scan limit")
                yield l
        for row in csv.DictReader(lines(),delimiter="\t"):
            raw=row.get("path","").replace("\\","/").casefold()
            if raw.startswith("data/map/scene/") and raw.rsplit(".",1)[-1] in {"dds","msk"}:
                p=normalized(raw);out[p]=None if p in out else int(row["size_bytes"])
    return out

def audit(root,detail=False,selected=None,verify=False,preview=None,cells=False):
    db=Local(root); folder=db.path("map/scene")
    if not folder or not folder.is_dir():raise ValueError("no map/scene/ directory")
    if selected and not re.fullmatch(r'[a-zA-Z0-9_.-]+\.scene',selected):raise ValueError("provide just a .scene filename")
    if cells and not selected:raise ValueError("--with-cells requires one selected scene")
    if preview:
        preview=Path(preview).absolute()
        project=Path(__file__).resolve().parents[1]
        if not verify or not selected or not preview.is_dir() or any(linked(x) for x in [preview,*preview.parents]) or any(r==preview or r in preview.parents or preview in r.parents for r in [project,db.root]):raise ValueError("preview requires --verify-masks, one selected scene and an existing independent output directory")
    target=listed(db); mask_stats=collections.Counter(); rows=[]; by_bind={};counts=collections.Counter();sizes=collections.Counter()
    for name,p in sorted(db.children(folder).items()):
        if not name.endswith(".scene") or selected and name!=selected.casefold():continue
        counts['definition_files']+=1;frow={"scene":"map/scene/"+name}
        try:
            data=db.data(p);parts=parse(data,cells)
        except (ValueError,OSError) as e:
            counts['bad_definitions']+=1;frow['error']=str(e);rows.append(frow);continue
        counts['definitions_parsed_exact_eof']+=1;frow['parts']=[];frow['sha256']=hashlib.sha256(data).hexdigest()
        for part in parts:
            key=part['ani'],part['section']; counts['part_occurrences']+=1;counts['footprint_cells']+=part['grid_cells']
            if key not in by_bind:
                tbl=db.anitable(key[0]);frames=tbl.get(key[1])
                if not frames:receipt={"state":"unlisted_section" if key[1] not in tbl else "invalid_section","frames":[]}
                else:
                    present=[];candidates=[];missing=[];physical=[]
                    for s in frames:
                        path=db.path(s);candidate=str(PurePosixPath(s).with_suffix(".dds")) if s.endswith(".msk") else ""
                        if path and path.is_file() and path.stat().st_size>0 and (s not in target or path.stat().st_size==target[s]):present.append(s)
                        else:missing.append(s)
                        if candidate:
                            c=db.path(candidate);candidates.append({"path":candidate,"target_tree":candidate in target,"local_file":bool(c and c.is_file() and c.stat().st_size>0),"binding":"same_stem_only_unproven"})
                            if verify:
                                if s not in present or not c or not c.is_file():result={"state":"missing_source_or_candidate"}
                                elif candidate in target and c.stat().st_size!=target[candidate]:result={"state":"candidate_size_differs_from_target"}
                                else:
                                    from scene_mask_evidence import match
                                    result,image=match(path,c)
                                    if image is not None and preview is not None:
                                        # Full-size unchanged original DDS pixels; no mask substitution or scene layering.
                                        out=preview/(result["dds_sha256"]+".png")
                                        try:
                                            with out.open("xb") as new:image.save(new,format="PNG")
                                            result["preview_png"]=out.name
                                        except FileExistsError:result["preview_not_written"]="filename_already_exists"
                                physical.append(result);mask_stats[result['state']]+=1
                    receipt={"state":"local_frame_files_present" if not missing else "missing_frame_bytes","frames":frames,"present":present,"missing":missing,"same_stem_candidates":candidates,"local_mask_evidence":physical}
                    counts['any_target_frame']+=int(any(s in target for s in frames));counts['any_target_same_stem_dds']+=int(any(x['target_tree'] for x in candidates));counts['any_local_same_stem_dds']+=int(any(x['local_file'] for x in candidates))
                by_bind[key]=receipt;sizes[receipt['state']]+=1
            if detail:frow['parts'].append({**part,**by_bind[key]})
        if detail:rows.append(frow)
    if selected and not counts['definition_files']:raise ValueError("selected scene not found or ambiguous")
    pairs=[(n,target.get(s[:-4]+".dds")) for s,n in target.items() if s.endswith(".msk")]
    out={"same_stem_manifest_pairs":len([1 for n,v in pairs if v is not None]),"manifest_size_relation_dds_eq_128_plus_8x_msk":sum(n is not None and v==128+8*n for n,v in pairs),"local_mask_evidence":dict(mask_stats),"schema":"kx.scene-parts/1","counts":dict(counts),"unique_bindings":len(by_bind),"binding_states":dict(sizes),"target_scene_files":dict(collections.Counter(k.rsplit('.',1)[-1] for k in target)),"limitations":["no map-linked placement or collision inferred from scene filenames","MSK bytes and same-stem DDS candidates are not automatically drawable","footprint records are preserved; traversal/render ordering not assumed"]}
    if detail or any('error' in r for r in rows):out['definitions']=rows
    return out

def main(argv=None):
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('folder',nargs='?',type=Path);ap.add_argument('--source','--root',type=Path);ap.add_argument('--with-cells',action='store_true',help='Include raw footprint triplets for ONE selected scene; no collision assumptions.');ap.add_argument('--scene');ap.add_argument('--details',action='store_true');ap.add_argument('--require-complete',action='store_true');ap.add_argument('--verify-masks',action='store_true',help='Compare original mask bits and actual same-stem DDS alpha, refuses uninformative and nonunique evidence. Optional Pillow/NumPy.');ap.add_argument('--preview-dir',type=Path,help='For a selected scene, save ONLY individually pixel-verified DDS previews to a separate existing private folder. No overwrite, no composite.');a=ap.parse_args(argv)
    if bool(a.source)==bool(a.folder):ap.error("pass one source root, positionally or with --source")
    try:r=audit(a.source or a.folder,a.details or bool(a.scene),a.scene,a.verify_masks,a.preview_dir,a.with_cells)
    except (ValueError,OSError,UnicodeError,struct.error,csv.Error) as e:print(str(e),file=sys.stderr);return 2
    print(json.dumps(r,ensure_ascii=False))
    states=r['binding_states'];return 1 if a.require_complete and (r['counts'].get('bad_definitions',0) or any(k!='local_frame_files_present' and n for k,n in states.items())) else 0
if __name__=='__main__':raise SystemExit(main())
