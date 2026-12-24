extends RefCounted
## Explicit local permission, not the original server's spawn/CanCatch table.
const Acq=preload("res://game/pet_acquisition.gd")
const Cap=preload("res://game/capture_system.gd")
const Role=preload("res://game/role_creation.gd")
const Field=preload("res://game/field_taming.gd")
const Civil=preload("res://game/pet_office_civil_effects.gd")
const P="res://rules/ordinary_capture.json"
const LOCAL="user://ordinary_capture.local.json"
const REC="ordinary_catch_receipt"
const VERIFIED={"southgate":["100110","401800"],"hou-pk01":["200110"]}
const IDS={"200110":["10022","101","2060","119,123"],"100110":["10033","400","2032","128,95"],"401800":["10007","480","2010","117,89"]}
var cap=Cap.new();var cfg={};var allow={};var map_id="";var battle_id="";var caught=false;var issuer=Acq.new()
var source="";var sim;var profile={};var writer:Callable;var rng:=RandomNumberGenerator.new()
func _init():rng.randomize()
static func no(msg:String,tag:String="invalid")->Dictionary:return {"ok":false,"code":tag,"message":msg,"events":[]}
static func valid_cfg(obj)->bool:
	if not obj is Dictionary or obj.size()!=5 or obj.get("schema")!="kx.ordinary-capture/1" or not obj.get("enabled") is bool or not Role._exact_int(obj.get("base_bp"),0,10000) or not Role._exact_int(obj.get("injury_bonus_bp"),0,10000) or not obj.get("allow") is Dictionary:return false
	for mid in obj.allow:
		if not VERIFIED.has(mid) or not obj.allow[mid] is Array:return false
		var seen=[]
		for sid in obj.allow[mid]:
			if not sid is String or not sid in VERIFIED[mid] or sid in seen:return false
			seen.append(sid)
	return true
static func rules()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(P));if not valid_cfg(c):return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ);if not f or f.get_length()>8192:return {}
		var patch=JSON.parse_string(f.get_as_text());if not patch is Dictionary or patch.is_empty():return {}
		for k in patch:
			if k=="schema" or not c.has(k):return {}
			c[k]=patch[k]
	return c if valid_cfg(c) else {}
## Shared read-only source proof: the guide and the actual combat use the same validated
## species records, not separate guesses about wild catch eligibility.
func source_specs(host,registry,actual_map:String,births,p:Dictionary)->Dictionary:
	cfg=rules();source=host;profile=p;map_id=actual_map
	if cfg.is_empty() or not cfg.enabled or registry==null or registry.root_path!=host or not cfg.allow.has(map_id) or Role.get_role(p).is_empty() or not issuer.setup(host,births):return {}
	if p.get("pet_individual_schema")!=births.SCHEMA:return {}
	var nav=registry._read("ini/MapDestination.ini",3145728)
	if registry._read("ini/MapDesType.ini",262144).replace("\r","").split("\n").count("13=抓蛋宠区域")!=1:return {}
	var pre=p.duplicate(true)
	if not cap.attach_profile(pre).ok:return {}
	var local=JSON.parse_string(FileAccess.get_file_as_string("res://rules/taming_contracts.json"));var specs={}
	for sid in cfg.allow[map_id]:
		if not issuer.verified.has(sid):continue
		var o:Dictionary=registry.rows.get(sid,{});var proof:Dictionary=issuer.verified[sid];var ids:Array=IDS[sid]
		if o.get("look","")!=ids[1] or o.get("second_look","")!=ids[1] or ids[0] not in o.get("monster_ids",[]) or proof.monster_id!=ids[0] or o.get("name")!=proof.name or o.get("avatar")!=proof.avatar:continue
		var n=Field.fields(nav,str(proof.name)+"蛋宠乐园")
		if n.get("type")!="13" or n.get("mapid")!=ids[2] or n.get("pos")!=ids[3] or not str(n.get("mark","")).contains(str(proof.name)+"蛋宠"):continue
		var spec={}
		if sid=="200110":spec=cap.cfg.get("local",{}).get("pet",{}).duplicate(true)
		elif local is Dictionary:
			var d=local.get("types",{}).get(sid,{})
			if d.get("name")!=proof.name or d.get("monster_id")!=ids[0] or d.get("look")!=ids[1]:continue
			var l=d.get("local",{})
			for k in ["level","loyalty","hp","atk","def","spd","base_mp"]:
				if not Role._exact_int(l.get(k),1,5000):return {}
			spec={"name":d.name,"type_id":sid,"avatar":proof.avatar,"level":int(l.level),"loyalty":int(l.loyalty),"total_stars":0,"contract_mp":int(l.base_mp),"attrs":{"hp":l.hp,"atk":l.atk,"def":l.def,"spd":l.spd}}
		if spec.get("type_id")!=sid or spec.get("avatar")!=proof.avatar or spec.get("name")!=proof.name:continue
		spec.origin="ordinary_local";specs[sid]=spec
	return specs
