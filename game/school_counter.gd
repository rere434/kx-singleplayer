extends RefCounted
const Lessons=preload("res://game/school_counter_passives.gd")
const Power=preload("res://game/local_battle_power.gd")
const Role=preload("res://game/role_creation.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Local=preload("res://runtime/local_path.gd")
const Seal=preload("res://game/school_control.gd")
const MELEE="local_counter_melee"
const TURN="local_counter_round"
const StarMelee=preload("res://game/pet_star_melee.gd")
const ID="900003" # original name 反击; no MagicType row/verified native media.
static func route(root:String)->bool:
	var p=Local.file(root,"ini/BattleLongDistanceWeapons.ini")
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	if not f or f.get_length()>4096:return false
	var a=[]
	for ln in f.get_as_text().split("\n",false):
		var s=ln.strip_edges()
		if s!="":a.append(s)
	a.sort();return a==["431 dish","500 wyarrow"]
static func monster_body(root:String,u:Dictionary,book)->bool:
	var visual=str(u.get("source_appearance",""))
	var look=visual.trim_prefix("monster_")
	if not visual.begins_with("monster_") or not look.is_valid_int() or look!=str(int(look)) or int(look)<=0 or int(look)>9999 or not book.pet_arts.monster_types.has(str(u.get("source_type",""))):return false
	if u.get("side")=="enemy" and not u.get("original_monster_target",false):return false
	if u.get("side")=="ally" and (int(u.get("assist_stars",-1))<0 or str(u.get("source_pet_id",""))==""):return false
	# Restrict local melee inference to bodies with their own source 401.
	# No original claim about range for every EudemonType/MonsterType row.
	var p=Local.file(root,"c3/monster/%s/401.c3"%look)
	var f=FileAccess.open(p,FileAccess.READ) if p!="" else null
	return f!=null and f.get_length()>39 and f.get_length()<16777216 and f.get_buffer(20).get_string_from_ascii()=="MAXFILE C3 00001MOTI"
static func setup(sim,p:Dictionary)->Dictionary:
	var cfg=Lessons.settings()
	if cfg.is_empty() or Role.get_role(p).is_empty() or not sim.units.has("hero1"):return {}
	var h=sim.units.hero1
	var socket=Power.SocketPower.capture(p,sim.book)
	if socket.ok:h.socket_recorded_power=int(socket.total)
	else:h.erase("socket_recorded_power")
	var score=Power.read(p,sim.book,sim.units,cfg,socket)
	if not score.is_empty():h[Power.KEY]=score
	for id in (Lessons.IDS if cfg.enabled else []):
		var r=sim._school_rows.get(id,{})
		if r.is_empty():continue
		if id==Lessons.GUARD:h.school_bad_resist_pct=int(r.percent);h.school_bad_resist_rank=int(r.rank)
		elif not score.is_empty():h.counter_immune_skill=id;h.counter_immune_threshold=int(r.threshold)
	if not route(str(sim.book.pet_arts.path)):return {}
	var right=Iron.mode(p,sim.book.iron_weapon_facts)
	var hand=Iron.hand(p)
	if right not in ["","demo","invalid"]:
		# Original two ranged IDs excluded. Source weapon records have a
		# verified school/class; do not infer range from material or icon.
		var cls=right.left(3)
		preload("res://game/pet_dao_reflect.gd").weapon(h,right)
		if cls not in ["500","431"] and right.length()==6 and right.is_valid_int():h[MELEE]=true
	elif hand=="" and cfg.unarmed_melee:h[MELEE]=true
	if cfg.native_monster_melee:
		for u in sim.units.values():
			if monster_body(str(sim.book.pet_arts.path),u,sim.book):u[MELEE]=true
	return cfg.duplicate(true) if cfg.enabled else {}
static func strip_alternate(u:Dictionary)->void:
	for k in [Power.KEY,MELEE,TURN,"local_native_attack_range","local_pet_office","school_bad_resist_pct","school_bad_resist_rank","counter_immune_skill","counter_immune_threshold","trap_frozen","trap_burning"]:u.erase(k)
static func can_counter(u:Dictionary,n:int,cap:int)->bool:
	if int(u.get("hp",0))<=0 or u.get(MELEE)!=true or u.get("id","")=="" or u.get("source_type")=="yuan":return false
	for k in ["sleep","bind","shura_sleep","pet_stun"]:
		if int(u.get(k,0))>0:return false
	if not u.get("trap_frozen",{}).is_empty():return false
	if Seal.family_id(u,"stone")!="" or Seal.family_id(u,"confusion")!="":return false
	var r=u.get(TURN,{})
	return not r is Dictionary or int(r.get("round",-1))!=n or int(r.get("count",0))<cap
static func immune(u:Dictionary)->String:
	if preload("res://game/pet_core_counter_proof.gd").has_skill(u,"6198030"):return "6198030"
	var id=str(u.get("counter_immune_skill",""));var p=u.get(Power.KEY,{})
	if id not in [Lessons.IMMUNE_ZEN,Lessons.IMMUNE_RAKSHA] or u.get("id")!="hero1" or u.get("source_appearance") not in Role.AVATARS or u.get("source_type")=="yuan" or u.get(MELEE)!=true or not p is Dictionary or p.get("schema")!="kx.local-battle-power/1":return ""
	return id if int(u.get("counter_immune_threshold",-1))==Lessons.FACT[id].threshold and int(p.get("total",-1))>=Lessons.FACT[id].threshold else ""
static func after_basic(sim,e:Array,u:Dictionary,v:Dictionary,first:int)->void:
	var c=sim.counter_rules
	var native=StarMelee.counter(v);var special=not native.is_empty()
	var cap=int(native.policy.counter_per_round) if special else int(c.get("per_round",0))
	if cap<=0 or u.get("side")==v.get("side") or int(u.hp)<=0 or u.get(MELEE)!=true or not can_counter(v,sim.round_no,cap) or not is_same(sim.units.get(u.id,{}),u) or not is_same(sim.units.get(v.id,{}),v):return
	var actual=0
	for q in e.slice(first):
		if q.get("target")!=v.id or q.get("actor")!=u.id or q.get("skill")!="attack":continue
		if q.kind=="defeat":return
		if q.kind=="damage":actual+=int(q.amount)
	if actual<=0:return
	var blocked=immune(u)
	if blocked!="":
		sim._ev(e,"counter_immune",u.id,v.id,blocked,0)
		if blocked=="6198030":e[-1].merge({"uid":u.birth_source_uid,"dao_rank":u.earned_dao_counter.rank,"counter_skill":ID,"round":sim.round_no})
		else:e[-1].merge({"battle_power":int(u[Power.KEY].total),"threshold":int(u.counter_immune_threshold),"source_body":str(u.source_appearance),"target_body":str(v.source_appearance),"round":sim.round_no})
		return
	# One source chance replaces this body's generic local counter. No
	# extra generic attack on success or on failure. Other bodies keep old.
	var roll=sim.rng.randi_range(1,100) if special else 0
	if special and roll>int(native.counter):return
	var prev=v.get(TURN,{})
	var count=int(prev.get("count",0)) if prev is Dictionary and int(prev.get("round",-1))==sim.round_no else 0
	v[TURN]={"round":sim.round_no,"count":count+1}
	var damage_pct=int(native.policy.counter_damage_pct) if special else int(c.damage_pct)
	var amount=maxi(1,roundi(sim._damage(v,u,1.)*.01*damage_pct))
	var id=str(native.counter_id) if special else ID
	sim._ev(e,"counter_attack",v.id,u.id,id,0)
	e[-1].merge({"source_body":str(v.source_appearance),"target_body":str(u.source_appearance),"round":sim.round_no,"local_damage_pct":damage_pct})
	if special:
		e[-1].merge({"pet_star_counter":true,"source_pet_uid":native.source_uid,"source_pet_key":native.source_key,"source_type":native.source_type,"stars":native.stars,"gate":native.gate,"chance_pct":native.counter,"proc_roll":roll,"original_event_group":native.original_counter_event_group,"original_ordinary_motion":401,"requested_damage":amount})
	var start=e.size()
	sim._apply(e,v,u,id,amount) # Only ordinary act('attack') calls this hook; no recursive counter.
	if special:
		for r in e.slice(start):
			if r.get("actor")==v.id and r.get("target")==u.id and (r.get("skill")==id and r.kind in ["damage","defeat"] or r.kind=="evade" and r.get("incoming_skill")==id):
				r.merge({"pet_star_counter":true,"source_pet_uid":native.source_uid,"source_pet_key":native.source_key,"source_type":native.source_type,"source_body":native.source_body,"target_body":u.source_appearance,"stars":native.stars,"gate":native.gate,"chance_pct":native.counter,"proc_roll":roll,"original_event_group":native.original_counter_event_group,"requested_damage":amount},true)
