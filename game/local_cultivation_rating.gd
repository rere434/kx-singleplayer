extends RefCounted
## Optional independent local progress index, never an original ordinary star,
## combat buff, ascension gate, skill, equipment, office or reward.
const Role=preload("res://game/role_creation.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Journal=preload("res://game/pet_journal.gd")
const Class=preload("res://game/pet_classroom.gd")
const Rest=preload("res://game/local_rest.gd")
const Custody=preload("res://game/mature_egg_custody.gd")
const Addition=preload("res://game/addition_state.gd")
const KEY="local_cultivation_rating_v1"
const SCHEMA="kx.local-cultivation-rating/1"
const BASE="res://rules/local_cultivation_rating.json"
const LOCAL="user://local_cultivation_rating.local.json"
const LIMITS={"initial_per_stat":[200,30000],"initial_power":[1,3],"class_per_subject":[0,20000],
	"battle_cap":[0,100000],"battle_target_wins":[10,10000],"battle_target_earned_xp":[1,100000000],
	"fusion_points":[1,1000],"fusion_target":[1,200]}
const MAX_RECORDS=128
const MAX_RECEIPTS=4000
var source:String
var births
var classroom
var class_ready=false
static func no(message:String)->Dictionary:return {"ok":false,"message":message}
static func valid_policy(v)->Dictionary:
	if not v is Dictionary or v.size()!=LIMITS.size()+2 or v.get("schema")!=SCHEMA or not v.get("enabled") is bool:return {}
	var d=v.duplicate(true)
	for k in LIMITS:
		if not Role._exact_int(d.get(k),LIMITS[k][0],LIMITS[k][1]):return {}
		d[k]=int(d[k])
	return d
static func config()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));if valid_policy(d).is_empty():return {}
	var dir=DirAccess.open("user://")
	if not dir or dir.is_link(LOCAL.get_file()) or dir.dir_exists(LOCAL.get_file()):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>4096:return {}
		var a=JSON.parse_string(f.get_as_text());f.close()
		if not a is Dictionary:return {}
		for k in a:
			if not k in LIMITS and k!="enabled":return {}
			d[k]=a[k]
	return valid_policy(d)
static func uid_ok(v)->bool:return v is String and not v.is_empty() and v.length()<=160
static func fp_ok(v)->bool:return v is String and v.length()==64 and v.is_valid_hex_number()
static func type_ok(v)->bool:return v is String and v.length()<=8 and v.is_valid_int() and int(v)>0 and str(int(v))==v
static func day_ok(v)->bool:
	if not v is String or v.length()!=10 or v[4]!="-" or v[7]!="-":return false
	var s=v.replace("-","")
	return s.length()==8 and s.is_valid_int() and int(v.substr(5,2)) in range(1,13) and int(v.substr(8,2)) in range(1,32)
static func receipt_seal(main:String,fp:String,r:Dictionary)->String:
	# Use integral JSON values independent of integer→float save roundtrip.
	var a=[]
	for item in r.aux:a.append([item.uid,item.fp,item.type])
	return JSON.stringify([main,fp,int(r.seq),r.day,int(r.ordinal),int(r.grass),int(r.real_grass),a]).sha256_text()
static func owner(p:Dictionary)->String:
	var s=Rest.owner(p)
	return s.sha256_text() if s!="" and Role.opening_mode(p)=="adventure" else ""
