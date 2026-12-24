extends RefCounted
## Verified original 6197174/6197175 are independent earned actives, not star/paid spells.
const IDS=["6197174","6197175"]
const NAMES={"6197174":"眩晕","6197175":"麻痹"}
const CHANCES={"6197174":30,"6197175":35}
const MARK="earned_dao_control"
const BASE="res://rules/pet_dao_control.json"
const USER="user://pet_dao_control.local.json"
const REVIEWED="res://rules/pet_dao_control_reviewed.json"
const Role=preload("res://game/role_creation.gd")
const Bridge=preload("res://game/control_resistance_bridge.gd")
static func config(d,o):
	if not d is Dictionary or d.size()!=6 or d.get("schema")!="kx.dao-active-control/1" or not o is Dictionary:return {}
	var p=d.duplicate();p.erase("schema")
	for k in o:
		if not p.has(k):return {}
		p[k]=o[k]
	return p if p.enabled is bool and p.require_damage is bool and Role._exact_int(p.damage_percent,1,250) and p.paralysis_effect in ["skip_action","damage_only"] and p.authority in ["compendium","5670","strict"] else {}
static func settings():
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));var o={};var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(USER.get_file()) or dir.dir_exists(USER.get_file()):return {}
	if FileAccess.file_exists(USER):
		var f=FileAccess.open(USER,FileAccess.READ)
		if f==null or f.get_length()>2048:return {}
		o=JSON.parse_string(f.get_as_text())
	return config(d,o)
static func resolve(id:String,type:String,name:String,cfg:Dictionary,plans:Dictionary)->Dictionary:
	if not id in IDS or cfg.is_empty():return {}
	var local={"cost":800,"chance":CHANCES[id]};var source=JSON.parse_string(FileAccess.get_file_as_string(REVIEWED));var known={}
	if source is Dictionary and source.get("schema")=="kx.reviewed-dao-control/1":
		var pick=source.get("species",{}).get(type,{})
		if pick.get("name")==name and pick.get("id")==id and Role._exact_int(pick.get("rank"),2,4) and Role._exact_int(pick.get("pid"),1,130) and Role._exact_int(pick.get("cost"),400,800) and Role._exact_int(pick.get("chance"),30,50):
			if str(int(pick.rank))+":"+id in plans:known=pick
	var differs=not known.is_empty() and (known.cost!=local.cost or known.chance!=local.chance)
	if cfg.authority=="strict" and differs:return {}
	var use=cfg.authority=="compendium" and not known.is_empty()
	return {"cost":int(known.cost if use else local.cost),"chance":int(known.chance if use else local.chance),"authority":"宝典" if use else "5670","reviewed":known.duplicate(true),"conflict":differs,"native":local}
static func row(r,type:String,name:String,plan:Dictionary):
	var cfg=settings();var id=str(r.get("id",""))
	if cfg.is_empty() or not cfg.enabled or not id in IDS or r.get("effect")!="dao_control" or r.get("cost")!=800 or r.get("amount")!=CHANCES[id] or r.get("turns")!=2 or r.get("route_proof",{}).is_empty():return {}
	var choice=resolve(id,type,name,cfg,plan)
	if choice.is_empty():return {}
	var title=NAMES[id];var msg="【%s】%d法，单敌%d%%概率，控制2回合。"%[choice.authority,choice.cost,choice.chance]
	if choice.conflict:msg+=" 5670配置原%d法/%d%%；宝典经确切物种/内丹阶映射，原不一致。"%[choice.native.cost,choice.native.chance]
	if choice.reviewed.is_empty():msg+=" 未见该物种可靠宝典对应，采用原5670表。"
	return {"id":id,"name":title,"kind":"core_dao_control","rank":1,"level":1,"targets":1,"target_kind":"enemy","cost":choice.cost,"chance":choice.chance,"turns":2,"route_proof":r.route_proof.duplicate(true),"policy":cfg,"choice":choice,"description":msg+" 实际伤害为本机独立参数；麻痹默认阻止该单位两次行动，可改为只伤害。"}
