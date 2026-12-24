extends RefCounted
## Original 5670 officer catalogue with two bounded local routes. Never grants a pet.
const Role=preload("res://game/role_creation.gd")
const Codec=preload("res://runtime/content_db.gd")
const Star=preload("res://game/local_star_assessment.gd")
const Journal=preload("res://game/pet_journal.gd")
const KEY="local_pet_offices"
const SCHEMA="kx.pet-offices/1"
const POLICY="res://rules/pet_offices.json"
const LOCAL="user://pet_offices.local.json"
const FILES=["EudemonOfficial.ini","EudemonOfficialGui.ini","EudemonOfficialTypeInfo.ini"]
const Civil=preload("res://game/pet_office_civil_effects.gd")
const VERIFIED=Civil.DEFINITIONS
var root_path=""
var rows={}
var positions=[]
var names={}
var hashes={}
var invalid_rows=[]
var admitted={}
var births
var issue=""
static func exact(v,lo:int,hi:int)->bool:return Role._exact_int(v,lo,hi)
static func cfg()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not p is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var q=JSON.parse_string(f.get_as_text())
		if not q is Dictionary:return {}
		for k in q:
			if not p.has(k):return {}
			p[k]=q[k]
	if p.size()!=18 or p.get("schema")!=SCHEMA or not p.get("enabled") is bool or not p.get("power_extended_source") is bool or not p.get("percent_extended_source") is bool or not p.get("general_extended_source") is bool or p.get("opposite_mode") not in ["closest_lane","off"] or not p.get("hot_heal_ticks") is bool or not p.get("heal_above_cap") is bool or not p.get("healer_passive_synergy") is bool or p.get("alchemy_quality_mode") not in ["minimum","off"] or p.get("ball_return_scope") not in ["person_only","selected","off"] or p.get("ball_return_rounding") not in ["nearest","floor","ceil"] or p.get("herb_quality_mode") not in ["minimum","off"] or p.get("herb_quality_index") not in ["zero_based","one_based"] or p.get("resist_rounding") not in ["nearest","floor","ceil"] or p.get("xp_rounding") not in ["nearest","floor","ceil"] or p.get("mana_rounding") not in ["nearest","floor","ceil"] or p.get("mana_high_mode") not in ["incremental","current_band"]:return {}
	return p
func fail(msg:String)->bool:
	issue=msg;admitted.clear();return false
