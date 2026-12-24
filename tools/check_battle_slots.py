"""Offline field-only check. Never execute data or match actor identity from a similar ID."""
import argparse, collections, json, math, os, pathlib, stat, sys
import plain_config

def load(root, rel, maximum):
    bits=pathlib.PurePosixPath(rel)
    if bits.is_absolute() or not bits.parts or '..' in bits.parts or ':' in rel or chr(92) in rel:
        raise ValueError('Unsafe path below asset root')
    raw=pathlib.Path(root).expanduser()
    if '..' in raw.parts or str(raw).startswith(('//',chr(92)*2)):raise ValueError('Local directory without parent components required')
    p=raw.absolute()
    link=lambda x: x.is_symlink() or bool(getattr(x,'is_junction',lambda:False)())
    if any(link(x) for x in [p,*p.parents]):raise ValueError('Asset root traverses a link')
    if len(bits.parts)>1 and bits.parts[0].casefold()=='ini':
        # Keep the physical root and exact per-file plaintext selection shared
        # with local preparation; this also serves the dedicated egg auditor.
        p=plain_config.choose(p,rel)
        if p is None:raise ValueError('Missing logical config: '+rel)
    else:
        for part in bits.parts:
            if not p.is_dir():raise ValueError('Missing directory: '+rel)
            choices=[]
            for i,a in enumerate(p.iterdir()):
                if i>=65536:raise ValueError('Too many entries in one directory')
                if a.name.casefold()==part.casefold():choices.append(a)
            if len(choices)!=1 or link(choices[0]):raise ValueError('Missing, symlink or ambiguous: '+rel)
            p=choices[0]
    with os.fdopen(os.open(p,os.O_RDONLY|getattr(os,'O_NOFOLLOW',0)|getattr(os,'O_BINARY',0)|getattr(os,'O_NONBLOCK',0)),'rb') as f:
        meta=os.fstat(f.fileno())
        if not stat.S_ISREG(meta.st_mode) or not 0<meta.st_size<=maximum:raise ValueError('Bad size or special file: '+rel)
        data=f.read(maximum+1)
    if len(data)!=meta.st_size or len(data)>maximum:raise ValueError('Source changed or oversized: '+rel)
    return data

def fields(data):
    out=collections.defaultdict(list); sec=''
    for raw in data.decode('gb18030').splitlines():
        if len(raw)>4096:raise ValueError('Line too long')
        s=raw.strip()
        if not s or s.startswith((';','#','//')): continue
        if s.startswith('[') and s.endswith(']'):
            sec=s[1:-1]
            if not sec or sec in out or len(out)>=1024:raise ValueError('Ambiguous or excessive sections')
            out[sec]=[];continue
        if len(out[sec])>=16384 or len(s)>4096:raise ValueError('Unreasonable number or length of rows')
        out[sec].append(s)
    return out

def tuples(rows,n):
    vals=[list(map(int,row.split())) for row in rows]
    if any(len(i)!=n or any(abs(v)>1_000_000 for v in i) for i in vals):raise ValueError('Bad row shape')
    return vals

def main(root):
    land=fields(load(root,'map/battle/6000.bini',1<<20)); a=fields(load(root,'ini/BattleMap.ini',1<<20))['0']
    if len(land['Map'])!=1: raise ValueError('Bad map declaration')
    _,_,w,h,*_=tuples(land['Map'],6)[0]
    coords={(v[0],v[1]):v[2] for v in tuples(land['Cell'],5)}
    if not 1<=w<=128 or not 1<=h<=128 or (len(coords),len(land['Cell']))!=(w*h,w*h) or len({x for x,y in coords})!=w or len({y for x,y in coords})!=h:raise ValueError('Nonrectangular or ambiguous cells')
    mesh=[list(map(float,row.split())) for row in land['CellSurfaceInfo']]
    if len(mesh)!=6 or any(len(v)!=5 or not all(math.isfinite(n) and abs(n)<=1_000_000 for n in v) for v in mesh):raise ValueError('Invalid cell triangles')
    xyz=[(min(v[i] for v in mesh),max(v[i] for v in mesh)) for i in range(3)]
    data=collections.defaultdict(list)
    for l in a:
        k,v=l.split('=',1);data[k].append(v)
    variants={k:tuples(v,8) for k,v in data.items() if k.startswith('FighterPos')}
    slots=variants['FighterPos'];ids={(s,slot) for s,slot,*_ in slots}
    if not ids or not slots or len(slots)>512 or len(variants)>256 or len(ids)!=len(slots) or not all({(s,slot) for s,slot,*_ in value}==ids and len(value)==len(ids) for value in variants.values()):raise ValueError('Inconsistent identifiers')
    cov=lambda x,y:sum((r[x],r[y]) in coords for r in slots)
    return {'map':6000,'width':w,'height':h,'cells':len(coords),'xy_domain':[[min(v[i] for v in coords),max(v[i] for v in coords)] for i in (0,1)],'terrain_heights':sorted(set(coords.values())),'tile_geometry_bounds':xyz,'tile_side':[b-a for a,b in xyz[:2]],'default_slots':dict(collections.Counter(s for s,slot in ids)),'unique_position_groups_including_default':len(variants),'start_rows':len(tuples(data['StartPos'],8)),'view_rows':len(tuples(data['ViewPos'],6)),'first_xy_in_cell_domain':cov(2,3),'second_xy_in_cell_domain':cov(5,6),'role_to_slot_mapping':'not demonstrated','angle_basis_or_camera_actor_anchor':'not demonstrated','change_live_combat':False}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--asset-root',required=True,type=pathlib.Path)
    try: print(json.dumps(main(parser.parse_args().asset_root),ensure_ascii=False,indent=2))
    except (OSError,ValueError,KeyError,UnicodeError) as e:print(json.dumps({'error':str(e)},ensure_ascii=False),file=sys.stderr);sys.exit(2)