func setup(host,registry,actual_map:String,births,battle,p:Dictionary,sink:Callable)->bool:
	sim=battle;writer=sink;allow.clear();caught=false
	if sim==null or not writer.is_valid():return false
	var specs=source_specs(host,registry,actual_map,births,p)
	if specs.is_empty():return false
	battle_id=str(sim.battle_id)
	for slot in ["enemy1","enemy2"]:
		var u:Dictionary=sim.units.get(slot,{});var spec=specs.get(u.get("source_type"),{})
		if spec.is_empty() or u.get("name")!=spec.name or u.get("source_appearance")!=spec.avatar:continue
		allow[slot]=spec
	return not allow.is_empty()
func quota_reason()->String:
	if not Role._exact_int(profile.get("wins"),0,100000000):return "胜场记录异常。"
	if profile.has(REC):
		var rec=profile[REC]
		if not rec is Dictionary or rec.size()!=4 or rec.get("v")!=1 or not Role._exact_int(rec.get("at_win"),0,int(profile.wins)) or not rec.get("receipt") is String or not str(rec.receipt).begins_with("ordinary:") or not str(rec.get("individual","")).begins_with("captured_"):return "本地捕捉收据异常。"
		if int(rec.at_win)>=int(profile.wins):return "上次入笼后须先赢一场普通斗法；离场重开不能再领。"
	var cages=profile.get("capture",{});if not cages is Dictionary or not cages.get("cages",{}) is Dictionary:return "牢笼记录无效。"
	if cap.cfg.is_empty():return "本机捕兽规则异常。"
	if cages.get("cages",{}).size()>=int(cap.cfg.local.cage_capacity):return "牢笼已满。"
	return ""
func condition()->String:
	if cfg.is_empty() or not cfg.enabled or sim==null or sim.result!="" or sim.battle_id!=battle_id or sim.actor!="hero1" or int(sim.units.hero1.hp)<=0:return "仅限正式普通战且轮到主角。"
	if caught:return "本场已有一只入笼。"
	return quota_reason()
func choices()->Array:
	var a=[];if condition()!="":return a
	for k in allow:
		var u=sim.units.get(k)
		if u is Dictionary and u.get("side")=="enemy" and u.get("source_pet_id")=="" and u.get("hp",0)>0 and u.get("source_type")==allow[k].type_id and u.get("source_appearance")==allow[k].avatar and u.get("name")==allow[k].name:a.append(k)
	return a
func ticket()->String:return battle_id+"/"+str(sim.round_no)+"/"+str(sim.actor)+"/"+str(sim.pos)
func chance(u:Dictionary)->int:return mini(10000,int(cfg.base_bp)+int(cfg.injury_bonus_bp)*(int(u.max_hp)-int(u.hp))/maxi(1,int(u.max_hp)))
func assist_bp()->int:
	if sim==null or not sim.units.has("hero1"):return 0
	var u=sim.units.hero1
	if not Civil.owner(u) or u.get("source_appearance") not in Role.AVATARS or int(u.get("hp",0))<=0:return 0
	var b=u.get("local_pet_office",{})
	if not b is Dictionary or not b.get("parts",[]) is Array:return 0
	var bp=b.get("capture_bp",0)
	if not Role._exact_int(bp,1,10000):return 0
	for part in b.get("parts",[]):
		if part is Dictionary and part.get("role")=="100" and Role._exact_int(part.get("stars"),1,1000) and part.get("capture_bp")==bp:return int(bp)
	return 0
