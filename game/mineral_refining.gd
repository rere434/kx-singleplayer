extends RefCounted
## Explicit local processing extension. Original commodity IDs and historical repair categories are independent facts.
const R=preload("res://game/role_creation.gd")
const DB=preload("res://runtime/content_db.gd")
const KEY="local_mineral_refining_v1"
const CFG="res://rules/mineral_refining.json";const OVER="user://mineral_refining.local.json"
const FAMILY={"110":["4111000","白银矿石"],"120":["4112000","青铜矿石"],"121":["4112100","黄铜矿石"]}
const CAP=999999
const MAX_EVENTS=4096
var root="";var source_path="";var source_sha="";var rows={};var cfg={};var why="";var stamp=[]
var pending={};var bound={};var next_token=0
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if not c is Dictionary or c.size()!=7 or c.get("schema")!="kx.mineral-refining/1":return {}
	var d=DirAccess.open("user://");if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ);if f==null or f.get_length()>1024:return {}
		var raw=f.get_as_text();var o=JSON.parse_string(raw)
		if not o is Dictionary or o.is_empty():return {}
		for k in o:
			if k=="schema" or not c.has(k) or raw.count('"'+str(k)+'"')!=1:return {}
			c[k]=o[k]
	if not c.get("enabled") is bool or not R._exact_int(c.get("q5_input_units"),5,9999) or not R._exact_int(c.get("extra_input_per_grade"),1,9999) or not R._exact_int(c.get("silver_per_refined_item"),1,1000000) or not R._exact_int(c.get("repair_q5_chance"),1,100) or not R._exact_int(c.get("repair_chance_per_grade"),0,25):return {}
	return c
static func target(family:String,grade:int)->String:
	return str(int(FAMILY[family][0])+(grade-1)*10) if FAMILY.has(family) and (grade==1 or grade>=5 and grade<=9) else ""
static func family_of(item:String)->String:
	for f in FAMILY:
		for q in [1,5,6,7,8,9]:
			if target(f,q)==item:return f
	return ""
static func grade_of(id:String)->int:
	var f=family_of(id);return 0 if f=="" else floori((int(id)-int(FAMILY[f][0]))/10.0)+1
static func allowance_for_grade(rank:int)->String:
	# Historical KX special repair: good=brass, upper=bronze, fine/immortal=silver.
	return "121" if rank==1 else "120" if rank==2 else "110" if rank in [3,4] else ""
