extends RefCounted
const MARK="earned_dao_reflect"
const RANGE="local_native_attack_range"
const NATIVE={
	"6198071":{"name":"反震1级","desc":"被动：受到近身攻击时，有40%的几率将20%的伤害反震给对方","chance":40,"pct":20,"range":"melee"},
	"6298071":{"name":"反震2级","desc":"被动：受到近身攻击时，有70%的几率将30%的伤害反震给对方","chance":70,"pct":30,"range":"melee"},
	"6198072":{"name":"反射1级","desc":"被动：受到远程攻击时，有70%的几率将50%的伤害反射给对方，自己不受伤害","chance":70,"pct":50,"range":"ranged"}}
const BASE="res://rules/pet_dao_reflect.json"
const USER="user://pet_dao_reflect.local.json"
const REVIEW="res://rules/pet_dao_reflect_reviewed.json"
const Role=preload("res://game/role_creation.gd")
static func config(d,o):
	if not d is Dictionary or d.size()!=6 or d.get("schema")!="kx.dao-reflect/1" or not o is Dictionary:return {}
	var p=d.duplicate();p.erase("schema")
	for k in o:
		if not p.has(k):return {}
		p[k]=o[k]
	return p if p.enabled is bool and p.authority in ["compendium","5670","strict"] and p.basis in ["settled_hp","incoming_post_reduction"] and p.returned_mitigation in ["raw","core_family"] and p.allow_lethal_melee is bool else {}
static func settings():
	var d=JSON.parse_string(FileAccess.get_file_as_string(BASE));var o={};var dir=DirAccess.open("user://")
	if dir==null or dir.is_link(USER.get_file()) or dir.dir_exists(USER.get_file()):return {}
	if FileAccess.file_exists(USER):
		var f=FileAccess.open(USER,FileAccess.READ)
		if f==null or f.get_length()>2048:return {}
		o=JSON.parse_string(f.get_as_text())
	return config(d,o)
static func resolve(id:String,type:String,name:String,cfg:Dictionary,admit:Dictionary):
	if not NATIVE.has(id) or cfg.is_empty():return {}
	var actual=NATIVE[id];var source=JSON.parse_string(FileAccess.get_file_as_string(REVIEW));var known={}
	if source is Dictionary and source.get("schema")=="kx.reviewed-dao-reflect/1":
		var rec=source.get("species",{}).get(type,{})
		var r=rec.get("rows",{}).get(id,{})
		if rec.get("name")==name and not r.is_empty() and Role._exact_int(rec.get("pid"),1,130) and Role._exact_int(r.get("rank"),1,15) and Role._exact_int(r.get("chance"),1,100) and r.get("pct")==actual.pct and str(int(r.rank))+":"+id in admit:
			known=r.duplicate();known.pid=rec.pid;known.plan=rec.plan
	var differs=not known.is_empty() and known.chance!=actual.chance
	if differs and cfg.authority=="strict":return {}
	var use=cfg.authority=="compendium" and not known.is_empty()
	return {"chance":int(known.chance if use else actual.chance),"pct":int(actual.pct),"authority":"宝典" if use else "5670","reviewed":known,"conflict":differs}
static func row(r,type:String,name:String,admit:Dictionary):
	var cfg=settings();var id=str(r.get("id",""))
	if cfg.is_empty() or not cfg.enabled or not NATIVE.has(id) or r.get("effect")!="dao_reflect" or r.get("chance")!=NATIVE[id].chance or r.get("amount")!=NATIVE[id].pct:return {}
	var f=resolve(id,type,name,cfg,admit)
	if f.is_empty():return {}
	var result={"id":id,"range":NATIVE[id].range,"pct":f.pct,"chance":f.chance,"authority":f.authority,"choice":f,"policy":cfg}
	result.description="【%s】%d%%概率返还%d%%伤害"%[f.authority,f.chance,f.pct]
	if result.range=="ranged":result.description+="；触发后本人免除本次原远程伤害"
	if f.conflict:result.description+="；5670为%d%%概率，独立版本保留。"%int(NATIVE[id].chance)
	elif f.reviewed.is_empty():result.description+="；无可信同物种宝典对应，原表。"
	return result
