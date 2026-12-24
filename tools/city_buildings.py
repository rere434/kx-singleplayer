"""Trace original city-building appearances by numeric look and direction; never place a building or authorize a warp."""
import argparse, collections, csv, hashlib, io, json, re, sys
from pathlib import Path
from plain_config import choose
from scene_parts import Local, normalized, parse
from compare_resource_tree import local
TABLE='ini/sdb_tsv/CityBuildingType.tsv'
TERRAIN='ini/terrainnpc.dat'
MAPS='ini/GameMap.dat'
FIELDS='idTypeLev idCity dwLook nBuildingPosX nBuildingPosY idBuildingMap nLocationPosX nLocationPosY'.split()
def config(db,logical):
    p=choose(db.root,logical)
    if p is None:raise ValueError('missing local text: '+logical)
    b=db.data(p)
    return b,{'logical':logical,'physical':p.relative_to(db.root).as_posix(),'sha256':hashlib.sha256(b).hexdigest()}
def sections(b,pat,properties):
    """Only numeric section IDs and the explicit route properties are relevant."""
    if b'\x00' in b:raise ValueError('source is not a prepared plain text table')
    data={};seen=set();active=None
    for line in b.decode('latin1').splitlines():
        t=line.strip()
        if not t or t[0] in ';#':continue
        if t.startswith('['):
            m=re.fullmatch(pat,t,re.I);active=None
            if m:
                k=int(m[1])
                if k in seen:data[k]=None
                else:seen.add(k);data[k]={};active=k
        elif active is not None:
            k,eq,v=t.partition('=');k=k.strip().lower()
            if eq and k in properties:
                if k in data[active]:data[active][k]=None
                else:data[active][k]=v.strip()
    if not data:raise ValueError('no supported sections; supply the matching local clear table')
    return data
def checked_path(v,patt):
    try:p=normalized(v or '')
    except ValueError:return None
    return p if re.fullmatch(patt,p) else None
def appearance(db,rel):
    p=db.path(rel);info={'path':rel}
    if p is None:return {**info,'state':'definition_missing_or_ambiguous'}
    try:raw=db.data(p);parts=parse(raw)
    except (ValueError,OSError) as e:return {**info,'state':'definition_invalid','reason':str(e)}
    present=True;meta=[]
    for part in parts:
        key=part['section'];tbl=db.anitable(part['ani']);frames=tbl.get(key)
        files=[]
        for frame in frames or []:
            f=db.path(frame)
            files.append({'path':frame,'present':bool(f and f.is_file() and f.stat().st_size>0)})
        state='unlisted_or_invalid_ani' if not frames else ('local_frame_files_present' if all(x['present'] for x in files) else 'missing_frame_bytes')
        present=present and state=='local_frame_files_present'
        meta.append({'part':part['part'],'ani':part['ani'],'section':key,'raw_offset':part['raw_offset'],'grid_size':part['grid_size'],'state':state,'frames':files})
    return {**info,'state':'definition_parsed','sha256':hashlib.sha256(raw).hexdigest(),'all_frame_files_present':present,'parts':meta}
def audit(root,building=None,direction=None):
    db=Local(local(root,True));tables=[];sources=[]
    for rel in [TABLE,TERRAIN,MAPS]:
        raw,src=config(db,rel);tables.append(raw);sources.append(src)
    data,terrain_raw,game_raw=tables
    t=sections(terrain_raw,r'\[NpcType(\d{1,10})\]',{'dir'+str(i) for i in range(8)})
    maps=sections(game_raw,r'\[(\d{1,10})\]',{'file'})
    reader=csv.DictReader(io.StringIO(data.decode('utf-8-sig')),delimiter='\t')
    if not reader.fieldnames or len(set(reader.fieldnames))!=len(reader.fieldnames) or not set(FIELDS).issubset(reader.fieldnames):raise ValueError('invalid CityBuildingType.tsv header')
    rows={};dups=set();looks=collections.Counter();cities=collections.Counter();interiors=collections.Counter();stats=collections.Counter()
    for values in reader:
        if len(rows)+len(dups)>=200000 or None in values:raise ValueError('row count/column bound exceeded')
        if any(not re.fullmatch(r'-?\d{1,10}',values.get(f) or '') for f in FIELDS):raise ValueError('invalid numeric field in original city-building table')
        row={k:int(values[k]) for k in FIELDS};i=row['idTypeLev']
        if i<=0 or row['dwLook']<=0 or row['idBuildingMap']<0:raise ValueError('invalid id in original city-building table')
        if i in rows:dups.add(i)
        else:rows[i]=row
    if not rows or dups:raise ValueError('no rows or duplicate idTypeLev: '+str(sorted(dups)[:5]))
    if building is not None and building not in rows:raise ValueError('no unique idTypeLev '+str(building))
    refs={};scenes={};interior_info={}
    relevant=rows.values() if building is None else [rows[building]]
    for row in relevant:
        look=row['dwLook'];city=row['idCity'];mid=row['idBuildingMap'];looks[look]+=1;cities[city]+=1;interiors[mid]+=1
        if look not in refs:
            record=t.get(look);rr={}
            for d in (range(8) if direction is None else [direction]):
                val=record.get('dir'+str(d)) if record else None;name=checked_path(val,r'map/scene/[a-z0-9_.-]+\.scene')
                if name:
                    if name not in scenes:scenes[name]=appearance(db,name)
                    rr[str(d)]={'path':name,'state':scenes[name]['state']}
                else:rr[str(d)]={'state':'missing_ambiguous_or_non_scene_direction'}
            refs[look]=rr
        if mid not in interior_info:
            if mid==0:interior_info[mid]={'state':'no_declared_interior'}
            else:
                entry=maps.get(mid);f=checked_path(entry.get('file') if entry else None,r'map/map/[a-z0-9_.-]+\.dmap')
                p=db.path(f) if f else None
                interior_info[mid]={'path':f,'state':('raw_dmap_present_not_play_verified' if p and p.is_file() and p.stat().st_size>0 else 'declared_dmap_missing') if f else 'no_unique_source_map_binding'}
    for r in scenes.values():stats[r['state']]+=1
    out={'schema':'kx.city-building-look/1','sources':sources,'total_config_rows':len(rows),'selected_rows':sum(looks.values()),'distinct_city_ids':len(cities),'rows_by_look':dict(looks),'direction_bindings':refs,'unique_appearance_states':dict(stats),'interiors':{m:{**val,'rows':interiors[m]} for m,val in interior_info.items()},'scenes':scenes,'limitations':['dwLook joins an explicit numeric terrain appearance; direction is a caller selection (no direction or city world placement is assumed).','idCity is NOT joined to GameMap. Declared idBuildingMap alone never opens a playable door.','Source-frame files present is not proof of compositing/occlusion, walkability, or a ready original city. MSK is not a full-color frame.']}
    if building is not None:out['row']=rows[building]
    return out
def main(argv=None):
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('folder',nargs='?',type=Path);a.add_argument('--source','--root',type=Path);a.add_argument('--building',type=int,help='exact idTypeLev, not city ID');a.add_argument('--direction',type=int,choices=range(8));args=a.parse_args(argv)
    if bool(args.source)==bool(args.folder):a.error('choose one local resource root')
    try:r=audit(args.source or args.folder,args.building,args.direction)
    except (ValueError,OSError,UnicodeError,csv.Error) as e:print(json.dumps({'status':'unavailable','reason':str(e)},ensure_ascii=False));return 2
    print(json.dumps(r,ensure_ascii=False));return 0
if __name__=='__main__':raise SystemExit(main())