static func cost_for(c:Dictionary,q:int)->int:return int(c.q5_input_units)+(q-5)*int(c.extra_input_per_grade)
static func chance_for(c:Dictionary,q:int)->int:return mini(100,int(c.repair_q5_chance)+(q-5)*int(c.repair_chance_per_grade))
func cancel():pending={};bound={}
func setup(path:String)->bool:
	root=path;rows={};cfg=config();stamp=[];source_path="";source_sha="";why="";cancel()
	if cfg.is_empty() or not cfg.enabled:why="本机矿石提纯默认关闭或配置无效。";return false
	var db=DB.new();db.root_path=path;var version=db._safe_file(["version.dat"])
	var ver=FileAccess.open(version,FileAccess.READ) if version!="" else null
	if ver==null or ver.get_length()>128 or ver.get_as_text().strip_edges()!="5670":why="仅已核5670原物料编号。";return false
	source_path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(source_path,FileAccess.READ) if source_path!="" else null
	if f==null or f.get_length()<1 or f.get_length()>64*1024*1024:why="缺原物料表。";return false
	var raw=f.get_buffer(f.get_length())
	if raw.size()!=f.get_length() or raw.has(0):why="原物料表非完整明文。";return false
	var hc=HashingContext.new();hc.start(HashingContext.HASH_SHA256);hc.update(raw);source_sha=hc.finish().hex_encode()
	stamp=[source_path,FileAccess.get_modified_time(source_path),f.get_length()]
	var lines=raw.get_string_from_utf8().trim_prefix("\uFEFF").split("\n");var h=lines[0].trim_suffix("\r").split("\t");var col={}
	var zeros=["uEmoneyPrice","uIDAction","unMonopoly","ucUseRule","ucRequiredProfession","ucRequiredSex","usRequiredLevel","ucPackNumLimit"]
	for k in ["uID","szName","strTypeDesc","strDesc","uPrice","uAmountLimit"]+zeros:
		if h.count(k)!=1:why="原物料字段未核。";return false
		col[k]=h.find(k)
	var expected={}
	for family in FAMILY:
		for quality in [1,5,6,7,8,9]:expected[target(family,quality)]=[family,quality,"品质%d%s"%[quality,FAMILY[family][1]]]
	var seen={};var bad={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r")
		if col.uID==0 and not expected.has(line.get_slice("\t",0)):continue
		var a=line.split("\t");if a.size()<=col.uID or not expected.has(a[col.uID]):continue
		var id=a[col.uID]
		if seen.has(id):bad[id]=true;continue
		seen[id]=true;var fact=expected[id]
		if a.size()!=h.size() or a[col.szName]!=fact[2] or a[col.strTypeDesc]!=fact[2] or a[col.strDesc]!="无" or a[col.uPrice]!="1000" or a[col.uAmountLimit]!="1000":bad[id]=true;continue
		var ok=true;for k in zeros:ok=ok and a[col[k]]=="0"
		if not ok:bad[id]=true;continue
		rows[id]={"family":fact[0],"grade":fact[1],"name":fact[2]}
	for id in bad:rows.erase(id)
	if rows.is_empty():why="未核可选本机提纯的原矿族。";return false
	return true
func current(deep:bool=false)->bool:
	if cfg.is_empty() or cfg!=config() or not cfg.enabled or rows.is_empty() or stamp.size()!=3:return false
	var db=DB.new();db.root_path=root;var v=db._safe_file(["version.dat"])
	var vf=FileAccess.open(v,FileAccess.READ) if v!="" else null
	if vf==null or vf.get_length()>128 or vf.get_as_text().strip_edges()!="5670":return false
	var file=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(file,FileAccess.READ) if file!="" else null
	return f!=null and [file,FileAccess.get_modified_time(file),f.get_length()]==stamp and (not deep or FileAccess.get_sha256(file)==source_sha)
static func owner(p:Dictionary)->String:
	var r=R.get_role(p)
	return "" if r.is_empty() else "%s|%d|%s|%s"%[r.name,r.school_id,r.avatar,r.starter_type]
static func blank(p:Dictionary)->Dictionary:return {"v":1,"owner":owner(p),"events":[]}
static func inspect(p:Dictionary)->Dictionary:
	var own=owner(p);var ledger=p.get(KEY,blank(p));var processed={};var spent={};var outputs={};var used={}
	if own=="" or not ledger is Dictionary or ledger.size()!=3 or ledger.get("owner")!=own or not R._exact_int(ledger.get("v"),1,1) or not ledger.get("events") is Array or ledger.events.size()>MAX_EVENTS:return {}
	var n=0
	for x in ledger.events:
		n+=1
		if not x is Array or x.size()<3 or not R._exact_int(x[0],n,n) or not x[1] is String:return {}
		match x[1]:
			"process":
				if x.size()!=5 or not FAMILY.has(x[2]) or not R._exact_int(x[3],1,CAP) or not x[4] is String or x[4].length()!=64:return {}
				processed[x[2]]=int(processed.get(x[2],0))+int(x[3])
			"refine":
				if x.size()!=8 or not FAMILY.has(x[2]) or not x[3] is String or grade_of(x[3])<5 or family_of(x[3])!=x[2] or not R._exact_int(x[4],5,49995) or not R._exact_int(x[5],1,20) or not R._exact_int(x[6],int(x[5]),20000000) or not x[7] is String or x[7].length()!=64:return {}
				spent[x[2]]=int(spent.get(x[2],0))+int(x[4])*int(x[5])
				if int(spent[x[2]])>int(processed.get(x[2],0)):return {}
				outputs[x[3]]=int(outputs.get(x[3],0))+int(x[5])
			"repair":
				if x.size()!=9 or not x[2] is String or grade_of(x[2])<5 or not x[3] is String or not x[3].is_valid_int() or not R._exact_int(x[4],1,1000000000) or not R._exact_int(x[5],1,100) or not R._exact_int(x[6],0,99) or not x[7] is bool or x[7]!=(int(x[6])<int(x[5])) or not R._exact_int(x[8],1,1000000):return {}
				used[x[2]]=int(used.get(x[2],0))+1
				if int(used[x[2]])>int(outputs.get(x[2],0)):return {}
			_:return {}
	return {"ledger":ledger,"processed":processed,"spent":spent,"outputs":outputs,"used":used}
static func credit(p:Dictionary,family:String)->int:
	var l=inspect(p);var id=target(family,1);var inv=p.get("inventory",{});if not inv is Dictionary:return 0
	var actual=inv.get(id,0)
	return mini(int(l.processed.get(family,0))-int(l.spent.get(family,0)),int(actual)) if not l.is_empty() and id!="" and R._exact_int(actual,0,CAP) else 0
static func owned(p:Dictionary,id:String)->int:
	var l=inspect(p);var inv=p.get("inventory",{});if not inv is Dictionary:return 0
	var actual=inv.get(id,0)
	return mini(int(l.outputs.get(id,0))-int(l.used.get(id,0)),int(actual)) if not l.is_empty() and grade_of(id)>=5 and R._exact_int(actual,0,CAP) else 0
# Call from actual raw processing's same uncommitted candidate. No extra payment or output.
static func record(before:Dictionary,after:Dictionary,cargo:Dictionary,source:String)->Dictionary:
	var c=config()
	if c.is_empty() or not c.enabled:return {"ok":true,"count":0}
	var chosen=[];for f in cargo:
		if FAMILY.has(f):chosen.append(f)
	if chosen.is_empty():return {"ok":true,"count":0}
	var api=new()
	if not api.setup(source):return no("提纯已启用但原矿源不齐；请修正或关闭提纯，再继续普通加工。原货未动。")
	var l=inspect(before)
	if l.is_empty() or l.ledger.events.size()+chosen.size()>MAX_EVENTS:return no("本机提纯流水异常或已满；原货保留。")
	var d=l.ledger.duplicate(true)
	for f in chosen:
		var id=target(f,1);var qty=cargo[f];var left=before.get("inventory",{}).get(id,0);var right=after.get("inventory",{}).get(id,0)
		if not api.rows.has(id) or not R._exact_int(qty,1,CAP) or not R._exact_int(left,0,CAP) or not R._exact_int(right,int(left)+int(qty),int(left)+int(qty)):return no("实际原料转入未核，原货保持。")
		d.events.append([d.events.size()+1,"process",f,int(qty),api.source_sha])
	after[KEY]=d
	if inspect(after).is_empty():return no("候选原矿流水未通过，原货保留。")
	return {"ok":true,"count":chosen.size(),"message":"原加工新额度已记入本机提纯账。"}
func check(p:Dictionary,family:String,q:int,qty:int)->Dictionary:
	if not current() or not p.get("inventory") is Dictionary or not FAMILY.has(family) or q<5 or q>9 or qty<1 or qty>20:return no("本机提纯已关闭、源或选择无效。")
	var target_id=target(family,q);var base_id=target(family,1)
	if not rows.has(base_id) or not rows.has(target_id) or R.get_role(p).is_empty():return no("原矿族、品质或实际角色未核。")
	var l=inspect(p)
	if l.is_empty() or l.ledger.events.size()>=MAX_EVENTS:return no("提纯流水异常或已满。")
	var unit=cost_for(cfg,q);var fee=int(cfg.silver_per_refined_item)*qty
	if credit(p,family)<unit*qty:return no("需实际加工后仍在随身背包的品质1矿%d单位；可用%d。"%( [unit*qty,credit(p,family)]))
	if not R._exact_int(p.get("gold"),fee,2100000000):return no("普通币不足。")
	if not R._exact_int(p.get("inventory",{}).get(target_id,0),0,CAP-qty):return no("目标矿库存超限。")
	return {"ok":true,"family":family,"grade":q,"qty":qty,"input":base_id,"output":target_id,"unit":unit,"fee":fee,"message":"本机提纯：实际%s×%d → %s×%d，付%d普通币。不是官服品质生成公式。确认？"%[rows[base_id].name,unit*qty,rows[target_id].name,qty,fee]}
func quote(p:Dictionary,family:String,q:int,qty:int)->Dictionary:
	cancel();var x=check(p,family,q,qty);if not x.ok:return x
	next_token+=1;bound=p;pending={"token":next_token,"before":p.duplicate(true),"check":x.duplicate(true),"source":source_sha}
	x.token=next_token;return x
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token or not is_same(p,bound) or not writer.is_valid():return no("报价失效，未消耗矿。")
	var t=pending;cancel();if p!=t.before or not current(true) or t.source!=source_sha:return no("源或参数或库存已改，未消耗矿。")
	var x=t.check;var q=check(p,x.family,x.grade,x.qty)
	if not q.ok or q!=x:return no("实际余额或矿量已改，未消耗。")
	var c=p.duplicate(true);var l=inspect(c).ledger.duplicate(true)
	var rest=int(c.inventory[q.input])-int(q.unit)*int(q.qty)
	if rest==0:c.inventory.erase(q.input)
	else:c.inventory[q.input]=rest
	c.inventory[q.output]=int(c.inventory.get(q.output,0))+int(q.qty);c.gold=int(c.gold)-int(q.fee)
	l.events.append([l.events.size()+1,"refine",q.family,q.output,q.unit,q.qty,q.fee,source_sha]);c[KEY]=l
	if inspect(c).is_empty():return no("矿石账守恒未过。")
	var saved=writer.call(c)
	if not saved is Dictionary or not saved.get("ok",false):return no("存档失败；银、矿均不动。")
	p.assign(c);return {"ok":true,"message":"已保存实际原矿提纯；"+rows[q.output].name+" ×"+str(q.qty)}
func repair_candidates(p:Dictionary,rank:int)->Array:
	var f=allowance_for_grade(rank);var out=[]
	if f=="" or not current():return out
	for q in range(5,10):
		var id=target(f,q);var held=owned(p,id)
		if held>0 and rows.has(id):out.append({"id":id,"name":rows[id].name,"held":held,"chance":chance_for(cfg,q)})
	return out
func repair_check(p:Dictionary,id:String,rank:int,deep:bool=false)->Dictionary:
	var f=allowance_for_grade(rank);var l=inspect(p)
	if not current(deep) or f=="" or not rows.has(id) or rows[id].family!=f or grade_of(id)<5 or owned(p,id)<1 or l.is_empty() or l.ledger.events.size()>=MAX_EVENTS:return no("需同原品质类别的实际本机提纯矿与可核流水；不是品质10金矿。")
	return {"ok":true,"id":id,"name":rows[id].name,"chance":chance_for(cfg,grade_of(id)),"grade":grade_of(id),"message":"该原类别矿石已核，成功率仅本机参数。"}
func stage_repair(p:Dictionary,id:String,gear:String,uid:int,rank:int,chance:int,fee:int)->Dictionary:
	# Caller has already validated the marked gear and is building an atomic save candidate.
	var q=repair_check(p,id,rank,true)
	if not q.ok or q.chance!=chance or not gear.is_valid_int() or not R._exact_int(uid,1,1000000000) or not R._exact_int(fee,1,1000000):return no("实际材料/品质/概率/个体变更，候选不结算。")
	var l=inspect(p).ledger.duplicate(true)
	var role=R.get_role(p)
	if role.is_empty():return no("正式个体不明确。")
	# Persisted receipt index and exact gear UID make storage failure/retry use the same roll.
	var key="kx-mine/1|%s|%s|%d|%s|%d"%[str(role.get("name","")),gear,uid,id,l.events.size()+1]
	var roll=int(key.sha256_buffer().decode_u32(0)%100);var success=roll<chance
	var left=int(p.inventory[id])-1
	if left==0:p.inventory.erase(id)
	else:p.inventory[id]=left
	l.events.append([l.events.size()+1,"repair",id,gear,uid,chance,roll,success,fee]);p[KEY]=l
	if inspect(p).is_empty():return no("矿石修理交易账未过。")
	return {"ok":true,"success":success,"roll":roll,"chance":chance,"material":id}