func load_original(path:String,ledger)->bool:
	root_path=path;births=ledger;rows={};positions=[];names={};hashes={};invalid_rows=[];admitted={};issue=""
	var c=Codec.new();c.root_path=path;c._cp=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/gbk_codepage.json"))
	if Role._read(c,"version.dat",128).get_string_from_ascii().strip_edges()!="5670":return fail("需已核本机5670官职源表。")
	var texts=[]
	for f in FILES:
		var raw=Role._read(c,"ini/"+f,1024*1024)
		if raw.is_empty() or raw.find(0)>=0:return fail("原官职表缺失："+f)
		var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(raw);hashes[f]=h.finish().hex_encode();texts.append(c._decode(raw,c._utf8_probe(raw)))
	var seen={}
	for line in texts[0].split("\n",false):
		var a=line.strip_edges().split(" ",false)
		if a.is_empty():continue
		if a.size()!=5 or not a[0].is_valid_int() or not a[1].is_valid_int() or not a[2].is_valid_int() or not a[4].is_valid_int() or int(a[2])!=int(a[4]) or not exact(int(a[2]),0,1000):return fail("源官职行键异常。")
		var k="%s/%s/%s"%[a[1],a[0],a[2]]
		if seen.has(k):return fail("源官职行重复。")
		seen[k]=true;var v=[]
		for n in a[3].split(",",true):
			if not n.is_valid_int() or not exact(int(n),0,100000000):v=[];break
			v.append(int(n))
		if v.is_empty():invalid_rows.append(k);continue
		if not rows.has(a[1]):rows[a[1]]={}
		if not rows[a[1]].has(a[0]):rows[a[1]][a[0]]={}
		rows[a[1]][a[0]][int(a[2])]=v
	var section=""
	for line in texts[1].split("\n",false):
		var s=line.strip_edges()
		if s.is_empty() or s.begins_with(";") or s.begins_with("Amount="):continue
		if s.begins_with("[") and s.ends_with("]"):section=s.substr(1,s.length()-2);continue
		var a=s.split(" ",false)
		if a.size()!=6 or section not in ["Arm","Civil"] or Array(a).any(func(t):return not t.is_valid_int()):return fail("原官职UI位置异常。")
		positions.append({"side":section,"position":int(a[0]),"id":a[1],"hero":int(a[2]),"school":int(a[3]),"pet":int(a[4]),"raw_flag":int(a[5])})
	section=""
	for line in texts[2].split("\n",false):
		var s=line.strip_edges()
		if s.begins_with("[") and s.ends_with("]"):section=s.substr(1,s.length()-2);continue
		if s.begins_with("Name=") and section.is_valid_int():
			if names.has(section):return fail("原官职名称重复。")
			names[section]=s.trim_prefix("Name=")
	for id in VERIFIED:
		var f=VERIFIED[id]
		if names.get(id)!=f.name or not rows.has(id):continue
		if id=="130" and not Civil.chef_typeinfo_ok(texts[2]):continue
		if id=="115" and not Civil.Shadow.valid_typeinfo(texts[2]):continue
		if id=="111" and not Civil.array_typeinfo_ok(texts[2]):continue
		var pos=positions.filter(func(x):return x.id==id and x.side==f.side and x.hero==f.get("gui_hero",f.hero) and x.pet==f.get("gui_pet",f.pet) and x.school==f.get("school",0))
		if pos.size()!=1:continue
		var valid_species={}
		for sid in f.species:
			if ledger==null or ledger.version!="5670" or ledger.rows.get(sid,{}).get("name")!=f.species[sid] or not rows[id].has(sid):continue
			var ranks=rows[id][sid]
			if Civil.admitted_rank_table(id,ranks):valid_species[sid]=true
		if not valid_species.is_empty():admitted[id]=valid_species
	return not admitted.is_empty()
func fresh()->bool:
	if hashes.size()!=FILES.size():return false
	var c=Codec.new();c.root_path=root_path
	for f in FILES:
		var path=c._safe_file(["ini",f])
		if path.is_empty() or FileAccess.get_size(path)>1024*1024 or FileAccess.get_sha256(path)!=hashes[f]:return false
	return true
static func records(p:Dictionary)->Dictionary:
	var state=p.get(KEY,{"schema":SCHEMA,"roles":{}})
	if not state is Dictionary or state.size()!=2 or state.get("schema")!=SCHEMA or not state.get("roles") is Dictionary:return {}
	var used={}
	for id in state.roles:
		var r=state.roles[id]
		if not VERIFIED.has(id) or not r is Dictionary or r.size()!=3 or not r.get("key") is String or str(r.key).is_empty() or not r.get("uid") is String or str(r.uid).is_empty() or used.has(r.uid) or not VERIFIED[id].species.has(r.get("type")):return {}
		used[r.uid]=true
	return state