static func install(u,pet,e):
	var uid=pet.get("birth6",{}).get("uid","");var rows=e.get("dao_reflect",{})
	if rows.is_empty() or uid=="" or uid!=u.get("birth_source_uid") or pet.get("type_id")!=u.get("source_type") or not pet.get("deployed",false) or u.get("side")!="ally" or u.get("id") not in ["pet1","pet2"] or u.get("source_pet_id","")=="":return
	u[MARK]={"uid":uid,"type":pet.type_id,"key":u.source_pet_id,"dao_rank":int(e.rank),"rows":rows.duplicate(true)}
static func weapon(u,id:String):
	u.erase(RANGE)
	if id.length()==6 and id.is_valid_int() and id.left(3) in ["431","500"]:
		u[RANGE]={"source":"BattleLongDistanceWeapons.ini","class":id.left(3),"actual_item":id}
static func distance(u):
	var r=u.get(RANGE,{})
	if r is Dictionary and r.get("source")=="BattleLongDistanceWeapons.ini" and r.get("class") in ["431","500"] and str(r.get("actual_item","")).length()==6 and str(r.actual_item).is_valid_int() and str(r.actual_item).left(3)==r.get("class") and u.get("local_counter_melee")!=true:return "ranged"
	return "melee" if r.is_empty() and u.get("local_counter_melee")==true else ""
static func same(v,f):
	return not f.is_empty() and v.get("side")=="ally" and v.get("id") in ["pet1","pet2"] and f.get("uid","")!="" and f.uid==v.get("birth_source_uid") and f.type==v.get("source_type") and f.key==v.get("source_pet_id")
# Only confirmed ordinary enemy contacts; unproved physical sources, returns,
# DOT and additional spell segments cannot consume this native proc.
static func window(sim,e:Array,u,v,id:String,total:int)->Dictionary:
	var f=v.get(MARK,{})
	if total<=0 or id!="attack" or not same(v,f) or sim.actor!=u.get("id") or u.get("side")!="enemy" or int(u.get("hp",0))<=0 or int(v.get("hp",0))<=0 or not is_same(sim.units.get(u.id),u) or not is_same(sim.units.get(v.id),v):return {}
	var dist=distance(u);var r=f.rows.get(dist,{})
	if r.is_empty() or not NATIVE.has(r.id) or r.range!=dist or r.pct!=NATIVE[r.id].pct:return {}
	# Same incoming action can never take another independent native chance.
	for old in e:
		if old.get("kind")=="dao_reflect_contact" and old.get("uid")==f.uid and old.get("target")==u.id:return {}
	sim._ev(e,"dao_reflect_contact",v.id,u.id,r.id,0)
	var event=e[-1];event.merge({"uid":f.uid,"key":f.key,"rank":f.dao_rank,"source_body":v.source_appearance,"target_body":u.source_appearance,"range":dist,"basis":0,"chance":r.chance,"pct":r.pct,"authority":r.authority,"draw":0,"triggered":false,"prevented":0,"returned":0})
	return {"row":r,"proof":event,"precap":total}
static func direct(sim,e:Array,u,v,w:Dictionary,actual:int,precap:int,lethal:bool)->bool:
	if w.is_empty():return false
	var row=w.row;var audit=w.proof
	if audit.get("resolved",false):return false
	audit.resolved=true
	if row.range=="melee" and (actual<=0 or (lethal and not row.policy.allow_lethal_melee)):return false
	if int(u.hp)<=0:return false
	var basis=actual if row.policy.basis=="settled_hp" else precap
	if basis<=0:return false
	audit.basis=basis;audit.draw=sim.rng.randi_range(1,100)
	if audit.draw>row.chance:return false
	audit.triggered=true
	if row.range=="ranged":audit.prevented=actual
	var wanted=floori(float(basis)*float(row.pct)*.01);var final=sim.core_reduce_damage(u,wanted) if row.policy.returned_mitigation=="core_family" and wanted>0 else wanted
	var hp=int(u.hp);var amount=mini(hp,maxi(0,final))
	audit.returned=amount
	if amount>0:
		u.hp-=amount
		sim._ev(e,"damage",v.id,u.id,row.id,amount)
		e[-1].merge({"phase":"dao_reflected","uid":audit.uid,"source_body":v.source_appearance,"target_body":u.source_appearance,"actual_hp":hp,"remaining_hp":u.hp,"authority":row.authority},true)
		if int(u.hp)==0:sim._defeat(e,v.id,u,row.id)
	return true
static func owns_action(e:Array,u,v)->bool:
	for x in e:
		if x.get("kind")=="dao_reflect_contact" and x.get("actor")==v.id and x.get("target")==u.id:return true
	return false
