extends RefCounted
## This is a non-rerolling paid revelation of an already-born local individual.
## Retained old/new UID receipt; never invents an official numerical identity badge.
const Hub=preload("res://game/family_incubator.gd")
const Packs=preload("res://game/egg_package.gd")
const KEY="native_family_appraisals"
const OVER="user://hatch_appraisal.local.json"
const LIMIT=4096
const CAP=1000000000
const FIELDS=["hp","mp","atk","def","agi","luck"]
const MEANINGS={"205347":["鉴定","金币"],"205350":["初始属性","成长率","幸运值"],"205352":["鉴定","同类"],"205357":["未鉴定","对比"],"205450":["金币","鉴定"]}
var hub
var house=null
var path="";var stamp="";var stamp_time=0;var length=0
static func no(s:String)->Dictionary:return {"ok":false,"message":s}
static func config()->Dictionary:
	var v=JSON.parse_string(FileAccess.get_file_as_string("res://rules/hatch_appraisal.json"))
	if not v is Dictionary or v.size()!=3 or v.get("schema")!="kx.hatch-appraisal/1":return {}
	var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(OVER.get_file()) or dir.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if not f or f.get_length()>1024:return {}
		var d=JSON.parse_string(f.get_as_text())
		if not d is Dictionary:return {}
		for k in d:
			if k not in ["assumed_native_gold_per_pet","native_gold_per_local_silver"]:return {}
			v[k]=d[k]
	if not Packs.n(v.get("assumed_native_gold_per_pet"),1,1000000) or not Packs.n(v.get("native_gold_per_local_silver"),1,1000000):return {}
	return v
func open(h)->bool:
	hub=h;house=null;path="";stamp=""
	if not hub or not hub.model or hub.model.births.version!="5670":return false
	var db=Packs.DB.new();db.root_path=hub.model.root;db._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	path=db._safe_file(["ini","StrRes.ini"]);var raw=Packs.Role._read(db,"ini/StrRes.ini",1048576)
	if path=="" or raw.is_empty() or raw.has(0):return false
	var good={}
	for line in db._decode(raw,db._utf8_probe(raw)).split("\n",false):
		var pos=line.find("=")
		if pos<0:continue
		var id=line.substr(0,pos).strip_edges()
		if not MEANINGS.has(id):continue
		if good.has(id):return false
		var text=line.substr(pos+1)
		for word in MEANINGS[id]:
			if not text.contains(word):return false
		good[id]=true
	if good.size()!=MEANINGS.size():return false
	stamp=Packs.digest(raw);length=raw.size();stamp_time=FileAccess.get_modified_time(path)
	return true
func current(deep=false)->bool:
	return stamp!="" and FileAccess.file_exists(path) and FileAccess.get_size(path)==length and FileAccess.get_modified_time(path)==stamp_time and (not deep or FileAccess.get_sha256(path)==stamp)
func record(p:Dictionary)->Dictionary:
	var owner=Packs.Rest.owner(p)
	if owner=="":return {}
	var d=p.get(KEY,{"schema":1,"owner":owner,"receipts":{}})
	if not d is Dictionary or d.size()!=3 or d.get("schema")!=1 or d.get("owner")!=owner or not d.get("receipts") is Dictionary or d.receipts.size()>LIMIT:return {}
	for uid in d.receipts:
		var r=d.receipts[uid]
		if not uid is String or uid=="" or uid.length()>160 or not r is Dictionary or r.size()!=7 or not r.get("type") is String or not str(r.type).is_valid_int() or not r.get("birth") is String or r.birth.length()!=64 or not r.get("source") is String or r.source.length()!=64 or not Packs.n(r.get("time"),1,Hub.H.MAX_TIME) or not Packs.n(r.get("native"),1,1000000) or not Packs.n(r.get("divisor"),1,1000000) or not Packs.n(r.get("silver"),1,1000000) or int(r.silver)!=ceili(float(r.native)/int(r.divisor)):return {}
	return d
func subjects(p:Dictionary)->Dictionary:
	var out={};var duplicate={}
	if not hub or not hub.model or hub.model.births==null:return out
	var home=p.get("singleplayer_home",{})
	var housed={}
	if home is Dictionary and home.get("pets") is Dictionary and not home.pets.is_empty():
		if house==null:
			house=preload("res://game/local_home.gd").new();house.prepare(hub.model.root)
		if house.signature!="" and house.fresh():
			var held=house.ledger(p)
			if not held.is_empty():housed=held.pets
	var bins={"roster":p.get("pets",{}),"home":housed}
	var fam=hub.state(p)
	if fam.is_empty():return {}
	for loc in ["roster","home","cell"]:
		var entries=bins[loc] if bins.has(loc) else fam.slots
		if not entries is Dictionary:return {}
		for k in entries:
			var obj=entries[k];var pet=obj.get("pet",{}) if loc=="cell" and obj is Dictionary else obj
			if not pet is Dictionary:continue
			var b=hub.model.births.inspect(pet)
			if not b.ok:continue
			var uid=b.uid
			if out.has(uid) or duplicate.has(uid):out.erase(uid);duplicate[uid]=true;continue
			out[uid]={"uid":uid,"where":loc,"key":str(k),"type":str(pet.type_id),"name":pet.name,"born":b.born.duplicate(true),"current":b["values"].duplicate(true),"birth":str(pet.birth6.row_sha256),"due":int(obj.due) if loc=="cell" else 0}
	return out
static func known(d:Dictionary,s:Dictionary)->bool:
	if s.is_empty() or d.is_empty():return false
	var t=d.receipts.get(s.uid,{})
	return not t.is_empty() and t.type==s.type and t.birth==s.birth