func candidate(p:Dictionary,id:String,key:String,projection:Dictionary={}) -> Dictionary:
	var settings=cfg()
	if settings.is_empty() or not settings.enabled or not admitted.has(id) or Role.get_role(p).is_empty() or records(p).is_empty() or not exact(p.get("level"),maxi(1,VERIFIED[id].hero),9999):return {}
	if int(VERIFIED[id].get("school",0))!=0 and int(Role.get_role(p).school_id)!=int(VERIFIED[id].school):return {}
	if not p.get("pets") is Dictionary or not p.pets.has(key):return {}
	var pet=p.pets[key]
	if not pet is Dictionary or not admitted[id].has(pet.get("type_id")) or not exact(pet.get("level"),maxi(1,VERIFIED[id].pet),9999):return {}
	var uid=births.inspect(pet)
	if not uid.get("ok",false):return {}
	var proof=Journal.proof(pet)
	var native=Role.unit_pet(pet)
	var created=not native.is_empty() and key=="starter" and Role.get_role(p).starter_type==pet.type_id and int(VERIFIED[id].get("school",0))==int(Role.get_role(p).school_id)
	if not created and proof.get("route") not in ["ordinary_local","bamboo_field_contract","contract","local_egg_hatch"]:return {}
	var projected=Journal.project(p,births) if projection.is_empty() else projection
	if not projected.get("intact",false):return {}
	var individuals=projected.get("individuals",[])
	# Journal projects every roster/cage/home/sealed location and invalidates duplicate UIDs.
	if not individuals is Array:return {}
	var picked=individuals.filter(func(v):return v.get("uid")==uid.uid and v.get("location")=="roster" and v.get("key")==key and v.get("verified")==true)
	if picked.size()!=1:return {}
	for other in records(p).roles:
		if other!=id and records(p).roles[other].uid==uid.uid:return {}
	var rank=Star.effective(pet)
	if rank<0:return {}
	return {"key":key,"uid":uid.uid,"type":pet.type_id,"stars":rank,"name":str(pet.get("name","")),"school":int(Role.get_role(p).school_id)}
func effect(id:String,r:Dictionary,settings:Dictionary)->Dictionary:
	return Civil.effect(id,r,rows.get(id,{}).get(r.get("type"),{}),settings)
func reviewed_effect(p:Dictionary,id:String)->Dictionary:
	var state=records(p);var settings=cfg()
	if state.is_empty() or settings.is_empty() or not settings.enabled or not state.roles.has(id) or not fresh():return {}
	var r=state.roles[id];var active=candidate(p,id,r.key)
	if active.is_empty() or active.uid!=r.uid or active.type!=r.type:return {}
	var e=effect(id,active,settings)
	if e.is_empty():return {}
	e.merge(active);e.role=id
	return e
func bonuses(p:Dictionary,base_mp:int,base_hp:int=0,base_spd:int=0)->Dictionary:
	var out={"mp":0,"hp":0,"atk":0,"def":0,"spd":0,"damage_out_bp":0,"damage_in_bp":0,"xp_bp":0,"power":0,"heal_flat":0,"revive_flat":0,"opposite_bp":0,"capture_bp":0,"resist_pct":0,"parts":[],"rounding":"nearest","hot_heal_ticks":false,"heal_above_cap":true}
	var state=records(p);var settings=cfg()
	if state.is_empty() or settings.is_empty() or not settings.enabled or state.roles.is_empty() or not fresh():return out
	out.rounding=settings.mana_rounding;out.hot_heal_ticks=settings.hot_heal_ticks;out.heal_above_cap=settings.heal_above_cap
	var j=Journal.project(p,births)
	for id in state.roles:
		var r=state.roles[id];var active=candidate(p,id,r.key,j)
		if active.is_empty() or active.uid!=r.uid or active.type!=r.type:continue
		var e=effect(id,active,settings)
		if e.is_empty():continue
		var gain=int(e.mana_flat)+Civil.rounded(float(base_mp)*float(e.mana_bp)/10000.0,settings.mana_rounding)
		var life=int(e.hp_flat)+Civil.rounded(float(base_hp)*float(e.hp_bp)/10000.0,settings.mana_rounding)
		var speed=int(e.spd_flat)+Civil.rounded(float(base_spd)*float(e.spd_bp)/10000.0,settings.mana_rounding)
		out.mp+=gain;out.hp+=life;out.spd+=speed
		for k in ["atk","def","power","damage_out_bp","damage_in_bp","xp_bp","heal_flat","revive_flat","opposite_bp","capture_bp","resist_pct"]:out[k]+=int(e[k])
		e.merge(active);e.role=id;e.actual_mp=gain;e.actual_hp=life;e.actual_spd=speed
		if id in ["1","112"]:e.xp_rounding=settings.xp_rounding
		out.parts.append(e)
	return out
