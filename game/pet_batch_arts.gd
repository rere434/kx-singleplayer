extends RefCounted
## One original-source index and individually paid-rank path for the six
## reviewed divine arts. Never assigns a grade from a model or a species name.
const C=preload("res://game/pet_batch_art_contract.gd")
const E=preload("res://game/pet_batch_art_effects.gd")
const Role=preload("res://game/role_creation.gd")
const Native=preload("res://game/native_divine_art.gd")
const Prog=preload("res://game/pet_art_ranks.gd")
const Direct=preload("res://game/direct_egg_sources.gd")
const J=preload("res://game/pet_journal.gd")
const Formation=preload("res://game/local_battle_formation.gd")
const Strikes=preload("res://game/pet_batch_strikes.gd")
const Aid=preload("res://game/pet_batch_support.gd")
const FrontBack=preload("res://game/frontback.gd")
const POLICY="res://rules/pet_batch_arts.json"
const OVER="user://pet_batch_arts.local.json"
const REVIEW="res://rules/reviewed_egg_families.json"
const OTHER=["offline_pet_art_lesson","local_pet_art_progress","local_native_divine_art_v1","local_magic_lamp_thorns_v1","local_pet_spring_heal_v1","local_pet_venom_v1","local_pet_fortitude_v1"]
var identity=Native.new()
var species={}
var candidate_species={} # exact raw identity, even when acquisition is not established
var grades={}
var policy={}
var progress={}
var review={}
static func fail(msg:String)->Dictionary:return {"ok":false,"message":msg}
static func settings()->Dictionary:
	var c=JSON.parse_string(FileAccess.get_file_as_string(POLICY))
	if not c is Dictionary:return {}
	var d=DirAccess.open("user://")
	if d==null or d.is_link(OVER.get_file()) or d.dir_exists(OVER.get_file()):return {}
	if FileAccess.file_exists(OVER):
		var f=FileAccess.open(OVER,FileAccess.READ)
		if f==null or f.get_length()>8192:return {}
		var o=JSON.parse_string(f.get_as_text())
		if not o is Dictionary:return {}
		for k in o:
			if k not in ["adjacency","cleanse_chance","refresh","damage_scope","heal_scope","rounding","defense_stack","triple_failure","puncture_damage_pct","breath_mode","bite_duration_mode","chain_cap","chain_requires_hit","dot_hp_basis","purify_mode","purify_chance","mana_drain_mode","heal_boost_scope","direct_boost_scope"]:return {}
			c[k]=o[k]
	return c if C.policy_ok(c) else {}
static func text_blob(h,rel:String)->String:
	var b=h.blob(rel)
	return "" if b.is_empty() or b.has(0) else h.c._decode(b,h.c._utf8_probe(b))