static func ledger(p:Dictionary)->Dictionary:
	var o=owner(p)
	if o=="":return {}
	var d=p.get(KEY,{"schema":SCHEMA,"owner":o,"records":{}})
	if not d is Dictionary or d.size()!=3 or d.get("schema")!=SCHEMA or d.get("owner")!=o or not d.get("records") is Dictionary or d.records.size()>MAX_RECORDS:return {}
	var used={};var total=0
	for uid in d.records:
		var v=d.records[uid]
		if not uid_ok(uid) or not v is Dictionary or v.size()!=4 or not type_ok(v.get("type")) or not fp_ok(v.get("fp")) or valid_policy(v.get("policy")).is_empty() or v.policy.enabled!=true or not v.get("receipts") is Array or v.receipts.size()>int(v.policy.fusion_target):return {}
		total+=v.receipts.size()
		if total>MAX_RECEIPTS:return {}
		var last_day="";var last_ordinal=0
		for i in v.receipts.size():
			var r=v.receipts[i]
			if not r is Dictionary or r.size()!=7 or not Role._exact_int(r.get("seq"),i+1,i+1) or not day_ok(r.get("day")) or not Role._exact_int(r.get("ordinal"),1,1000000000) or not Role._exact_int(r.get("grass"),0,1000) or not Role._exact_int(r.get("real_grass"),0,int(r.grass)) or not r.get("aux") is Array or r.aux.is_empty() or r.aux.size()>16 or not fp_ok(r.get("seal")):return {}
			if r.day<last_day or (r.day==last_day and int(r.ordinal)<=last_ordinal):return {}
			last_day=r.day;last_ordinal=int(r.ordinal)
			for a in r.aux:
				if not a is Dictionary or a.size()!=3 or not uid_ok(a.get("uid")) or a.uid==uid or used.has(a.uid) or not fp_ok(a.get("fp")) or a.get("type")!=v.type:return {}
				used[a.uid]=true
			if receipt_seal(uid,v.fp,r)!=r.seal:return {}
	return {"data":d.duplicate(true),"consumed":used,"count":total}
static func used_pet(used:Dictionary,pet)->bool:
	return pet is Dictionary and pet.get("birth6") is Dictionary and used.has(pet.birth6.get("uid"))
static func live_consumed(p:Dictionary,used:Dictionary)->bool:
	# The ordinary Custody guard checks container shape first. Scan physical
	# ownership once (NOT archived journal history); no per-donor global scans.
	if used.is_empty():return false
	var plain=[p.pets,p.get("singleplayer_home",{}).get("pets",{}),p.get("local_city_pet_keeper_v1",{}).get("pets",{})]
	for container in plain:
		for pet in container.values():
			if used_pet(used,pet):return true
	var wrapped=[p.get("capture",{}).get("cages",{}),p.get("local_pet_classroom_v1",{}).get("active",{}),
		p.get("local_pet_barracks_v1",{}).get("stationed",{}),p.get("family_incubator_v1",{}).get("slots",{})]
	for container in wrapped:
		for data in container.values():
			if used_pet(used,data.get("pet")):return true
	if used_pet(used,p.get("egg_hatch",{}).get("job",{}).get("pet")):return true
	if p.has(Addition.KEY):
		var items=Addition.inspect(p)
		if items.is_empty():return true
		for data in items.pieces.values():
			if used_pet(used,data.get("seal",{}).get("pet")):return true
	return false
func setup(root:String,birth_ledger)->void:
	source=root;births=Birth.new()
	# Re-read the selected source rather than silently treating a stale roster
	# from another root as proof. Existing optional codex bridge input retained.
	if birth_ledger!=null and birth_ledger.root_path==source:
		births.open(source,birth_ledger.codex_input)
	else:births.open(source)
	classroom=Class.new();class_ready=classroom.prepare(source,births)
func individual(p:Dictionary,key:String)->Dictionary:
	if owner(p)=="" or births==null or births.version!="5670" or not p.get("pets") is Dictionary or not p.pets.get(key) is Dictionary:return no("需要正式冒险的真实随身幻兽。")
	var pet=p.pets[key];var q=births.inspect(pet)
	if Star.base_star(pet)<0:return no("档内普通星字段异常，不做独立评估。")
	if not q.get("ok",false):return no("原出生来源或个体不符；不推算属性。")
	if Custody.conflict(p,key,q.uid,"roster",key)!="":return no("该UID的真实保管归属未核。")
	return {"ok":true,"pet":pet,"uid":q.uid,"checked":q}
