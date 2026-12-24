extends "res://game/trio_branch_lessons.gd"
## Three independent original recovery techniques. Only living field
## allies can receive HoT/cleanse; the actual same dead body for revive.
const ControlState=preload("res://game/school_control.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const CapLayer=preload("res://game/school_vital_layers.gd")
const Mechanism=preload("res://game/school_support.gd")
const RECOVERY_IDS=["200032","200024","200012","200083"]
const OfficeGen=preload("res://game/pet_office_civil_effects.gd")
const FACT={
	"200032":{"name":"召魂术","level":51,"mp":34,"page":2,"pos":15,"pre":"200020","t":"dead_ally","targets":1,"percent":5,"using":"2","uTarget":"2","hits":"1","interval":"0","tokens":["复活单体目标","生命总值的5%","20星"],"description":"复活当前战场上仍存在的一名阵亡队友，恢复最大生命5%，不恢复MP、不生成新单位。官员星级额外收益未核实，不假定。"},
	"200024":{"name":"玉清心诀","level":73,"mp":62,"page":2,"pos":24,"pre":"200020","t":"ally","targets":1,"percent":18,"using":"2","uTarget":"2","hits":"1","interval":"0","tokens":["单体目标每回合恢复生命总值的18%","上限1500","持续2回合"],"description":"指定一名活友，随后其自己两次回合各恢复最大生命18%，每次上限1500，不复活。"},
	"200083":{"name":"九天甘露术","level":94,"mp":192,"page":2,"pos":23,"pre":"200024","t":"ally","targets":2,"percent":10,"using":"2","uTarget":"5","area":"10401","hits":"1","interval":"0","tokens":["使2名队友","恢复生命总值的10%","持续2回合"],"description":"选一名活友，按本机相邻阵位选第二名活友；随后每人自己两个回合各恢复当前最大HP10%，原一级未列治疗上限；不立即回复、不复活。"},
	"200012":{"name":"祛邪术","level":128,"mp":141,"page":1,"pos":4,"pre":"200007","t":"ally","targets":1,"percent":0,"using":"2","uTarget":"2","hits":"1","interval":"0","tokens":["解除单体的不良状态"],"description":"解除一名活友已支持的负面状态。保留正面效果、装备和主动自付代价；尚未证实的免疫/后续净化不虚构。"}
}
const EXPECT={
	"200032":{"strStatusName":"召魂术","strStatusDesc":"消耗法力，复活单体目标。","dwTurnAmount":"0","eIsGoodStatus":"1","strStatusEffect":"NULL"},
	"200024":{"strStatusName":"玉清心诀","strStatusDesc":"使单体在一定回合持续恢复HP","dwTurnAmount":"2","eIsGoodStatus":"1","strStatusEffect":"buff_624","strEventEffect":"magic_200024"},
	"200083":{"strStatusName":"九天甘露术","strStatusDesc":"范围恢复队员的HP","dwTurnAmount":"2","eIsGoodStatus":"1","strStatusEffect":"buff_624","strAddEffect":"magic_200020","strEventEffect":"magic_200024"},
	"200012":{"strStatusName":"祛邪术","strStatusDesc":"解除单体状态","dwTurnAmount":"2","eIsGoodStatus":"1","strStatusEffect":"NULL","dwCard":"10030"}
}
const CONFIG="res://rules/school_recovery_policy.json"
const LOCAL="user://school_recovery.local.json"
const HOT="200024"
const GROUP_HOT="200083"
const HOT_IDS=[HOT,GROUP_HOT]
static func settings()->Dictionary:
	var p=JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	if not p is Dictionary or p.size()!=7 or p.get("schema")!="kx.school-recovery/1" or not p.get("fees") is Dictionary:return {}
	if FileAccess.file_exists(LOCAL):
		var f=FileAccess.open(LOCAL,FileAccess.READ)
		if not f or f.get_length()>8192:return {}
		var a=JSON.parse_string(f.get_as_text())
		if not a is Dictionary:return {}
		for k in a:
			if k=="fees" and a.fees is Dictionary:
				for id in a.fees:
					if id not in RECOVERY_IDS:return {}
					p.fees[id]=a.fees[id]
			elif k in ["enabled","hot_refresh","revive_clear_temp","cleanse_bleed","hot_stack"]:p[k]=a[k]
			else:return {}
	if p.fees.size()!=RECOVERY_IDS.size() or p.get("hot_stack") not in ["strongest","independent"]:return {}
	for k in ["enabled","hot_refresh","revive_clear_temp","cleanse_bleed"]:
		if not p.get(k) is bool:return {}
	for id in RECOVERY_IDS:
		if not Base.uint(p.fees.get(id),1000000):return {}
	return p
func load_recovery(m)->Array:
	error="";status_files=[];status_stamps=[]
	var p=settings()
	if p.is_empty() or not p.enabled:fail("后续恢复术独立配置关闭/错误。");return []
	var path=m.db._safe_file(["ini","sdb_tsv","SkillStatus.tsv"])
	var f=FileAccess.open(path,FileAccess.READ) if path!="" else null
	if not f or f.get_length()>4*1024*1024:fail("缺原恢复术状态表。");return []
	var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var rs={}
	if cols.count("dwSkillID")!=1:fail("缺原恢复状态ID。");return []
	while f.get_position()<f.get_length():
		var line=f.get_line();if line.length()>32768:fail("原恢复状态行异常。");return []
		var a=line.split("\t");if a.size()<=cols.find("dwSkillID"):continue
		var key=a[cols.find("dwSkillID")]
		if key.ends_with("01") and key.trim_suffix("01") in RECOVERY_IDS:rs[key]=a if not rs.has(key) and a.size()==cols.size() else []
	var proved=[];var problems=[]
	for id in RECOVERY_IDS:
		var d=FACT[id]
		if not m.rows.has(d.pre) and not proved.any(func(x):return x.id==d.pre):problems.append(id+" 前置原课未证");continue
		var a=rs.get(id+"01",[]);var ok=a.size()==cols.size()
		if not ok:problems.append(id+" 原状态缺失");continue
		for k in EXPECT[id]:
			if cols.count(k)!=1 or a[cols.find(k)]!=EXPECT[id][k]:ok=false
		if not ok:problems.append(id+" 原状态不符");continue
		var r=load_entry(m,id,d,p)
		if r.is_empty():problems.append(id+" "+error);continue
		r.merge({"turns":2 if id in HOT_IDS else 0,"cap":1500 if id==HOT else 0,"hot_refresh":p.hot_refresh,"hot_stack":p.hot_stack,"revive_clear_temp":p.revive_clear_temp,"cleanse_bleed":p.cleanse_bleed})
		proved.append(r)
	if not proved.is_empty():status_files.append(path);status_stamps.append(m.stamp(path))
	error="；".join(problems);return proved

static func dead_eligible(u:Dictionary)->bool:
	var id=str(u.get("id",""))
	# Only same present corpse; no storage, replacement, capture, summon
	# placeholder or alternate body from outside the active field.
	if int(u.get("hp",1))!=0 or u.get("side")!="ally" or id not in ["hero2","pet1","pet2"] or str(u.get("source_appearance",""))=="":return false
	return id=="hero2" or str(u.get("source_pet_id",""))!=""
static func removable(u:Dictionary,include_bleed:bool)->Array:
	var out=[]
	if not u.get("trap_frozen",{}).is_empty():out.append("501224")
	if include_bleed and not u.get("trap_burning",{}).is_empty():out.append("501225")
	for id in ControlState.ALL_CONTROL_IDS:
		var states=u.get("school_control_status",{})
		var state=states.get(id,{}) if states is Dictionary else {}
		if state is Dictionary and int(state.get("turns",0))>0:out.append(id)
	for k in ["sleep","bind","pet_stun","weak","huabing","shura_sleep","hg_turns"]:
		if int(u.get(k,0))>0:out.append("300026" if k=="shura_sleep" and u.get("shura_sleep_id")=="300026" else k)
	if include_bleed and int(u.get("bleed",0))>0:out.append("bleed")
	if include_bleed and u.has("pet_star_rend_dot_v1"):
		var rind=load("res://game/pet_star_bite.gd").state(u)
		if not rind.is_empty():out.append(rind.skill)
	if include_bleed and u.has("pet_venom_dot_v1") and not load("res://game/pet_venom_art.gd").state(u).is_empty():out.append("6101362")
	if not Mechanism.state(u,"300067").is_empty():out.append("300067")
	if not preload("res://game/shura_ghost_curse.gd").state(u).is_empty():out.append("300012")
	for id in preload("res://game/pet_batch_art_contract.gd").NEGATIVE:
		if (include_bleed or id not in preload("res://game/pet_batch_art_contract.gd").DOT) and not load("res://game/pet_batch_art_effects.gd").state(u,id).is_empty():out.append(id)
	for id in Accuracy.NEGATIVE:
		if not Accuracy.state(u,id).is_empty():out.append(id)
	if not Dual.state(u).is_empty():out.append(Dual.ID)
	for id in CapLayer.NEGATIVE:
		if not Mechanism.state(u,id).is_empty():out.append(id)
	for id in ["400001","400041","300072","300042","300043","500006"]:
		if include_bleed and not Mechanism.state(u,id).is_empty():out.append(id)
	return out
static func cleanse(u:Dictionary,include_bleed:bool)->Array:
	var removed=removable(u,include_bleed);var failed=[]
	var extras={"pet_stun":["pet_stun_proof"],"weak":[],"huabing":["huabing_pct","huabing_proof"],"shura_sleep":["shura_escape_pct","shura_wake_on_damage","shura_sleep_id","shura_sleep_proof"],"hg_turns":["hg_pct"],"bleed":["bleed_power","bleed_from"]}
	for k in removed:
		if k in preload("res://game/pet_batch_art_contract.gd").NEGATIVE:
			if not load("res://game/pet_batch_art_effects.gd").remove(u,k):failed.append(k)
			continue
		if k in ["6100178","6200178"]:
			load("res://game/pet_star_bite.gd").clear(u);continue
		if k=="6101362":
			load("res://game/pet_venom_art.gd").clear(u);continue
		if k in ["501224","501225"]:
			u.erase("trap_frozen" if k=="501224" else "trap_burning");continue
		if k in Accuracy.NEGATIVE:
			if not Accuracy.remove(u,k):failed.append(k)
			continue
		if k==Dual.ID:
			if not Dual.remove(u):failed.append(k)
			continue
		if k in CapLayer.NEGATIVE:
			if not CapLayer.remove(u,k):failed.append(k)
			continue
		if k=="300026":
			for key in ["shura_sleep","shura_escape_pct","shura_wake_on_damage","shura_sleep_id","shura_sleep_proof"]:u.erase(key)
			continue
		if k in ControlState.ALL_CONTROL_IDS:
			u.school_control_status.erase(k)
			if u.school_control_status.is_empty():u.erase("school_control_status")
			continue
		if k in ["300067","300012","400001","400041","300072","300042","300043","500006"]:
			u[Mechanism.SKEY].erase(k)
			if u[Mechanism.SKEY].is_empty():u.erase(Mechanism.SKEY)
			continue
		if k in ["sleep","bind","weak","bleed"]:u[k]=0
		else:u.erase(k)
		if k=="bleed":u.bleed_power=0;u.erase("bleed_from")
		else:
			for suffix in extras.get(k,[]):u.erase(suffix)
	return removed.filter(func(k):return k not in failed)
static func clear_on_revive(u:Dictionary):
	load("res://game/pet_batch_art_effects.gd").clear(u)
	if u.erase("formation_state"):
		u.erase("formation_speed_pct");u.erase("formation_speed_rounding")
	Accuracy.clear(u)
	Dual.clear(u)
	CapLayer.clear(u)
	load("res://game/pet_star_bite.gd").clear(u)
	cleanse(u,true)
	# Loss of battle-only statuses is a configurable local revive rule,
	# never loses equipment, body identity, bound XP history, mana or skills.
	u.guard=false;u.formation=0;u.sleep=0;u.bind=0;u.weak=0;u.bleed=0;u.bleed_power=0
	for k in ["fatigue_phase","fatigue_pct","formation_rate","penglai_guardians","penglai_guardians_pct","tianlei_charge",Mechanism.SKEY,"school_control_status","pet_stun","pet_stun_proof","huabing","huabing_pct","huabing_proof","shura_sleep","shura_escape_pct","shura_wake_on_damage","shura_sleep_id","shura_sleep_proof","hg_turns","hg_pct","bleed_from"]:u.erase(k)
static func cast(sim,e:Array,u:Dictionary,v:Dictionary,id:String,sk:Dictionary):
	match id:
		"200032":
			if sk.revive_clear_temp:clear_on_revive(v)
			else: # New continuous conditions end on death even if other temporary statuses are kept.
				ControlState.clear(v);CapLayer.clear(v);Accuracy.clear(v);Dual.clear(v);v.erase("trap_frozen");v.erase("trap_burning")
				var wounds=v.get(Mechanism.SKEY,{})
				if wounds is Dictionary:
					for id_ in ["400001","400041","300072","300042","300043","500006"]:wounds.erase(id_)
					if wounds.is_empty():v.erase(Mechanism.SKEY)
			var raw=mini(v.max_hp,maxi(1,roundi(float(v.max_hp)*.01*int(sk.percent))))
			var hp=OfficeGen.heal_amount(u,v,raw,0,true)
			v.hp=hp;sim._ev(e,"revive",u.id,v.id,id,hp);e[-1].merge(Mechanism.actor_proof(u,int(sk.get("rank",1))))
			if hp>raw:e[-1].office_heal_bonus=hp-raw;e[-1].office_role="112"
		"200024","200083":
			var patients=[v.id]
			if id==GROUP_HOT:
				# Local lineup adjacency, not a claimed original grid footprint.
				var lineup=["hero1","hero2","pet1","pet2"];var center=lineup.find(v.id);var legal=[]
				for uid in sim.units:
					if uid!=v.id and sim.units[uid].side==u.side and sim.units[uid].hp>0:legal.append(uid)
				legal.sort_custom(func(a,b):
					var ia=lineup.find(a);var ib=lineup.find(b)
					return absi(ia-center)<absi(ib-center) if absi(ia-center)!=absi(ib-center) else ia<ib)
				for uid in legal:
					if patients.size()<int(sk.targets):patients.append(uid)
			for uid in patients:
				apply_hot(sim,e,u,sim.units[uid],id,sk)
		"200012":
			var removed=cleanse(v,sk.cleanse_bleed);sim._ev(e,"cleanse",u.id,v.id,id,removed.size());e[-1].removed=removed
static func apply_hot(sim,e:Array,u:Dictionary,v:Dictionary,id:String,sk:Dictionary):
	if v.hp<=0:return
	var old=Mechanism.state(v,id);var update=old.is_empty() or sk.hot_refresh
	if update:
		if not v.has(Mechanism.SKEY):v[Mechanism.SKEY]={}
		v[Mechanism.SKEY][id]={"turns":int(sk.turns),"percent":int(sk.percent),"scope":"personal_turn","cap":int(sk.cap),"source_id":str(u.id),"hot_stack":str(sk.get("hot_stack","strongest"))}
		v[Mechanism.SKEY][id].merge(Mechanism.actor_proof(u,int(sk.get("rank",1))))
		var extra=OfficeGen.extra_heal(u,false,true)
		if extra>0:v[Mechanism.SKEY][id].office_heal_flat=extra;v[Mechanism.SKEY][id].office_allow_over_cap=bool(u.local_pet_office.heal_above_cap)
	var actual=Mechanism.state(v,id)
	sim._ev(e,"buff",u.id,v.id,id,int(actual.turns));e[-1].stat="heal_over_time";e[-1].percent=int(actual.percent);e[-1].refreshed=update;e[-1].merge(Mechanism.stored_proof(actual))
static func potential(v:Dictionary,r:Dictionary)->int:
	var amount=roundi(v.max_hp*.01*int(r.percent))
	var raw=mini(amount,int(r.cap)) if int(r.cap)>0 else amount
	var total=raw+int(r.get("office_heal_flat",0))
	return mini(total,int(r.cap)) if int(r.cap)>0 and not r.get("office_allow_over_cap",false) else total
static func tick(sim,e:Array,v:Dictionary):
	if int(v.hp)<=0:return
	var active=[];var strongest="";var best=-1;var independent=true
	for id in HOT_IDS:
		var r=Mechanism.state(v,id)
		if r.is_empty():continue
		active.append(id)
		if str(r.get("hot_stack","strongest"))!="independent":independent=false
		if potential(v,r)>best:strongest=id;best=potential(v,r)
	for id in active:
		var r=Mechanism.state(v,id)
		if independent or id==strongest:
			var n=mini(int(v.max_hp)-int(v.hp),load("res://game/pet_batch_art_effects.gd").heal(v,potential(v,r),"regen"));n=maxi(0,n)
			v.hp+=n;sim._ev(e,"heal",str(r.source_id),v.id,id,n);e[-1].phase="tick";e[-1].percent=int(r.percent);e[-1].merge(Mechanism.stored_proof(r))
		else:
			# Both source statuses share the exact original visual layer; this
			# unresolved stacking rule is explicitly local. Only actual heals
			# emit heal ticks, never two identical fake source animations.
			sim._ev(e,"hot_suppressed",str(r.source_id),v.id,id,0);e[-1].strongest=strongest;e[-1].merge(Mechanism.stored_proof(r))
		r.turns=int(r.turns)-1
		if r.turns<=0:v[Mechanism.SKEY].erase(id)
	if v.has(Mechanism.SKEY) and v[Mechanism.SKEY].is_empty():v.erase(Mechanism.SKEY)
