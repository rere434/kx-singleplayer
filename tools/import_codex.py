#!/usr/bin/env python3
"""Local-only pet encyclopedia importer. Python 3.10+ standard library; no network, macros or external XML."""
from __future__ import annotations
import argparse, collections, csv, hashlib, io, json, os, re, shutil, stat, sys, tempfile, uuid, zipfile
import xml.etree.ElementTree as ET
from pathlib import Path, PurePosixPath
KEYS = {"幻兽总表":("PID",),"初始属性上下限":("PID",),"星级速查":("PID","星级"),"星级技能明细":("PID","星级","顺序"),"技能字典":("技能索引",),"内丹等级":("内丹方案ID","内丹等级","顺序"),"飞升神技":("神技键","等级"),"官职效果":("官职ID","条目顺序"),"地图分布":("地图ID","PID","出现时间"),"形态动作":("PID","形态序号_从0起","动作标签"),"来源与说明":("项目",)}
STATS={"hp":"生命","mp":"法力","attack":"攻击","defense":"防御","agility":"敏捷","luck":"幸运"}
MAX_FILE=24<<20; MAX_TOTAL=64<<20
class Invalid(ValueError):pass
def need(test,msg):
 if not test: raise Invalid(msg)
def dump(p,obj):
 p.write_text(json.dumps(obj,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
def lined(p,items):
 with p.open('w',encoding='utf-8',newline='\n') as f:
  for it in items:f.write(json.dumps(it,ensure_ascii=False,separators=(',',':'))+'\n')
def safe_name(n):
 return bool(n and '\\' not in n and ':' not in n and not n.startswith('/') and all(x not in ('..','.') for x in PurePosixPath(n).parts))
def xml(z,n):
 b=z.read(n)
 # Enforce UTF-8; strip UTF-8 BOM if present. No entity declarations or external DTDs.
 t=b.decode('utf-8-sig')
 need(not re.search(r'<!\s*(?:DOCTYPE|ENTITY)|\x00',t,re.I),'XML DTD/entities or unsupported encoding')
 return ET.fromstring(t)
def validate(z):
 infos=z.infolist();need(len(infos)<=256,'too many ZIP members');tot=0;seen=set()
 for i in infos:
  n=i.filename;need(safe_name(n) and n.casefold() not in seen,'unsafe or duplicate ZIP member');seen.add(n.casefold())
  need(not i.flag_bits&1 and not stat.S_ISLNK(i.external_attr>>16),'encrypted/link ZIP member unsupported')
  need(not any(x in n.lower() for x in ('vbaproject','activex/','embeddings/')),'active or embedded content unsupported')
  need(0<=i.file_size<=MAX_FILE and i.file_size/max(i.compress_size,1)<=300,'ZIP expansion limit');tot+=i.file_size
 need(tot<=MAX_TOTAL,'ZIP total expansion limit')
def read_xlsx(z):
 rel={e.get('Id'):e.get('Target') for e in xml(z,'xl/_rels/workbook.xml.rels') if str(e.get('Type','')).endswith('/worksheet') and e.get('TargetMode','Internal')!='External'}
 sst=[''.join(t.text or '' for t in e.iterfind('.//{*}t')) for e in xml(z,'xl/sharedStrings.xml').findall('{*}si')] if 'xl/sharedStrings.xml' in z.namelist() else []
 for sh in xml(z,'xl/workbook.xml').findall('.//{*}sheet'):
  name=sh.get('name');k=next((v for a,v in sh.attrib.items() if a.endswith('}id')),None);target=rel.get(k);need(target,'absent worksheet relation')
  n=target.lstrip('/') if target.startswith('/') else 'xl/'+target;need(safe_name(n) and n.startswith('xl/worksheets/'),'outside worksheet')
  rows=[];logical_bytes=0
  for r in xml(z,n).findall('.//{*}sheetData/{*}row'):
   cells={};rn=int(r.get('r',0));need(1<=rn<=200000,'worksheet row limit')
   for c in r.findall('{*}c'):
    ref=c.get('r','');m=re.fullmatch('([A-Z]{1,3})([1-9][0-9]*)',ref);need(m and int(m[2])==rn,'invalid cell reference')
    idx=0
    for char in m[1]:idx=idx*26+ord(char)-64
    need(idx<=160,'worksheet column limit')
    typ=c.get('t');v=c.findtext('{*}v');inline=c.find('{*}is')
    if typ=='s':
     idx2=int(v);need(0<=idx2<len(sst),'missing shared string');v=sst[idx2]
    elif typ=='inlineStr':v=''.join(t.text or '' for t in inline.iterfind('.//{*}t')) if inline is not None else ''
    elif typ=='e':v=None
    if v is not None and str(v).strip():
     logical_bytes+=len(str(v).encode('utf-8'));need(logical_bytes<=MAX_FILE,'expanded worksheet text limit');cells[idx]=str(v).strip()
   if cells: rows.append((rn,cells))
  if name not in KEYS:
   # Preserve presentation/navigation separately without interpreting it as game data.
   yield name,None,rows;continue
  h=next((i for i,(rn,c) in enumerate(rows[:24]) if all(x in c.values() for x in KEYS[name])),None);need(h is not None,'missing sheet headers: '+name)
  cols={i:s for i,s in rows[h][1].items() if s!='x'};need(len(cols)==len(set(cols.values())),'duplicate sheet columns')
  yield name,list(cols.values()),[(rn,{s:c.get(i) for i,s in cols.items()}) for rn,c in rows[h+1:]]
def read_csv(z):
 for n in z.namelist():
  if not n.lower().endswith('.csv'):continue
  name=re.sub(r'^\d+[_ -]','',PurePosixPath(n).stem);rd=csv.reader(io.StringIO(z.read(n).decode('utf-8-sig'),newline=''));head=next(rd,[])
  need(name in KEYS and set(KEYS[name])<=set(head) and len(head)==len(set(head)),'unknown or malformed CSV: '+name)
  records=[]
  for row in rd:
   if not row or all(not x.strip() for x in row):continue
   need(len(row)==len(head),'wrong CSV row width')
   records.append((rd.line_num,dict(zip(head,[v.strip() or None for v in row]))))
  yield name,head,records
def discover(srcs):
 files=[]
 for x in srcs:
  if x.is_dir():
   can=[p for p in x.iterdir() if p.is_file() and p.suffix.lower() in ('.xlsx','.zip') and '幻兽宝典' in p.name and not p.name.startswith('~$')]
   need(can,'no matching books in '+str(x));files.extend(can)
  else:files.append(x)
 files=sorted(set(f.resolve() for f in files),key=lambda x:(x.suffix.lower()!='.xlsx',str(x)));need(0<len(files)<=2,'provide one XLSX, one CSV ZIP, or one of each')
 need(len({f.suffix.lower() for f in files})==len(files),'ambiguous: select one file of each type')
 return files
def read_sources(files):
 tables={};conf=[];info=[];aux={}
 for f in files:
  need(f.is_file() and f.suffix.lower() in ('.xlsx','.zip') and f.stat().st_size<=MAX_TOTAL,'invalid source file')
  src=f.suffix[1:].lower();info.append({'kind':src,'filename':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()})
  with zipfile.ZipFile(f) as z:
   validate(z);seen=set()
   for name,head,rows in (read_xlsx(z) if src=='xlsx' else read_csv(z)):
    need(name not in seen,'duplicate table');seen.add(name)
    if head is None:
     aux[name]=[{'source_row':rn,'cells':c} for rn,c in rows];continue
    tab=tables.setdefault(name,{});keys=set()
    for rn,r in rows:
     key=tuple(r.get(h) for h in KEYS[name]);need(all(v is not None or (name=="形态动作" and col=="动作标签") for col,v in zip(KEYS[name],key)) and key not in keys,'missing/duplicate key in '+name);keys.add(key)
     if key not in tab:tab[key]={'values':r,'rows':{src:rn}};continue
     rec=tab[key];rec['rows'][src]=rn
     for h,v in r.items():
      prev=rec['values'].get(h)
      if prev is None and v is not None:
       rec['values'][h]=v;rec.setdefault('filled_by',{})[h]=src
      elif v is not None and prev!=v:
       conf.append({'table':name,'key':key,'field':h,'kept':prev,'other':v,'priority':'xlsx > csv-zip','rows':dict(rec['rows'])})
   need(set(KEYS)<=seen,'source lacks required tables: '+', '.join(sorted(set(KEYS)-seen)))
 if len(files)==2:
  for name,tab in tables.items():
   for key,rec in tab.items():
    if len(rec['rows'])<2:conf.append({'table':name,'key':key,'issue':'record_only_in_one_input','rows':rec['rows']})
 return tables,info,conf,aux
def number(v):
 if v is None or v=='':return None
 if isinstance(v,bool) or not re.fullmatch(r'-?\d+(?:\.\d+)?',str(v)):raise Invalid('non-numeric initial attribute')
 return float(v) if '.' in str(v) else int(v)
def local_rows(root,explicit):
 # Only an explicitly typed bridge can unify namespaces. Raw client type IDs / name matches do NOT qualify.
 f=explicit if explicit else (root/'ini/sdb_tsv/PetCodexBridge.tsv' if root else None)
 if not f or (not f.exists() and explicit is None):return {}, {'status':'no_explicit_pid_bridge','linked':0}
 need(f.is_file() and f.stat().st_size<=MAX_FILE,'missing/oversize explicit bridge');result={}
 with f.open(encoding='utf-8-sig',newline='') as h:
  reader=csv.DictReader(h,delimiter='\t')
  need({'official_codex_pid','source_ref'}<=set(reader.fieldnames or []),'bridge needs official_codex_pid + source_ref')
  for idx,r in enumerate(reader,2):
   pid=r['official_codex_pid'];need(pid.isdecimal() and int(pid)>0 and r['source_ref'].strip() and int(pid) not in result,'bad/duplicate bridge PID or missing evidence')
   result[int(pid)]=(idx,r)
 return result,{'status':'explicit_bridge','file':f.name,'linked':0,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
def out_default():
 if os.name=='nt':base=Path(os.environ['APPDATA'])
 elif sys.platform=='darwin':base=Path.home()/'Library/Application Support'
 else:base=Path(os.environ.get('XDG_DATA_HOME',Path.home()/'.local/share'))
 return base/'KXOfflineRPG/kx_codex'
def build(srcs,out=None,root=None,bridge=None,reviewed=False):
 files=discover(srcs);out=(out or out_default()).resolve();project=Path(__file__).resolve().parents[1]
 need(not out.is_relative_to(project) and out != Path(out.anchor) and not(root and out.is_relative_to(root.resolve())),'output must be outside source checkout/client')
 tables,info,conf,aux=read_sources(files);loc,ls=local_rows(root,bridge);review_report=None
 if reviewed:
  need(bridge is None and ls['status']=='no_explicit_pid_bridge','reviewed option cannot replace or mix with an explicit local bridge')
  from review_pet_bridge import review
  loc,proof,review_report=review(root,tables)
  ls={'status':'reviewed_opt_in','linked':0,'reviewed':proof}
 pets=[];st=tables['初始属性上下限'];petrows=tables['幻兽总表']
 indexed=collections.defaultdict(lambda:collections.defaultdict(list))
 for tn,tab in tables.items():
  if 'PID' in KEYS[tn]:
   for key,rec in tab.items():
    pid=rec['values']['PID'];need((pid,) in petrows,tn+' refers to missing PID');indexed[pid][tn].append(rec)
 for (p,),rec in petrows.items():
  need(p.isdecimal() and int(p)>0 and str(int(p))==p,'invalid PID');pid=int(p);v=rec['values'];v2=st.get((p,),{}).get('values',{})
  ent={'pid':pid,'name':v.get('幻兽名称'),'category':v.get('类别'),'attribute_category':v.get('属性类别'),'core_category':v.get('内丹类别'),'core_plan_id':number(v.get('内丹方案ID')),'god_skill':v.get('幻兽神技'),'office':v.get('官职'),'capture':v.get('捕捉或蛋宠地点'),'appearance_time':v.get('出现时间'),'model_id':None,'initial':{},'sources':{'overview':rec['rows'],'initial':st.get((p,),{}).get('rows',{})}}
  need(ent['name'],'missing pet name')
  for sk,label in STATS.items():
   pair={k:number(v2.get('初始'+label+cn)) for k,cn in [('min','下限'),('max','上限')]}
   text=v.get('初始'+label)
   m=re.fullmatch(r'(\d+)\s*[-~～−—至]\s*(\d+)',text) if text else None
   if m:
    for n,field in enumerate(['min','max']):
     x=int(m.group(n+1))
     if pair[field] is None:pair[field]=x
     elif pair[field]!=x:conf.append(dict(pid=pid,field=f'initial.{sk}.{field}',kept=pair[field],other=x,priority='bounds sheet > overview range'))
   ent['initial'][sk]=pair
  if pid in loc:
   ln,lr=loc[pid];ls['linked']+=1;ent['sources']['local']={'row':ln,'evidence':lr['source_ref']}
   for k in ('name','category','attribute_category','core_category'):
    x=lr.get(k)
    if not x:continue
    if ent[k] is None:ent[k]=x
    elif x!=ent[k]:conf.append(dict(pid=pid,field=k,kept=ent[k],other=x,priority='codex > explicit local bridge',row=ln))
   ent['model_id']=(lr.get('model_id') or '').strip() or None
   # A model ID and a name are not a species bridge. An author must explicitly
   # attest to the type, client version, source and six initial-bound units.
   typ=(lr.get('species_type_id') or '').strip()
   if typ:
    need(typ.isascii() and typ.isdecimal() and len(typ)<=12 and str(int(typ))==typ,'invalid bridge species_type_id')
    need(lr.get('client_version')=='5670' and lr.get('bound_semantics')=='individual_initial_integer_points','bridge species link requires a supported version and equivalent initial stat units')
    ent['sources']['species_bound_bridge']={'type_id':typ,'client_version':lr['client_version'],'bound_semantics':lr['bound_semantics'],'source_ref':lr['source_ref'],'row':ln,'codex_fields':[k for k,q in ent['initial'].items() if q['min'] is not None and q['max'] is not None],'codex_bounds':{k:[edge for edge,val in q.items() if val is not None] for k,q in ent['initial'].items()}}
    if reviewed:ent['sources']['species_bound_bridge']['reviewed']=proof
   for sk,pair in ent['initial'].items():
    for end,vv in pair.items():
     x=number(lr.get('initial_'+sk+'_'+end))
     if x is None:continue
     if vv is None:pair[end]=x
     elif vv!=x:conf.append(dict(pid=pid,field=f'initial.{sk}.{end}',kept=vv,other=x,priority='codex > same initial bound in reviewed multisource bridge' if reviewed else 'codex > same initial bound in explicit local bridge',row=ln))
  for pair in ent['initial'].values():need(pair['min'] is None or pair['max'] is None or pair['min']<=pair['max'],'reversed initial attribute range')
  g=indexed[p]
  ent.update(maps=list(dict.fromkeys(c['values']['地图'] for c in g['地图分布'] if c['values'].get('地图'))),star_skill_count=len(g['星级技能明细']),star_node_count=len(g['星级速查']),shape_count=number(v.get('可选形态数')),form_action_count=len(g['形态动作']))
  pets.append(ent)
 need(pets,'empty pet list');pets.sort(key=lambda it:it['pid'])
 out.mkdir(parents=True,exist_ok=True);stage=Path(tempfile.mkdtemp(prefix='.codex-stage-',dir=out));pub=None
 try:
  tag='snapshot-'+uuid.uuid4().hex;metadata={}
  for i,(name,tab) in enumerate(tables.items(),1):
   file=f'table-{i:02}.jsonl';lined(stage/file,tab.values());metadata[name]={'file':tag+'/'+file,'rows':len(tab),'key':KEYS[name]}
  for i,(name,rows) in enumerate(aux.items(),1):
   file=f'layout-{i:02}.jsonl';lined(stage/file,rows);metadata[name]={'file':tag+'/'+file,'rows':len(rows),'layout_only':True}
  lined(stage/'conflicts.jsonl',conf)
  obj={'schema':'kx.codex/1','pet_count':len(pets),'pets':pets,'source':info,'local':ls,'tables':metadata,'conflict_count':len(conf),'conflicts_file':tag+'/conflicts.jsonl','priority':['codex XLSX','codex CSV ZIP','local explicitly equivalent initial attributes'],'snapshot':tag}
  dump(stage/'catalog.json',obj)
  need(json.loads((stage/'catalog.json').read_text(encoding='utf-8'))['pet_count']==len(pets),'index verification failed')
  pub=out/tag;stage.rename(pub)
  # Single atomic commit: previously active index references its own immutable snapshot.
  os.replace(pub/'catalog.json',out/'catalog.json')
 except BaseException:
  if stage.exists():shutil.rmtree(stage)
  raise
 result={'ok':True,'pet_count':len(pets),'tables':len(tables),'conflicts':len(conf),'linked':ls['linked'],'output':str(out/'catalog.json')}
 if review_report is not None:result['reviewed']={**review_report,'mode':'reviewed_import','writes':True}
 return result
def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--source',type=Path,action='append',required=True);p.add_argument('--output',type=Path);p.add_argument('--local-root',type=Path);p.add_argument('--bridge',type=Path)
 group=p.add_mutually_exclusive_group();group.add_argument('--preview-reviewed',action='store_true',help='只读预览人工多源核对的魔灯初始六维差异，不写索引');group.add_argument('--reviewed-bridges',action='store_true',help='明确选择应用已复核魔灯桥；默认关闭')
 a=p.parse_args()
 try:
  if a.preview_reviewed:
   need(a.output is None and a.bridge is None,'preview is read-only; do not supply --output or --bridge')
   from review_pet_bridge import review
   tables,*_=read_sources(discover(a.source));_,_,report=review(a.local_root,tables)
   print(json.dumps(report,ensure_ascii=False));return 0
  print(json.dumps(build(a.source,a.output,a.local_root,a.bridge,a.reviewed_bridges),ensure_ascii=False));return 0
 except (OSError,ValueError,KeyError,ET.ParseError,zipfile.BadZipFile,RuntimeError,csv.Error) as e:print(json.dumps({'ok':False,'error':str(e)},ensure_ascii=False),file=sys.stderr);return 1
if __name__=='__main__':raise SystemExit(main())