func journal(p:Dictionary,q:Dictionary)->Dictionary:
	if not p.has(Journal.KEY):return {"ok":true,"wins":0,"earned":0,"recorded":false}
	var j=p[Journal.KEY]
	if not Journal.valid(j):return no("个体行历损坏，不按角色总胜场替换。")
	var r=j.individuals.get(q.uid,{})
	if r.is_empty():return {"ok":true,"wins":0,"earned":0,"recorded":false}
	var pet=q.pet;var ck=q.checked
	if r.type!=pet.type_id or r.fp!=ck.rule_fingerprint or r.born!=ck.born or r.acq!=Journal.proof(pet) or not r.released or (int(r.wins)>0 and not r.entered):return no("行历中的同UID来源/出战记录不符。")
	return {"ok":true,"wins":int(r.wins),"earned":int(r.earned),"recorded":true}
func class_values(p:Dictionary,q:Dictionary)->Dictionary:
	if not p.has(Class.KEY):return {"ok":true,"values":Class.values(),"recorded":false}
	if not class_ready or not classroom.fresh():return no("原课程来源未核，旧课堂素质不计分。")
	var d=classroom.ledger(p)
	if d.is_empty():return no("原课堂记录损坏或来源改变。")
	var r=d.records.get(q.uid,{})
	if r.is_empty():return {"ok":true,"values":Class.values(),"recorded":false}
	if r.type!=q.pet.type_id or r.row_sha!=q.checked.rule_fingerprint:return no("课堂同UID来源不符。")
	return {"ok":true,"values":r.quality.duplicate(true),"recorded":true}
static func ratio(maximum:int,n:int,d:int)->int:
	@warning_ignore("integer_division")
	return maximum*mini(n,d)/d
func view(p:Dictionary,key:String)->Dictionary:
	var cfg=config();if cfg.is_empty():return no("本机培养参数无效；未改档。")
	var whole=ledger(p);if whole.is_empty():return no("本机培养账或正式人物身份未核。")
	var q=individual(p,key);if not q.ok:return q
	if live_consumed(p,whole.consumed):return no("已有真实消耗UID又出现在保管容器；独立培养账拒绝重复评分。")
	var pet=q.pet;var check=q.checked;var rec=whole.data.records.get(q.uid,{})
	if not rec.is_empty() and (rec.type!=pet.type_id or rec.fp!=check.rule_fingerprint):return no("冻结的个体源改变，不迁移。")
	var policy=cfg if rec.is_empty() else valid_policy(rec.policy)
	var weights={}
	for k in Star.KEYS:weights[k]=int(policy.initial_per_stat)
	var initial=Star.score(check.values,check.bounds,{"schema":Star.POLICY,"power":policy.initial_power,"weights":weights})
	if initial.is_empty():return no("原五维范围不能计算。")
	var classes=class_values(p,q);if not classes.ok:return classes
	var j=journal(p,q);if not j.ok:return j
	var class_score=0
	for k in classes.values:class_score+=ratio(int(policy.class_per_subject),int(classes.values[k]),Class.CAP)
	var battle_score=mini(ratio(int(policy.battle_cap),int(j.wins),int(policy.battle_target_wins)),ratio(int(policy.battle_cap),int(j.earned),int(policy.battle_target_earned_xp)))
	var confirmations=0 if rec.is_empty() else rec.receipts.size()
	var fusion_score=confirmations*int(policy.fusion_points)
	var total=int(initial.score)+class_score+battle_score+fusion_score
	var cap=5*int(policy.initial_per_stat)+5*int(policy.class_per_subject)+int(policy.battle_cap)+int(policy.fusion_points)*int(policy.fusion_target)
	var enroll=cfg.enabled and rec.is_empty() and whole.data.records.size()<MAX_RECORDS
	return {"ok":true,"key":key,"uid":q.uid,"fp":check.rule_fingerprint,"type":pet.type_id,"original_stars":Star.base_star(pet),
		"enabled":cfg.enabled,"enrolled":not rec.is_empty(),"can_enroll":enroll,"policy":policy,"initial":initial,"class_record":classes,
		"battle_record":j,"confirmations":confirmations,"class_score":class_score,"battle_score":battle_score,
		"fusion_score":fusion_score,"score":total,"cap":cap,
		"message":"仅本机培养进度；不改普通星、不构成原飞升。"}