static func egg_items(h)->Dictionary:
	# Stream only the seven reviewed IDs; this also checks the independent actual
	# ItemType price rather than treating BuyEggType as a complete purchase proof.
	var path=h.c._safe_file(["ini","sdb_tsv","ItemType.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if not path.is_empty() else null
	if not f or f.get_length()>16*1024*1024:return {}
	var head=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t",true)
	var fields=["uID","szName","uEmoneyPrice","strTypeDesc","uAmountLimit","ucUseRule","uIDAction"]
	var cols={}
	for k in fields:
		if head.count(k)!=1:return {}
		cols[k]=head.find(k)
	var required={};var found={};var seen={}
	for sid in C.SPEC:required[C.SPEC[sid][3]]=C.SPEC[sid]
	while not f.eof_reached():
		var line=f.get_line()
		var id=line.get_slice("\t",cols.uID)
		if not required.has(id):continue
		if seen.has(id):found.erase(id);continue
		seen[id]=true
		var a=line.strip_edges().split("\t",true);var v=required[id]
		if a.size()==head.size() and a[cols.szName]==v[1]+"蛋" and a[cols.uEmoneyPrice]==str(v[5]) and a[cols.strTypeDesc]=="宠物蛋" and a[cols.uAmountLimit]==str(v[8] if v.size()>6 else 0) and a[cols.ucUseRule]=="0" and a[cols.uIDAction]=="0":found[id]=true
	return found
static func trade_species(h)->Dictionary:
	var ids={};var names={}
	for line in text_blob(h,"ini/PetBuyPriceInfo.dat").split("\n",false):
		var a=line.strip_edges().replace("\t"," ").split(" ",false)
		if a.size()!=5 or not a[0].is_valid_int():continue
		if ids.has(a[0]):ids[a[0]]=""
		else:ids[a[0]]=a[1]
		names[a[1]]=int(names.get(a[1],0))+1
	for sid in ids.keys():
		if ids[sid]=="" or names.get(ids[sid])!=1:ids.erase(sid)
	return ids
func index(root:String,h,petbytes:PackedByteArray,ex:Dictionary,magic:PackedStringArray,status:PackedStringArray)->void:
	identity=Native.new();identity.root_path=root;species={};candidate_species={};grades={};policy=settings();progress=Prog.policy_data();review={}
	var reviews=JSON.parse_string(FileAccess.get_file_as_string(REVIEW))
	if not reviews is Dictionary or reviews.get("schema")!="kx.egg-family-review/1" or reviews.get("client")!="5670" or not reviews.get("rows") is Dictionary:return
	review=reviews.rows
	var bridge=Direct.parse(text_blob(h,"ini/SynPetEgg.ini"),text_blob(h,"ini/BuyEggType.ini"));var items=egg_items(h);var trade=trade_species(h)
	var utf=h.c._utf8_probe(petbytes);var pos=0;var seen={}
	while pos<petbytes.size():
		var end=petbytes.find(10,pos)
		if end<0:end=petbytes.size()
		var raw=petbytes.slice(pos,end);pos=end+1
		var sid=raw.get_string_from_ascii().get_slice("\t",0)
		if not C.SPEC.has(sid):continue
		if seen.has(sid):species.erase(sid);candidate_species.erase(sid);continue
		seen[sid]=true
		var v=C.SPEC[sid];var a=h.c._decode(raw,utf).strip_edges().split("\t",true)
		var r=review.get(sid,{});var egg=v[3];var link=bridge.get("bridge",{}).get(egg,[]);var listing=bridge.get("listing",{}).get(egg,[])
		if a.size()<81 or a[1]!=v[1] or a[77]!=v[0] or a[79]!=v[2] or a[80]!=v[2]:continue
		var ctx=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(raw)
		var fact={"id":v[0],"name":v[1],"body":"monster_"+v[2],"egg":egg,"fingerprint":ctx.finish().hex_encode(),"pid":v[4],"review_bounds":v[6] if v.size()>6 else r.get("bounds_proof","")}
		if v.size()>6:
			# Exact official bounds fingerprint + independent source trade identity;
			# actual acquisition still requires the current verified EggPackage
			# source AND the real receipt. A textual purchase candidate is not a pet.
			var cells=PackedStringArray()
			for col in [2,5,8,11,17,14]:
				cells.append(a[col]);cells.append(a[col+1])
			var same_bounds=",".join(cells).sha256_text()==v[6]
			fact.candidate_reason=str(v[7]) if v[7]!="eligible" else "bounds_conflict" if not same_bounds else "source_acquisition_pending"
			candidate_species[sid]=fact
			if v[7]!="eligible" or not same_bounds or trade.get(sid)!=v[1] or (not link.is_empty() and (link.size()!=4 or link[0]!=sid or link[3]!=egg)):continue
		elif r.get("pid")!=v[4] or r.get("name")!=v[1] or link.size()!=4 or link[0]!=sid or link[3]!=egg:continue
		if listing.size()!=3 or listing[0]!=v[1] or listing[2]!=str(v[5]) or not items.has(egg):continue
		species[sid]=fact
	identity.species=species
	if magic.is_empty() or status.is_empty():return
	var head=magic[0].strip_edges().split("\t",true)
	var sh=status[0].strip_edges().split("\t",true)
	var required=C.source_fields(C.FLOWER).keys()+["uHitScreen"]
	for k in ["idType","uLevel","dwCostMp"]+required:
		if head.count(k)!=1:return
	for k in ["dwSkillID","strNameEffect","strAddEffect","strStatusEffect","strEventEffect","dwScreen","dwCard","eIsGoodStatus","bShow","dwTurnAmount","strStatusName","strStatusDesc"]:
		if sh.count(k)!=1:return
	var found={};var statuses={};var duplicate={};var malformed={}
	for ln in magic:
		var id=ln.get_slice("\t",head.find("idType"))
		if id not in C.IDS:continue
		var g=ln.get_slice("\t",head.find("uLevel"));var key=id+":"+g;var a=ln.strip_edges().split("\t",true)
		if not g.is_valid_int() or str(int(g))!=g or int(g)<1 or int(g)>9:malformed[id]=true;continue
		if found.has(key) or duplicate.has(key):found.erase(key);duplicate[key]=true;continue
		if a.size()!=head.size():continue
		var row={}
		for i in head.size():row[head[i]]=a[i]
		found[key]=row
	for ln in status:
		var k=ln.get_slice("\t",sh.find("dwSkillID"));var id=k.left(-2)
		if id not in C.IDS:continue
		if id not in C.SOURCE_STATUS_IDS or k.length()!=9 or not k.right(2).is_valid_int() or int(k.right(2))<1 or int(k.right(2))>9:malformed[id]=true;continue
		var a=ln.strip_edges().split("\t",true)
		if statuses.has(k) or duplicate.has(k):statuses.erase(k);duplicate[k]=true;continue
		if a.size()!=sh.size():continue
		var row={}
		for i in sh.size():row[sh[i]]=a[i]
		statuses[k]=row
	for id in C.IDS:
		var x=ex.get(id,{});var fields=C.source_fields(id);var first=found.get(id+":1",{})
		if x.get("Name")!=C.FACT[id].name or malformed.has(id) or first.is_empty():continue
		var ranks={}
		for n in range(1,10):
			var a:Dictionary=found.get(id+":"+str(n),{});var g=C.row(id,n)
			if a.is_empty() or not fields.keys().all(func(k):return a.get(k)==fields[k]) or a.get("dwCostMp")!=str(g.cost) or not first.keys().all(func(k):return a.get(k)==(str(n) if k=="uLevel" else str(g.cost) if k=="dwCostMp" else first[k])):break
			if x.get("Explain"+str(n))!=g.description or not C.status_valid(id,n,statuses.get(id+str(n).pad_zeros(2),{})):break
			ranks[n]=g
		if not ranks.is_empty():grades[id]=ranks
func has_species(sid:String)->bool:return species.has(sid) and grades.get(species[sid].id,{}).has(1)
func name_for(id:String)->String:return str(C.FACT.get(id,{}).get("name",""))
func lesson_name(sid:String)->String:return name_for(str(species.get(sid,{}).get("id","")))
func rank_of(pet:Dictionary)->int:
	var sid=pet.get("type_id");var a=pet.get(C.KEY)
	if not has_species(str(sid)) or not a is Dictionary or a.size()!=6 or a.get("schema")!=C.V or a.get("id")!=species[sid].id or a.get("type")!=sid or a.get("body")!=species[sid].body or pet.get("avatar")!=a.body or pet.get("origin")!="local_egg_hatch" or not pet.get("birth6") is Dictionary or pet.birth6.get("uid")!=a.get("uid") or not J.text_ok(a.get("uid")) or not Role._exact_int(a.get("rank"),1,9) or not grades[a.id].has(int(a.rank)):return 0
	return int(a.rank)
func owned(p:Dictionary,key:String,ledger)->Dictionary:
	var proof=identity.individual(p,key,ledger)
	if proof.is_empty() or not has_species(str(proof.type)):return {}
	var f=species[proof.type];var birth=ledger.rows.get(proof.type,{})
	if birth.is_empty() or proof.acquisition.get("egg_item")!=f.egg or load("res://game/egg_family_evidence.gd").signature(birth.get("local_bounds",{}))!=f.review_bounds:return {}
	return proof
func offer(p:Dictionary,key:String,ledger,lesson:Dictionary)->Dictionary:
	if policy.is_empty() or lesson.is_empty() or not lesson.get("allow_local_lesson",false):return fail("本机神技教学关闭或配置未过校验。")
	var proof=owned(p,key,ledger)
	if proof.is_empty():return fail("须本人已审原种、确切原蛋、原出生范围及真实领取/行历。")
	var pet=p.pets[key];var old=rank_of(pet);var id=species[proof.type].id
	if pet.has(C.KEY) and old==0 or OTHER.any(func(k):return pet.has(k)):return fail("该宠既有研习记录不符，不覆盖。")
	var n=old+1
	if n>9:return fail("本宠神技已经九阶，不再收费。")
	if not grades[id].has(n):return fail("该原阶原数据未核，不收费。")
	if not C.runnable(id,n,policy):return fail("该阶存在原说明与原状态或目标数分歧；严格模式未开放，已有记录保留。")
	var g=grades[id][n];var fee=int(lesson.silver_fee);var wins=int(lesson.required_wins)
	if old:
		if progress.is_empty() or not progress.get("enabled",false):return fail("未开启本机逐阶进修。")
		fee=int(progress.second_fee)+(n-2)*int(progress.extra_fee);wins=(n-1)*int(progress.wins_per_step)
	var actual=int(proof.wins) if old else int(p.get("wins",0))
	if not Role._exact_int(p.get("wins"),0,100000000) or not Role._exact_int(p.get("gold"),0,100000000):return fail("真实战绩或银两异常。")
	var text="%s · %d阶。%s %s实际胜场 %d/%d，学费%d银。独立本机教学，不授飞升或模型。"%[g.name,n,C.display_description(g,policy),"本宠" if old else "主人",actual,wins,fee]
	if actual<wins or int(p.gold)<fee:return fail(text)
	var q={"ok":true,"key":key,"skill":id,"species":proof.type,"batch_rank":n,"uid":proof.uid,"fee":fee,"wallet":int(p.gold),"individual":proof,"row":g.duplicate(true),"policy":policy.duplicate(true),"lesson":lesson.duplicate(true),"progress":progress.duplicate(true),"message":text}
	if old:q.rank=n
	return q
func commit(p:Dictionary,now:Dictionary,writer:Callable)->Dictionary:
	var candidate=p.duplicate(true);candidate.gold=int(now.wallet)-int(now.fee)
	candidate.pets[now.key][C.KEY]={"schema":C.V,"id":now.skill,"type":now.species,"uid":now.uid,"body":now.individual.body,"rank":now.batch_rank}
	var saved=writer.call(candidate.duplicate(true))
	if not saved is Dictionary or saved.get("ok")!=true:return fail("保存失败，未扣银或改变神技。")
	p.clear();p.merge(candidate,true)
	return {"ok":true,"persisted":true,"message":"本宠真实神技%s已至%d阶。"%[name_for(now.skill),now.batch_rank]}
func combat_row(u:Dictionary,p:Dictionary,key:String,pet:Dictionary,ledger)->Dictionary:
	if not C.policy_ok(policy) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("auto_template")!="hatched_catalog" or u.get("source_pet_id")!=key:return {}
	var n=rank_of(pet)
	if n==0 or not C.runnable(str(pet[C.KEY].id),n,policy):return {}
	var proof=owned(p,key,ledger)
	if proof.is_empty() or proof.uid!=u.get("birth_source_uid") or proof.type!=u.get("source_type") or proof.body!=u.get("source_appearance") or p.pets[key][C.KEY]!=pet[C.KEY]:return {}
	var r=grades[species[proof.type].id][n].duplicate(true)
	r.merge({"appearance":proof.body,"species_id":proof.type,"source_pet_uid":proof.uid,"source_pet_key":key,"policy":policy.duplicate(true)},true)
	u[C.KEY]=r.duplicate(true)
	return r
static func stamp_ok(u:Dictionary,r:Dictionary)->bool:
	return C.actor_ok(u,r) and C.row_ok(r) and u.get(C.KEY)==r
static func dispatch(id:String,r:Dictionary)->bool:
	# 6101360 already names ordinary sea lion/chief/monster bites. Only the
	# actually learned owned-divine row enters this new shared mechanism.
	return id in C.IDS and (id not in [C.BITE]+C.SUPPORT or r.get("kind")=="owned_divine_batch")
static func eligible(sim,u:Dictionary,r:Dictionary)->Array:
	if u.get("hp",0)<=0 or not stamp_ok(u,r):return []
	var friendly=r.id in C.POSITIVE+[C.CLEANSE,C.MANA_RESTORE]
	return sim.units.keys().filter(func(k):return int(sim.units[k].hp)>0 and (sim.units[k].side==u.side)==friendly and (r.id!=C.BREATH or Strikes.front_eligible(sim,k)) and (r.id!=C.MANA_RESTORE or k!=u.id))
static func slot_index(k:String)->int:
	if k.begins_with("enemy") and k.trim_prefix("enemy").is_valid_int():return int(k.trim_prefix("enemy"))
	var i=["hero1","hero2","pet1","pet2"].find(k)
	return 100+i if i>=0 else 1000
static func geometry(sim)->Dictionary:
	var count=sim.units.keys().filter(func(k):return str(k).begins_with("enemy")).size()
	var sizes=Formation.row_sizes(count) if count>=6 else []
	if sizes.is_empty():
		var left=count
		while left>0:sizes.append(mini(2,left));left-=2
	var out={};var n=1
	for row in sizes.size():
		for col in sizes[row]:
			# Integer centred logical rows refer to true current local enemy slots.
			out["enemy"+str(n)]=Vector2i(col*2-(int(sizes[row])-1),row*2);n+=1
	return out
static func chosen(sim,u:Dictionary,target:String,r:Dictionary)->Array:
	var pool=eligible(sim,u,r)
	if not target in pool:return []
	if r.id==C.BREATH:return Strikes.breath_targets(sim,target,sim.units.keys().filter(func(k):return int(sim.units[k].hp)>0 and sim.units[k].side!=u.side))
	if r.id in C.STRIKES:return [target]
	pool.erase(target)
	if r.id==C.SWEEP:
		var loc=geometry(sim)
		if not loc.has(FrontBack.slot(sim.units[target])):return []
		var center:Vector2i=loc[FrontBack.slot(sim.units[target])]
		pool=pool.filter(func(k):return loc.has(FrontBack.slot(sim.units[k])))
		pool.sort_custom(func(a,b):
			var va:Vector2i=loc[FrontBack.slot(sim.units[a])]-center;var vb:Vector2i=loc[FrontBack.slot(sim.units[b])]-center
			var da=absi(va.x)+absi(va.y) if r.policy.adjacency=="nearest_manhattan" else va.length_squared()
			var db=absi(vb.x)+absi(vb.y) if r.policy.adjacency=="nearest_manhattan" else vb.length_squared()
			return da<db if da!=db else slot_index(str(a))<slot_index(str(b)))
	else:pool.sort_custom(func(a,b):return slot_index(FrontBack.slot(sim.units[a]))<slot_index(FrontBack.slot(sim.units[b])))
	return [target]+pool.slice(0,mini(pool.size(),C.target_cap(r,r.policy)-1))
static func provenance(u:Dictionary,v:Dictionary,r:Dictionary)->Dictionary:
	return {"art_scope":"owned_divine_batch","rank":r.rank,"source_id":u.id,"source_body":u.source_appearance,"source_type":u.source_type,"source_pet_uid":u.birth_source_uid,"source_pet_key":u.source_pet_id,"target_id":v.id,"target_body":v.source_appearance,"target_type":v.source_type,"target_pet_uid":str(v.get("birth_source_uid","")),"target_pet_key":str(v.get("source_pet_id","")),"percent":r.percent}
static func cast(sim,e:Array,u:Dictionary,target:String,r:Dictionary)->String:
	var picks=chosen(sim,u,target,r)
	if picks.is_empty():return ""
	var id:String=r.id
	var before=int(u.mp)+int(r.cost);var base=provenance(u,sim.units[target],r)
	e[-1].merge(base,true);e[-1].merge({"batch_targets":picks.duplicate(),"target_count":picks.size(),"source_visual_beats":1,"policy":r.policy.duplicate(true),"mp_before":before,"mp_after":int(u.mp),"mp_cost":r.cost},true)
	if id in C.STRIKES:
		Strikes.cast(sim,e,u,target,r,picks);return ""
	if id in C.SUPPORT:return Aid.cast(sim,e,u,target,r,picks)
	var shared=0
	if id==C.CLEANSE and r.policy.cleanse_chance=="shared":shared=sim.rng.randi_range(1,100)
	var fresh=""
	for key in picks:
		if u.hp<=0:break
		var v:Dictionary=sim.units[key]
		if v.hp<=0:continue
		var mark=provenance(u,v,r)
		if id in C.DIRECT:
			var raw=int(sim._damage(u,v,1.0))
			var wanted=maxi(1,roundi(float(raw)*int(r.percent)*.01) if r.policy.rounding=="nearest" else floori(float(raw)*int(r.percent)*.01))
			var from=e.size();var hp=int(v.hp)
			sim._apply(e,u,v,id,wanted,1)
			for event in e.slice(from):
				# Actual selected body's own receipt, not passive guardian diversion or later revival.
				if event.get("actor")==u.id and event.get("target")==v.id and (event.get("skill")==id and event.get("kind") in ["damage","defeat"] or event.get("kind")=="evade" and event.get("incoming_skill")==id):
					event.merge(mark,true);event.merge({"normal_hit_baseline":raw,"requested_damage":wanted,"hp_before":hp},true)
			continue
		if id==C.CLEANSE:
			var rolled=shared if shared>0 else sim.rng.randi_range(1,100)
			var cleared=[]
			if rolled<=int(r.percent):
				cleared=load("res://game/school_recovery.gd").cleanse(v,true)
				sim._ev(e,"cleanse",u.id,key,id,cleared.size());e[-1].removed=cleared
			else:sim._ev(e,"resist",u.id,key,id,0)
			e[-1].merge(mark,true);e[-1].merge({"chance_pct":r.percent,"roll":rolled,"success":rolled<=int(r.percent)},true)
			continue
		if id==C.WOUND and load("res://game/control_resistance_bridge.gd").school_negative(sim,e,u,v,id):
			e[-1].merge(mark,true);continue
		var old=E.state(v,id)
		var refreshed=old.is_empty() or r.policy.refresh=="replace" or int(old.percent)<int(r.percent)
		if refreshed:
			if not v.get(C.STATUS) is Dictionary:v[C.STATUS]={}
			v[C.STATUS][id]={"skill":id,"rank":r.rank,"percent":r.percent,"turns":2,"source":C.identity(u),"target":C.identity(v),"source_status_group":C.status_group(id),"source_event_group":"NULL","policy":r.policy.duplicate(true)}
			if key==u.id:fresh=id
		var state=E.state(v,id)
		if state.is_empty():continue
		sim._ev(e,"buff" if id==C.SHIELD else "debuff",u.id,key,id,int(state.turns))
		e[-1].merge(mark,true);e[-1].merge({"attempt_rank":r.rank,"rank":int(state.rank),"percent":int(state.percent),"refreshed":refreshed,"stat":"received_damage_reduction" if id==C.SHIELD else "received_healing_reduction","status_source":state.source.duplicate(true),"source_status_group":state.source_status_group,"source_event_group":"NULL"},true)
	return fresh