func offer(p:Dictionary,selected:Array)->Dictionary:
	var cfg=config();var d=record(p)
	if cfg.is_empty() or d.is_empty() or not current():return no("缺原鉴定提示、参数或档案；未扣费。")
	if selected.is_empty() or selected.size()>10 or d.receipts.size()+selected.size()>LIMIT:return no("本次须选1到10个未鉴定的同种个体。")
	var list=subjects(p);var picks={};var species="";var t=hub.now()
	for uid in selected:
		if not uid is String or not list.has(uid) or picks.has(uid):return no("真实个体不存在或重复。")
		var s=list[uid]
		if s.due>t:return no("尚未孵出，不能鉴定。")
		if (species!="" and species!=s.type) or d.receipts.has(uid):return no("不同种或已经鉴定，未重复收费。")
		picks[uid]=[s.type,s.where,s.key,s.birth];species=s.type
	if not Packs.n(p.get("gold"),0,CAP):return no("随身银两记录不完整。")
	var ng=int(cfg.assumed_native_gold_per_pet);var div=int(cfg.native_gold_per_local_silver);var fee=ceili(float(ng)/div)*selected.size()
	if fee>int(p.gold):return no("随身银两不足，未花灵石或改动已孵个体。")
	return {"ok":true,"owner":d.owner,"selected":selected.duplicate(),"picks":picks,"unit":ng,"divisor":div,"total_native":ng*selected.size(),"fee":fee,"wallet":int(p.gold),"num_paid":d.receipts.size(),"source":stamp,"message":"鉴定%d只：按每只%d原金币估算，合%d；本机实扣%d银两（%d原金币折1银，每只向上取整），不花灵石。"%[selected.size(),ng,ng*selected.size(),fee,div]}
func pay(p:Dictionary,q:Dictionary)->Dictionary:
	if not current(true) or not hub.model.fresh(true) or not q.get("selected") is Array:return no("原件或所选个体发生变化。")
	var a=offer(p,q.selected)
	if not a.ok:return a
	if a!=q:return no("价格、身份、钱袋或位置变化，请重新确认。")
	var c=p.duplicate(true);var d=record(c);var t=hub.now()
	if t<=0:return no("系统时钟无效，未扣费。")
	for uid in a.selected:
		d.receipts[uid]={"type":a.picks[uid][0],"birth":a.picks[uid][3],"source":stamp,"time":t,"native":a.unit,"divisor":a.divisor,"silver":ceili(float(a.unit)/a.divisor)}
	c[KEY]=d;c.gold=int(c.gold)-a.fee
	if record(c).is_empty():return no("鉴定收据不完整，未扣费。")
	return {"ok":true,"profile":c,"message":"已鉴定%d只，实际扣%d银两。原UID与出生值均未重抽。"%[a.selected.size(),a.fee]}
func compare(p:Dictionary,uid:String,cell_uid:String,live_rules:Dictionary={})->Dictionary:
	if not current():return no("原对比提示未核实，未生成任何数值。")
	var a=subjects(p);var d=record(p);var x=a.get(uid,{});var y=a.get(cell_uid,{})
	if x.is_empty() or y.is_empty() or x.where not in ["roster","home"] or y.where!="cell" or y.due>hub.now() or x.type!=y.type or uid==cell_uid:return no("只能比较身上/仓库与成熟孵化格中的同种不同个体。")
	if not known(d,x) or not known(d,y):return no("所选的两个个体均须已鉴定。")
	var rows={}
	for k in FIELDS:rows[k]={"main":int(x.current[k]),"main_at_birth":int(x.born[k]),"egg":int(y.born[k]),"diff":int(y.born[k])-int(x.current[k])}
	var outcome={"ok":true,"rows":rows,"type":x.type,"message":"实际个体数值：成蛋出生值 − 比对个体当前初始值（含幸运）。不等于幻化评分；成长率和原版评分公式未核。"}
	# Raw, paid comparison remains useful without a configured actor host. Never
	# synthesize an item or let a calculation serve as the altar's admission.
	outcome.absorption=_project_single(p,x,y,live_rules)
	return outcome
func _project_single(p:Dictionary,x:Dictionary,y:Dictionary,v:Dictionary)->Dictionary:
	var births=hub.model.births
	if p.get("pet_individual_schema")!=births.SCHEMA:return no("此档没有已核六维个体规则；不估算。")
	if not (v.get("fusion_rate") is int or v.get("fusion_rate") is float) or not is_finite(float(v.fusion_rate)) or v.fusion_rate<0 or v.fusion_rate>1 or v.get("fusion_formula") not in ["difference","diminishing"] or v.get("fusion_rounding") not in ["floor","nearest","ceil"] or not Packs.n(v.get("fusion_curve_scale"),1,100000):return no("未取得有效的本局幻化规则；仅显示已鉴定原数值。")
	if births.policy.is_empty() or not births.policy.get("rate_weight_percent") is Dictionary or not births.policy.get("combat_per_point") is Dictionary:return no("个体六维规则未核；不估算。")
	var main=p.pets.get(x.key,{}) if x.where=="roster" else p.get("singleplayer_home",{}).get("pets",{}).get(x.key,{})
	var egg=p.get(Hub.KEY,{}).get("slots",{}).get(y.key,{}).get("pet",{})
	if main.get("birth6",{}).get("uid")!=x.uid or egg.get("birth6",{}).get("uid")!=y.uid:return no("两只个体位置或 UID 变化；请重选。")
	# Exact same read-only projection called by Progression.fusion_preview.
	var proj=births.preview(main,[egg],v)
	if not proj.ok:return no(str(proj.message))
	return {"ok":true,"before":proj.before,"gains":proj.gains,"after":proj.after,"main_uid":x.uid,"aux_uid":y.uid,"rate":v.fusion_rate,"formula":v.fusion_formula,"rounding":v.fusion_rounding}