static func roll_capture(rng_:RandomNumberGenerator,primary_bp:int,aux_bp:int)->Dictionary:
	var first=rng_.randi_range(0,9999)<clampi(primary_bp,0,10000)
	var assist_attempted=not first and aux_bp>0
	var assisted=assist_attempted and rng_.randi_range(0,9999)<clampi(aux_bp,0,10000)
	return {"success":first or assisted,"primary_success":first,"assist_attempted":assist_attempted,"assisted":assisted}
func attempt(id:String,mark:String)->Dictionary:
	var reason=condition()
	if not reason.is_empty():return no(reason)
	if mark!=ticket() or not id in choices() or not writer.is_valid():return no("捕捉目标或行动已变化，没有扣费或计次。")
	var slot=sim.order.find(id)
	if slot<0 or sim.order[sim.pos]!="hero1":return no("目标不在本轮战场。")
	var u:Dictionary=sim.units[id];var p=profile.duplicate(true);if not cap.attach_profile(p).ok:return no("牢笼不兼容。")
	if int(p.capture.serial)>=2147482900:return no("牢笼编号超出范围。")
	var rr=rng.state;var aux_bp=assist_bp();var outcome=roll_capture(rng,chance(u),aux_bp);var success=bool(outcome.success);var e=[];var new_key=""
	if success:
		var spec:Dictionary=allow[id].duplicate(true);var serial=int(p.capture.serial)
		while true:
			serial+=1;new_key="captured_"+str(serial)
			if not p.capture.cages.has(new_key) and not p.pets.has(new_key):break
		var receipt="ordinary:"+map_id+":"+battle_id+":"+id+":"+str(spec.type_id)
		if not issuer.issue(p,spec,new_key,"ordinary_local",receipt):rng.state=rr;return no("无法验证实际新生个体；未消耗。")
		p.capture.cages[new_key]={"pet":spec,"battle_id":receipt};p.capture.serial=serial;p[REC]={"v":1,"at_win":int(p.wins),"receipt":receipt,"individual":new_key}
		preload("res://game/pet_journal.gd").captured(p,sim.snapshot(),new_key,issuer.ledger)
		var w=writer.call(p.duplicate(true))
		if not w is Dictionary or w.get("ok")!=true:rng.state=rr;return no("保存失败：敌人、回合、资格及笼位都保留，可以重试。","disk")
		caught=true;profile.clear();profile.merge(p,true)
		sim.order.remove_at(slot);if slot<sim.pos:sim.pos-=1
		sim.units.erase(id)
	sim._ev(e,"ordinary_catch" if success else "ordinary_escape","hero1",id,"capture")
	e[-1].name=u.name;e[-1].source_type=u.source_type
	if outcome.assist_attempted:e[-1].office_role="100";e[-1].office_capture_bp=aux_bp;e[-1].office_capture_success=outcome.assisted
	sim.last_message=(str(u.name)+"已入笼，不算击杀。" if success else str(u.name)+"挣脱；没有扣钱或捕捉次数。")
	if outcome.assist_attempted:sim.last_message="捕兽将军辅助"+("成功；" if outcome.assisted else "也未成功；")+sim.last_message
	sim._age(sim.units.hero1);sim._check_end()
	if sim.result=="":sim._advance(e)
	if sim.result!="":sim._ev(e,"end","","","")
	return {"ok":true,"code":"caught" if success else "miss","pet_id":new_key,"events":e,"result":sim.result,"message":sim.last_message}
