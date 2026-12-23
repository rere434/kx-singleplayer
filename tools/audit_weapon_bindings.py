"""Owner-local 5670 sources only. No network, execution of asset files or output writes."""
import argparse
import csv
import io
import json
import re
import sys
from collections import Counter
from pathlib import Path

def source_file(root, rel):
    p = root
    for segment in rel.split('/'):
        if not p.is_dir() or not segment or segment in ('.','..'): return None
        hits=[i for i in p.iterdir() if i.name.casefold()==segment.casefold() and not i.is_symlink()]
        if len(hits)!=1: return None
        p=hits[0]
    return p if p.is_file() else None

def read(root,path,enc='gb18030',limit=2*1024*1024):
    p=source_file(root,path)
    if not p or not 0<p.stat().st_size<=limit: raise ValueError('missing or oversized '+path)
    return p.read_bytes().decode(enc)

def sections(s):
    result={}; section=None
    for raw in s.splitlines():
        ln=raw.strip()
        if not ln or ln.startswith((';','#')):continue
        if ln.startswith('[') and ln.endswith(']'):
            if ln in result:result[ln]=None
            else:result[ln]={}
            section=result[ln];continue
        if section is None or '=' not in ln:continue
        k,v=map(str.strip,ln.split('=',1)); section[k]=v if k not in section else None
    return result

def naming(s):
    values={}
    for ln in s.splitlines():
        if ',' in ln:
            key,value=ln.split(',',1);values[key]=value if key not in values else None
    return values

def audit(root):
    stock=sections(read(root,'ini/shop.dat')).get('[Shop1]')
    if not stock or [stock.get(k) for k in ('ID','Name','Type')]!=['2','武器商','1']:raise ValueError('unexpected merchant')
    count=int(stock['ItemAmount'])
    if not 1<=count<=512:raise ValueError('shop count out of range')
    stock=[stock['Item'+str(i)] for i in range(count)]
    if len(set(stock))!=len(stock) or not all(re.fullmatch(r'[0-9]{6}',x or '') for x in stock):raise ValueError('ambiguous shop IDs')
    wanted=set(stock)
    tsv=csv.DictReader(io.StringIO(read(root,'ini/sdb_tsv/ItemType.tsv','utf-8-sig',64*1024*1024)),delimiter='\t',quoting=csv.QUOTE_NONE)
    columns=['szName','ucRequiredProfession','usRequiredLevel','ucRequiredSex','uReqWeaponSkillLev','uPrice','unAttrPercentAdd_2','unAttrValueAdd_2','strTypeDesc']
    if any(tsv.fieldnames.count(k)!=1 for k in ['uID']+columns):raise ValueError('ambiguous item columns')
    items={}
    for row in tsv:
        k=row['uID']
        if k in wanted:items[k]=None if k in items or None in row or any(row[f] is None for f in columns) else {f:row[f] for f in columns}
    looktable=sections(read(root,'ini/RoleCreateSel.dat'))
    shapes=sections(read(root,'ini/RoleDIYLook.dat'))
    a=naming(read(root,'ini/EquipmentName.ini'));b=naming(read(root,'ini/WeaponSkillName.ini'))
    mapped={}
    for ln in read(root,'ini/weaponadjustbylook.ini').splitlines():
        if '=' not in ln:continue
        key,value=map(str.strip,ln.split('=',1))
        if not re.fullmatch(r'[0-9]{6}\.[1-5]',key):continue
        mapped[key]=value if key not in mapped and re.fullmatch(r'[0-9]{6}',value) else None
    rows=[]
    for item in stock:
        it=items.get(item) or {}
        typ=item[:3];label=a.get(typ);school=it.get('ucRequiredProfession');sex=it.get('ucRequiredSex')
        for slot in range(5):
            section=looktable.get('['+str(slot)+']') or {};look=section.get(school)
            if look not in ['1','2','3','4','5']:raise ValueError('missing school/look relation')
            shape=shapes.get('[@'+look+']') or {};r={'item':item,'name':it.get('szName'),'school':school,'required_level':it.get('usRequiredLevel'),'required_skill':it.get('uReqWeaponSkillLev'),'required_sex':sex,'price':it.get('uPrice'),'attack_percent':it.get('unAttrPercentAdd_2'),'attack_flat':it.get('unAttrValueAdd_2'),'type':label,'type_id':typ,'look':int(look),'look_sex':shape.get('sex'),'explicit':mapped.get(item+'.'+look)}
            k=item+'.'+look;vis=r['explicit']
            if not it or not label or label!=b.get(typ) or shape.get('sex') not in ('1','2'):status='unproven_item_or_class'
            elif sex not in ['0',shape['sex']]:status='sex_restricted'
            elif k not in mapped:status='no_explicit_override'
            elif vis is None:status='ambiguous_override'
            else:
                required={'weapon_mesh':'c3/weapon/'+vis+'.c3','weapon_texture':'c3/weapon/'+vis+'.dds','idle':'c3/'+look.zfill(4)+'/'+typ+'/100.c3','attack':'c3/'+look.zfill(4)+'/'+typ+'/401.c3'}
                r['missing']=[name for name,rel in required.items() if not source_file(root,rel)]
                if r['missing']:status='missing_assets'
                elif item=='420000' and look in ('1','3'):status='candidate_for_runtime_validation'
                else:status='files_present_not_equippable'
            rows.append(dict(r,status=status))
    return {'schema':1,'merchant':'Shop1','stock_count':len(stock),'combinations':len(rows),'counts':dict(Counter(r['status'] for r in rows)),'rows':rows}

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('--asset-root',required=True,type=Path);parser.add_argument('--summary',action='store_true');args=parser.parse_args()
    try:
        result=audit(args.asset_root.resolve(strict=True))
        if args.summary:result['rows']=[r for r in result['rows'] if r['status']=='candidate_for_runtime_validation']
        print(json.dumps(result,ensure_ascii=False,indent=2))
    except (OSError,ValueError,KeyError,AssertionError,csv.Error) as exc:
        print('Cannot audit: '+str(exc),file=sys.stderr);sys.exit(2)