static func install(u,pet,e):
	var uid=pet.get("birth6",{}).get("uid","")
	if uid=="" or uid!=u.get("birth_source_uid") or pet.get("type_id")!=u.get("source_type") or not pet.get("deployed",false) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("source_pet_id","")=="":return
	var rows={}
	for id in IDS:
		var r=e.get("active",{}).get(id,{})
		if not r.is_empty():rows[id]=r.duplicate(true)
	if not rows.is_empty():u[MARK]={"uid":uid,"type":pet.type_id,"key":u.source_pet_id,"dao_rank":int(e.rank),"rows":rows}
static func valid(u,id,sk)->bool:
	var a=u.get(MARK,{})
	var row_=sk.duplicate(true);row_.erase("enabled") # actions() adds this one display field before calling cast_obstacle.
	return id in IDS and not a.is_empty() and u.get("side")=="ally" and u.get("id") in ["pet1","pet2"] and a.get("uid","")!="" and a.uid==u.get("birth_source_uid") and a.type==u.get("source_type") and a.key==u.get("source_pet_id") and a.rows.get(id)==row_ and sk.get("cost")==sk.get("choice",{}).get("cost") and sk.get("turns")==2 and sk.get("chance")==sk.get("choice",{}).get("chance")
static func clear(v):
	if str(v.get("pet_stun_proof",{}).get("skill","")) in IDS:v.erase("pet_stun");v.erase("pet_stun_proof")
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,sk:Dictionary):
	var id=str(sk.id)
	if not valid(u,id,sk):return
	var cfg=sk.policy;var proof={"uid":u.birth_source_uid,"pet_key":u.source_pet_id,"dao_rank":u[MARK].dao_rank,"source_body":u.source_appearance,"target_body":v.source_appearance,"source_type":u.source_type,"rank":1,"chance":int(sk.chance),"cost":int(sk.cost),"authority":sk.choice.authority,"reviewed_index":int(sk.choice.reviewed.get("index",0))}
	e[-1].merge(proof,true)
	e[-1].mp_before=int(u.mp)+int(sk.cost);e[-1].mp_after=int(u.mp)
	var damage=maxi(1,roundi(sim._damage(u,v,1.0)*.01*int(cfg.damage_percent)))
	var n=e.size();var landed=sim._apply(e,u,v,id,damage)
	var hit=0;var lethal=false
	for x in e.slice(n):
		if x.get("target")!=v.id:continue
		if x.get("kind") in ["defeat","revive"]:lethal=true
		if x.get("actor")==u.id and x.get("skill")==id and x.get("kind")=="damage":
			x.merge(proof,true);hit+=int(x.amount)
	if not landed or lethal or v.hp<=0 or (cfg.require_damage and hit<=0):return
	var roll=sim.rng.randi_range(1,100)
	sim._ev(e,"dao_control_roll",u.id,v.id,id,0)
	var receipt:Dictionary=e[-1];receipt.merge(proof,true);receipt.draw=roll;receipt.applied=false;receipt.hp_loss=hit;receipt.after_turns=0;receipt.reason="未触发"
	if roll>int(sk.chance):return
	if Bridge.school_negative(sim,e,u,v,id):receipt.reason="抵抗";return
	if id=="6197175" and cfg.paralysis_effect=="damage_only":receipt.reason="本机仅伤害";return
	var prev=int(v.get("pet_stun",0))
	receipt.after_turns=maxi(prev,2)
	if prev>=2:receipt.reason="已有控制，不延长";return
	v.pet_stun=2;v.pet_stun_proof={"rank":1,"skill":id,"source_id":u.id,"source_body":u.source_appearance,"source_pet_uid":u.birth_source_uid}
	receipt.applied=true;receipt.reason="成功"
	sim._ev(e,"dao_control_status",u.id,v.id,id,2);e[-1].merge(proof,true)