const XP_RECEIPT="local_civil_office_xp"
func reward_receipt(bonus:Dictionary,battle_id:String)->Dictionary:
	var parts=[]
	for part in bonus.get("parts",[]):
		if part.role in ["1","112"] and part.xp_bp>0:parts.append({"role":part.role,"key":part.key,"uid":part.uid,"type":part.type,"stars":part.stars,"bp":part.xp_bp,"rounding":part.xp_rounding})
	parts.sort_custom(func(a,b):return a.role<b.role)
	return {} if parts.is_empty() else {"schema":"kx.civil-office-xp/2","battle_id":battle_id,"parts":parts}
func reward(p:Dictionary,res:Dictionary,ordinary:bool,base:int,diverted:bool)->Dictionary:
	if not ordinary or not res.has(XP_RECEIPT):return {"ok":true,"bonus":0}
	var body=res[XP_RECEIPT]
	if not body is Dictionary or body.get("battle_id")!=res.get("battle_id"):return {"ok":false,"message":"官职原战票异常，未发奖励。"}
	var now=reward_receipt(bonuses(p,0),str(res.battle_id))
	# Prior active source builds have one-role receipts only; normalize without
	# adding an unearned newer role. Ordinary battles do not survive cold restart.
	if body.get("schema")=="kx.civil-office-xp/1" and body.size()==8:
		body={"schema":"kx.civil-office-xp/2","battle_id":body.battle_id,"parts":[{"role":"1","key":body.get("key"),"uid":body.get("uid"),"type":body.get("type"),"stars":body.get("stars"),"bp":body.get("bp"),"rounding":body.get("rounding")}]}
	if body.get("schema")!="kx.civil-office-xp/2" or body!=now or now.is_empty():return {"ok":false,"message":"官职个体、等级、规则或源表已变化，未发奖励。"}
	var xp=0
	if not diverted:
		for part in now.parts:xp+=Civil.rounded(float(base)*float(part.bp)/10000.,str(part.rounding))
	return {"ok":true,"bonus":xp}
func plan(p:Dictionary,id:String,key:String)->Dictionary:
	var state=records(p)
	if state.is_empty() or not VERIFIED.has(id) or not fresh() or Role.get_role(p).is_empty():return {}
	var next=p.duplicate(true);var dest=state.duplicate(true)
	if key.is_empty():
		if not dest.roles.has(id):return {}
		dest.roles.erase(id)
	else:
		var r=candidate(p,id,key)
		if r.is_empty():return {}
		var old={"key":key,"uid":r.uid,"type":r.type}
		if dest.roles.get(id)==old:return {}
		dest.roles[id]=old
	next[KEY]=dest
	return {"before":JSON.stringify(p).sha256_text(),"root":root_path,"id":id,"key":key,"next":next}
func commit(p:Dictionary,pending:Dictionary,persist:Callable)->Dictionary:
	if pending.is_empty() or pending.get("root")!=root_path or pending.get("before")!=JSON.stringify(p).sha256_text() or not persist.is_valid():return {"ok":false,"message":"选择/资源/存档已改变，无改动。"}
	var now=plan(p,pending.id,pending.key)
	if now.is_empty() or now.next!=pending.next:return {"ok":false,"message":"原资格改变或任职计划失效，无改动。"}
	var r=persist.call(now.next)
	if not r.get("ok",false):return r
	p.clear();p.merge(now.next,true)
	return {"ok":true,"message":"原官职更改已写入本机。"}
