extends RefCounted
const R=preload("res://game/school_park_rules.gd")
const State=preload("res://game/school_park_state.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Registry=preload("res://game/source_encounters.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
# Explicitly local, never claimed to be native park roster. Only real, already
# validated source species can fill this optional branch and cannot be caught.
const FILLERS=["200110","100110"]
static func make(base,p:Dictionary,model,plan:Dictionary,t:int)->Dictionary:
	var d=State.state(p)
	if d.is_empty() or not State.active(p) or not plan.get("ok",false) or not Compare.same_data(plan,State.plan(p,t,model.policy)) or not model.current(d.visit.domain) or not model.media_current() or d.visit.ground!=model.visit_stamp() or d.visit.media!=model.media.binding or base==null or base.encounter.is_empty():return R.no("本人日票、实际原图／原模型来源已变化；不开战、不改保底。")
	var school=int(d.school);var row=R.PARK[school];var specs=[]
	if plan.native:
		# One catchable original type and another real same-type opponent.
		# The unknown two source variants are NOT inferred as red/blue eggs.
		for i in 2:specs.append({"name":row[5],"source_type":row[4],"source_appearance":"monster_"+row[6]})
	else:
		var reg=Registry.new();if not reg.load_local(model.root).ok:return R.no("可选本机陪练原宠表不可核；不开该遭遇。")
		for id in FILLERS:
			var x=reg.rows.get(id,{})
			if x.is_empty() or not reg._check_model(str(x.look)).ok:return R.no("可选本机陪练原模型不可核；不借占位、不计次。")
			specs.append({"name":x.name,"source_type":x.type_id,"source_appearance":x.avatar})
	var b=Book.new();base.snapshot_for_battle(b);var policy=d.visit.policy
	for i in 2:
		var foe=b.encounter.units[4+i]
		for k in specs[i]:foe[k]=specs[i][k]
		for k in ["hp","mp","atk","def","spd"]:foe[k]=policy["local_enemy_"+k]
		foe.skills=[];b.encounter.enemy_auto[foe.id]=["attack"]
	# Original skill behavior/selection is unverified. Explicit local basic
	# attack balance only, no guessed server variants, no ordinary reward.
	var issues=b._validate_encounter(b.encounter,b.catalog)
	if not issues.is_empty():return R.no("本机后山遭遇编排与已核战斗内核不兼容。"+str(issues))
	var sim=Sim.new();sim.setup(b);sim.start(p.duplicate(true),int(plan.seed))
	if str(sim.battle_id)=="" or sim.result!="" or not sim.units.has("hero1"):return R.no("实际战斗内核未进入有效行动。")
	for id in ["enemy1","enemy2"]:
		var u=sim.units.get(id,{})
		if u.is_empty() or u.get("source_type")!=specs[int(id.right(1))-1].source_type or u.get("source_appearance")!=specs[int(id.right(1))-1].source_appearance:return R.no("实际战斗外键未正确绑定。")
	var avatars={};for id in sim.units:avatars[id]=sim.units[id].source_appearance
	return {"ok":true,"sim":sim,"avatars":avatars,"native":plan.native,"label":("本门原生宠·明确单机普通形态" if plan.native else "可选本机陪练·不可捕获")}