func enroll(p:Dictionary,q:Dictionary,writer:Callable)->Dictionary:
	if not writer.is_valid() or not q.get("can_enroll",false):return no("未确认新个体登记。")
	var now=view(p,str(q.get("key","")))
	if now!=q or not now.can_enroll:return no("选定个体、源或参数变化，未登记。")
	var d=ledger(p).data
	d.records[now.uid]={"type":now.type,"fp":now.fp,"policy":now.policy.duplicate(true),"receipts":[]}
	var next=p.duplicate(true);next[KEY]=d
	if ledger(next).is_empty():return no("候选账不合法。")
	var saved=writer.call(next)
	if not saved is Dictionary or not saved.get("ok",false):return no("未能保存，未登记。")
	p.assign(next)
	return {"ok":true,"message":"已冻结此真实个体的独立本机规则；没有修改普通星、能力或发放物品。"}
static func stage_fusion(p:Dictionary,main:String,r:Dictionary,grass:Dictionary,loaded_births)->Dictionary:
	# Invoked before mutation on the existing UI's candidate. Never writes or
	# pays itself. Disabled or not enrolled does not alter regular fusion.
	var skip={"ok":true,"write":false}
	if not p.has(KEY) or owner(p)=="" or r.mode!="guide" or r.get("basis")!="individual6" or not r.will_consume:return skip
	var b=p.pets[main].get("birth6",{});var uid=str(b.get("uid",""))
	var config_now=config()
	if not config_now.is_empty() and not config_now.enabled:return skip
	var d=ledger(p)
	if d.is_empty():return no("独立培养账损坏；本次幻化未执行。可关闭独立评分后继续原流程。")
	var rec=d.data.records.get(uid,{})
	if rec.is_empty():return skip
	if config_now.is_empty():return no("已登记个体的本机培养参数无效；本次未消耗。")
	if d.consumed.has(uid):return no("主宠UID已有真实消耗记录；不重复评分。")
	if rec.receipts.size()>=int(rec.policy.fusion_target) or int(d.count)>=MAX_RECEIPTS:return skip
	var fresh=Birth.new()
	if loaded_births==null or not fresh.open(loaded_births.root_path,loaded_births.codex_input).ok:return no("本机出生原源未核，本次不消耗。")
	var m=fresh.inspect(p.pets[main])
	if not m.get("ok",false) or m.uid!=uid or rec.fp!=m.rule_fingerprint or rec.type!=p.pets[main].type_id or Custody.conflict(p,main,uid,"roster",main)!="":return no("登记主宠源或归属改变，未消耗。")
	if live_consumed(p,d.consumed):return no("已消耗的UID又出现在真实保管容器；不继续独立评分。")
	var items=[];var used=d.consumed.duplicate()
	for k in r.aux_ids:
		var pet=p.pets.get(k,{})
		var v=fresh.inspect(pet)
		if not v.get("ok",false) or pet.type_id!=rec.type or v.uid==uid or used.has(v.uid) or Custody.conflict(p,k,v.uid,"roster",k)!="":return no("副宠源/真实UID冲突或已计消耗，未消耗。")
		items.append({"uid":v.uid,"fp":v.rule_fingerprint,"type":pet.type_id});used[v.uid]=true
	if items.is_empty() or items.size()>16:return no("没有实际唯一副宠消耗。")
	var receipt={"seq":rec.receipts.size()+1,"day":r.day,"ordinal":int(r.daily_used)+1,"grass":int(r.grass_cost),"real_grass":int(grass.real_used),"aux":items}
	receipt.seal=receipt_seal(uid,rec.fp,receipt)
	rec.receipts.append(receipt)
	var candidate=p.duplicate(false);candidate[KEY]=d.data
	if ledger(candidate).is_empty():return no("独立培养收据顺序或实际代价不合法；未消耗。")
	return {"ok":true,"write":true,"ledger":d.data,"points":int(rec.policy.fusion_points)}
