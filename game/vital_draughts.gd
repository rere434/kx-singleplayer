extends RefCounted
## Verified native 106/107/108/109/110 consumables; timed local interpretation, never permanent attribute points.
const Db=preload("res://runtime/content_db.gd")
const Role=preload("res://game/role_creation.gd")
const Care=preload("res://game/pet_care.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const KEY="singleplayer_vital_draughts"
const UNIT="vital_draughts"
const POLICY="res://rules/vital_draughts.json"
const LOCAL="user://vital_draughts.local.json"
const FACTS={
	"1100025":["小神丹","max_hp",300],
	"1100026":["筑基丹","max_hp",500],
	"1100027":["立成丹","max_hp",750],
	"1100028":["混元丹","max_hp",1000],
	"1100029":["活血壮筋丹","max_hp",1250],
	"1100030":["落月丹","max_mp",150],
	"1100031":["回灵丹","max_mp",300],
	"1100032":["仙灵丹","max_mp",450],
	"1100033":["天语丹","max_mp",600],
	"1100034":["九转太极丹","max_mp",800],
	"1100045":["返元露","spd",100],
	"1100046":["五味丹","spd",200],
	"1100047":["五灵丹","spd",300],
	"1100048":["虎跃猛筋散","spd",400],
	"1100049":["迅风神行散","spd",500],
	"1100035":["断肠草","outgoing_damage_pct",1],
	"1100036":["百叶断肠草","outgoing_damage_pct",2],
	"1100037":["千叶断肠草","outgoing_damage_pct",3],
	"1100038":["太－硫断肠草","outgoing_damage_pct",4],
	"1100039":["太－雄断肠草","outgoing_damage_pct",5],
	"1100040":["珍黄丸","incoming_reduce_pct",1],
	"1100041":["正露丸","incoming_reduce_pct",2],
	"1100042":["乾坤丸","incoming_reduce_pct",3],
	"1100043":["震神丸","incoming_reduce_pct",4],
	"1100044":["龟鹤长命丸","incoming_reduce_pct",5]
}
const CAPACITY_STATS=["max_hp","max_mp"]
const COMBAT_STATS=["outgoing_damage_pct","incoming_reduce_pct"]
const STATS=["max_hp","max_mp","spd","outgoing_damage_pct","incoming_reduce_pct"]
static func stat_title(stat:String)->String:return {"max_hp":"生命上限","max_mp":"法力上限","spd":"敏捷","outgoing_damage_pct":"直接伤害提高","incoming_reduce_pct":"直接受伤减免"}.get(stat,"未知")
static func amount_text(stat:String,amount:int)->String:return str(amount)+("%" if stat in COMBAT_STATS else "")
static func source_tail(fact:Array,ending:String)->String:
	match fact[1]:
		"spd":return "增加%d点敏捷，"%fact[2]+ending
		"outgoing_damage_pct":return "增加%d%%的伤害，"%fact[2]+ending
		"incoming_reduce_pct":return "被伤害可减免%d%%，"%fact[2]+ending
	return "增加%d点的%s上限，"%[fact[2],"hp" if fact[1]=="max_hp" else "mp"]+ending
static func group_enabled(policy:Dictionary,stat:String)->bool:
	if stat=="spd":return bool(policy.get("agility_enabled",false))
	if stat=="outgoing_damage_pct":return bool(policy.get("damage_bonus_enabled",false))
	if stat=="incoming_reduce_pct":return bool(policy.get("damage_reduce_enabled",false))
	return true
var root=""
var path=""
var source_sha=""
var items={}
var unavailable={}
var cfg={}
var births
var why=""
var pending={}
var serial=0
var clock:Callable
static func same_data(a,b)->bool:
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return false
		for key in a:
			if not b.has(key) or not same_data(a[key],b[key]):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not same_data(a[i],b[i]):return false
		return true
	if (a is int or a is float) and (b is int or b is float):return a==b
	return typeof(a)==typeof(b) and a==b
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func integer(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func rules()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not d is Dictionary or d.get("schema")!="kx.vital-draughts/1":return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text())
		if not patch is Dictionary:return {}
		for k in patch:
			if k not in ["enabled","duration_seconds","agility_enabled","agility_duration_seconds","damage_bonus_enabled","damage_bonus_duration_seconds","damage_reduce_enabled","damage_reduce_duration_seconds"]:return {}
			d[k]=patch[k]
	for key in ["enabled","agility_enabled","damage_bonus_enabled","damage_reduce_enabled"]:
		if not d.get(key) is bool:return {}
	for key in ["duration_seconds","agility_duration_seconds","damage_bonus_duration_seconds","damage_reduce_duration_seconds"]:
		if not integer(d.get(key),1,1800):return {}
	return d
func fault(s:String)->bool:why=s;items.clear();return false
func now()->int:return int(clock.call()) if clock.is_valid() else int(Time.get_unix_time_from_system())
func load_source(base:String,ledger=null)->bool:
	root=base;births=ledger;path="";source_sha="";items={};unavailable={};why="";pending={};cfg=rules()
	if cfg.is_empty() or not cfg.enabled:return fault("本机临时上限丹关闭或参数不合法。")
	var db=Db.new();db.root_path=base
	path=db._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()<1 or f.get_length()>64*1024*1024:return fault("缺已核物品明文。")
	var raw=f.get_buffer(f.get_length())
	if raw.size()!=f.get_length() or raw.has(0):return fault("原物品表不完整或非明文。")
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(raw);source_sha=hash.finish().hex_encode()
	var lines=raw.get_string_from_utf8().trim_prefix("\uFEFF").split("\n")
	var h=lines[0].trim_suffix("\r").split("\t");var cols={}
	var zeros=["ucUseRule","uIDAction","usRequiredLevel","ucRequiredSex","ucRequiredProfession","unReqStatus","unAttrValueAdd_0","unAttrValueAdd_1"]
	for k in ["uID","szName","strTypeDesc","strDesc","uAmountLimit"]+zeros:
		if h.count(k)!=1:return fault("上限药原表头不符："+k)
		cols[k]=h.find(k)
	var seen={};var rejected={}
	for i in range(1,lines.size()):
		var line=lines[i].trim_suffix("\r")
		if cols.uID==0 and not FACTS.has(line.get_slice("\t",0)):continue
		if line.length()>32000:return fault("原表行超过限制。")
		var row=line.split("\t")
		if row.size()<=cols.uID or not FACTS.has(row[cols.uID]):continue
		var id=row[cols.uID];var fact=FACTS[id]
		var valid=row.size()==h.size() and not seen.has(id) and row[cols.szName]==fact[0] and row[cols.strTypeDesc]=="丹药" and row[cols.uAmountLimit]=="1"
		var tail=source_tail(fact,"持续至早上7点。")
		valid=valid and row[cols.strDesc].contains("作用于人、元婴、幻兽、婴儿") and row[cols.strDesc].ends_with(tail)
		for k in zeros:valid=valid and row[cols[k]]=="0"
		if not valid:rejected[id]=true;continue
		seen[id]={"name":fact[0],"stat":fact[1],"amount":fact[2],"description":row[cols.strDesc]}
	for id in FACTS:
		if not group_enabled(cfg,FACTS[id][1]):unavailable[id]="该独立临时丹药组已关闭";continue
		if seen.has(id) and not rejected.has(id):items[id]=seen[id]
		else:unavailable[id]="原版数值/对象/持续说明未核"
	if items.is_empty():return fault("本机未匹配任一临时上限丹原记录。")
	return true
func current()->bool:
	var db=Db.new();db.root_path=root
	var policy=rules()
	return why=="" and not items.is_empty() and not policy.is_empty() and policy.enabled and db._safe_file(["ini","sdb_tsv","ItemType.tsv"])==path and FileAccess.get_sha256(path)==source_sha
func target(p:Dictionary,key:String)->Dictionary:
	var owner=Yuan.owner(p)
	if owner.is_empty():return {}
	if key=="hero":return {"key":"hero","name":str(owner.name)}
	if key=="yuan":
		var y=Yuan.status(p)
		return {"key":"yuan","name":"本人元婴"} if y.ok and y.exists and Yuan.source_ok(root) else {}
	if not key.begins_with("pet/"):return {}
	var roster_key=key.substr(4)
	var who=Care.new().subject(p,roster_key)
	if who.is_empty() or who.uid=="" or births==null or not births.inspect(who.pet).ok:return {}
	return {"key":"pet:"+who.uid,"name":who.name,"roster":roster_key}
func ledger(p:Dictionary,t:int)->Dictionary:
	var owner=Yuan.owner(p)
	if owner.is_empty() or not integer(t,1,4102444800):return {}
	if not p.has(KEY):return {"version":1,"owner":owner,"last_clock":t,"targets":{}}
	var d=p[KEY]
	if not d is Dictionary or d.size()!=4 or not integer(d.get("version"),1,1) or not Yuan.owner_matches(d.get("owner"),owner) or not integer(d.get("last_clock"),1,t) or not d.get("targets") is Dictionary or d.targets.size()>256:return {}
	for k in d.targets:
		if not k is String or (k not in ["hero","yuan"] and (not k.begins_with("pet:") or k.length()<5 or k.length()>164)):return {}
		var sub=d.targets[k]
		if not sub is Dictionary or sub.size()>STATS.size():return {}
		for stat in sub:
			var rec=sub[stat]
			if stat not in STATS or not rec is Dictionary or rec.size()!=3 or not FACTS.has(rec.get("item","")) or FACTS[rec.item][1]!=stat or not integer(rec.get("at"),1,int(d.last_clock)) or not integer(rec.get("until"),int(rec.at)+1,int(rec.at)+1800):return {}
	return d.duplicate(true)
func active_records(p:Dictionary,key:String,t:int,agility_allowed:bool=true,live_policy:Dictionary={})->Dictionary:
	var d=ledger(p,t);var who=target(p,key);var out={}
	if d.is_empty() or who.is_empty():return out
	for stat in d.targets.get(who.key,{}):
		if (stat=="spd" and not agility_allowed) or (not live_policy.is_empty() and not group_enabled(live_policy,stat)):continue
		var rec=d.targets[who.key][stat]
		if int(rec.until)>t and items.has(rec.item):
			out[stat]={"amount":int(FACTS[rec.item][2]),"until":int(rec.until),"at":int(rec.at),"item":rec.item}
	return out
func battle_snapshot(p:Dictionary)->Dictionary:
	if not p.has(KEY) or not current():return {}
	var t=now();var d=ledger(p,t);if d.is_empty():return {}
	var live=rules();var allow_speed=live.get("agility_enabled",false)
	var out={}
	for key in ["hero","yuan"]:
		var r=active_records(p,key,t,allow_speed,live)
		if not r.is_empty():out[key]=r
	for k in p.get("pets",{}):
		var pet=p.pets[k]
		if not pet is Dictionary or not pet.get("birth6") is Dictionary or not d.targets.has("pet:"+str(pet.birth6.get("uid",""))):continue
		var r=active_records(p,"pet/"+k,t,allow_speed,live)
		if not r.is_empty():out["pet/"+k]=r
	return out
func duration(stat:String)->int:return int(cfg.get({"spd":"agility_duration_seconds","outgoing_damage_pct":"damage_bonus_duration_seconds","incoming_reduce_pct":"damage_reduce_duration_seconds"}.get(stat,"duration_seconds"),0))
func check(p:Dictionary,key:String,id:String,t:int)->Dictionary:
	var who=target(p,key)
	if who.is_empty() or not items.has(id) or not p.get("inventory") is Dictionary:return no("实际本人/元婴/带身份的自有幻兽或原丹药未核。")
	var count=p.inventory.get(id,0)
	if not integer(count,1,999999):return no("背包没有可用的这颗原丹药。")
	var d=ledger(p,t)
	if d.is_empty():return no("临时记录格式异常、归属不符或本机时间倒退。")
	var selected=items[id];var stat=selected.stat;var old=d.targets.get(who.key,{}).get(stat,{})
	if not old.is_empty() and int(old.until)>t and int(FACTS[old.item][2])>=int(selected.amount):return no("同项已有同等或更强药效，未消耗。")
	var new_seconds=duration(stat)
	if new_seconds<1:return no("本机时长未核。")
	return {"ok":true,"message":"给%s服用%s：%s +%s，持续%d秒？同项替换而不叠加。"%[who.name,selected.name,stat_title(stat),amount_text(stat,selected.amount),new_seconds],"who":who,"item":id,"stat":stat,"count":int(count),"ledger":d,"old":old,"duration":new_seconds}
func quote(p:Dictionary,key:String,id:String)->Dictionary:
	pending={}
	if not current() or cfg!=rules():return no("原物品或当前本机规则变更，请重开窗口。")
	var q=check(p,key,id,now())
	if not q.ok:return q
	serial+=1;pending={"token":serial,"key":key,"quote":q.duplicate(true)}
	q.token=serial;return q
func cancel()->void:pending={}
func commit(p:Dictionary,token:int,writer:Callable)->Dictionary:
	if pending.is_empty() or pending.token!=token:return no("预览取消或已结算。")
	var q=pending.duplicate(true);pending={}
	if not current() or rules()!=cfg or not writer.is_valid():return no("原源/规则或存档权限改变。")
	var t=now();var live=check(p,q.key,q.quote.item,t)
	if not live.ok:return live
	# Last-clock may naturally advance for a new ledger. Compare actual saved state,
	# identity, count, preceding effect and quoted duration, not wall-clock seconds.
	for key in ["who","item","stat","count","old","duration"]:
		if not same_data(live[key],q.quote[key]):return no("对象、库存或药效已改变，请重新预览。")
	if p.has(KEY) and not same_data(live.ledger,q.quote.ledger):return no("另一项药效已变更，请重新预览。")
	var next=p.duplicate(true);var d=live.ledger;d.last_clock=t
	for target_key in d.targets.keys():
		for stat in d.targets[target_key].keys():
			if int(d.targets[target_key][stat].until)<=t:d.targets[target_key].erase(stat)
		if d.targets[target_key].is_empty():d.targets.erase(target_key)
	var stable=live.who.key
	if not d.targets.has(stable):d.targets[stable]={}
	if d.targets.size()>256:return no("药效记录容量已满。")
	d.targets[stable][live.stat]={"item":live.item,"at":t,"until":t+live.duration}
	next[KEY]=d
	if live.count==1:next.inventory.erase(live.item)
	else:next.inventory[live.item]=live.count-1
	var saved=writer.call(next)
	if not saved is Dictionary or not saved.get("ok",false):return no("保存失败：丹药和临时状态不变。")
	p.inventory=next.inventory;p[KEY]=next[KEY]
	return {"ok":true,"message":"已服用临时丹药。下一场按有效时间载入，过期自动回落。"}
static func apply_unit(u:Dictionary,records:Dictionary,t:int)->void:
	if u.get("side")!="ally" or u.has(UNIT):return
	var applied={}
	for key in STATS:
		var rec=records.get(key,{})
		if rec.is_empty() or int(rec.until)<=t or not FACTS.has(rec.item) or FACTS[rec.item][1]!=key:continue
		var amount=int(FACTS[rec.item][2])
		if key=="spd":u.spd=int(u.spd)+amount
		elif key in CAPACITY_STATS:
			var current_key=key.trim_prefix("max_")
			var was_full=int(u[current_key])==int(u[key]);var alive=int(u.hp)>0
			u[key]=int(u[key])+amount
			if was_full and alive:u[current_key]=int(u[current_key])+amount
		applied[key]=rec.duplicate(true)
	if not applied.is_empty():u[UNIT]=applied
static func expire_unit(u:Dictionary,t:int)->bool:
	if not u.has(UNIT):return false
	var changed=false
	for stat in u[UNIT].keys():
		var rec=u[UNIT][stat]
		if int(rec.at)<=t and int(rec.until)>t:continue
		if stat=="spd" or stat in CAPACITY_STATS:u[stat]=maxi(1,int(u[stat])-int(rec.amount))
		if stat in CAPACITY_STATS:
			var current_key=stat.trim_prefix("max_")
			u[current_key]=mini(int(u[current_key]),int(u[stat]))
		u[UNIT].erase(stat);changed=true
	if u[UNIT].is_empty():u.erase(UNIT)
	return changed


## A marker-only direct-damage layer. Never modifies attack, defense, HP or MP
## itself. Called once on positive direct totals after existing skill/core
## modifiers and before socket/wood/cap and segmentation/guardian transfer.
static func direct_pct(u:Dictionary,stat:String)->int:
	if u.get("side")!="ally" or stat not in COMBAT_STATS or not u.get(UNIT) is Dictionary:return 0
	var rec=u[UNIT].get(stat,{})
	if not rec is Dictionary or not FACTS.has(rec.get("item","")):return 0
	var fact=FACTS[rec.item]
	if fact[1]!=stat or not integer(rec.get("amount"),int(fact[2]),int(fact[2])):return 0
	return int(fact[2])
static func direct_damage(u:Dictionary,v:Dictionary,total:int)->int:
	if total<=0 or u.get("side") not in ["ally","enemy"] or v.get("side") not in ["ally","enemy"] or u.get("side")==v.get("side"):return total
	var out=direct_pct(u,"outgoing_damage_pct");var reduce=direct_pct(v,"incoming_reduce_pct")
	if out==0 and reduce==0:return total
	return maxi(1,roundi(float(total)*(100+out)*(100-reduce)/10000.0))
