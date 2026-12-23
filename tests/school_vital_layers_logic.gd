extends "res://tests/school_assistance_logic.gd"
const Limit=preload("res://game/school_vital_skills.gd")
const Layer=preload("res://game/school_vital_layers.gd")
const Support=preload("res://game/school_support.gd")
const Recovery=preload("res://game/school_recovery.gd")
func finish():print("SCHOOL_VITAL_LAYERS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-school-vital-layers-logic-"),"isolated real source fixture"):finish();return
	var src="";var cache="";var potion=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
		if a=="--with-draughts":potion=true
	var b=Book.new();b.setup();b.load_school_training(src)
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")));var profiles={}
	var strict=b.combat_school_advanced[3]
	if not ck(not strict.rows.has("300000") and not strict.rows.has("300001") and "500神力" in strict.limits.error,"default original GP requirement and dependent skill locked"):finish();return
	for sid in [2,3]:
		if sid==3:
			var chosen=FileAccess.open(Limit.LOCAL,FileAccess.WRITE);chosen.store_string('{"shura_curse_mode":"guide_ordinary"}');chosen.close()
			b=Book.new();b.setup();b.load_school_training(src);g=Growth.new().setup(b)
		var m=b.school_training if sid==2 else b.combat_school_advanced[3]
		var ids=Limit.COURSE_IDS[sid]
		if not ck(ids.all(func(id):return m.rows.has(id)),"actual original level/status records "+str(sid)+" "+m.limits.error):finish();return
		var p=role.candidate(g,sid,0,"上限真修","adventure").profile;p.level=95;p.gold=10000
		ck(not m.quote(p,ids[0]).ok and not m.quote(p,ids[1]).ok,"source prerequisites")
		for k in (["200005","200007"] if sid==2 else ["300005","300067"]):
			if not ck(learn(m,p,k),"actual required first skill "+k):finish();return
		for id in ids:
			var row=m.rows[id];var low=p.duplicate(true);low.level=int(row.level)-1
			ck(not m.quote(low,id).ok,"actual original learning level")
			var old=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==old,"true failed storage no tuition"):finish();return
			if not ck(learn(m,p,id) and int(p.gold)==int(old.gold)-int(row.branch_fee) and not m.quote(p,id).ok,"exact one real payment"):finish();return
			ck(row.cost==(64 if id=="300000" else int(Limit.FACT[id].mp)) and row.turns==2 and row.percent==(6 if sid==2 else -6) and fx is Dictionary and fx.routes.has(id+":1") and Limit.Rank.exact_route(row.route_proof,fx.routes[id+":1"]),"exact original rule and full route")
		p=JSON.parse_string(JSON.stringify(p));profiles[sid]=p
		var s=Sim.new().setup(b);s.start(p,33);focus(s,"hero1")
		var u=s.units.hero1;var v=s.units.hero2 if sid==2 else s.units.enemy1;var other=s.units.pet1 if sid==2 else s.units.enemy2
		var originals={}
		for x in [v,other,u]:originals[x.id]=[x.max_hp,x.hp,x.max_mp,x.mp]
		var first=ids[0];var selected=v.id;var mp=u.mp
		var r=s.act(first,selected)
		var hits=r.events.filter(func(e):return e.skill==first and e.kind in ["buff","debuff"])
		if not ck(r.ok and u.mp==mp-int(m.rows[first].cost) and hits.size()==2 and hits.all(func(e):return e.stat=="max_hp" and int(e.percent)==(6 if sid==2 else -6)) and not r.events.any(func(e):return e.kind in ["damage","heal"] and e.skill==first),"true two target max HP change, not damage or healing"):finish();return
		for e in hits:
			var x=s.units[e.target];var o=originals[e.target];var delta=roundi(float(o[0])*.06)*(1 if sid==2 else -1)
			ck(x.max_hp==int(o[0])+delta and x.hp==mini(int(o[1]),x.max_hp) and int(e.base_max)==int(o[0]) and e.absolute_max==0 and e.skill_delta==delta and Support.state(x,first).turns==2,"real max HP only, exact delta and no early self duration")
		focus(s,"hero1");mp=u.mp
		var second=ids[1];r=s.act(second,selected);var blue=r.events.filter(func(e):return e.kind in ["buff","debuff"] and e.skill==second)
		if not ck(r.ok and u.mp==mp-int(m.rows[second].cost) and blue.size()==2 and blue.all(func(e):return e.stat=="max_mp"),"true two target MP limit, no free mana"):finish();return
		for e in blue:
			var x=s.units[e.target];var oldmax=originals[e.target][2];var expected=int(oldmax)+roundi(float(oldmax)*.06)*(1 if sid==2 else -1)
			ck(x.max_mp==expected and x.mp==mini(int(e.before_current),expected) and x.has(Layer.UNIT),"independent maxMP layer and clipped current")
		# Repeated change never compounds and no clamped HP is restored.
		var base_hp=int(originals[selected][0]);var base_mp=int(originals[selected][2]);var current_hp=v.hp;var current_mp=v.mp
		var same=v.max_hp
		Layer.set_status(v,first,2,6 if sid==2 else -6,true)
		ck(v.max_hp==same and v.hp==current_hp,"refresh unchanged cap, no repeated percent")
		s._age(v);ck(int(Support.state(v,first).turns)==1,"real shared personal-turn age once")
		s._age(v);ck(v.max_hp==base_hp and v.max_mp==base_mp and v.hp<=current_hp and v.mp<=current_mp and not v.has(Layer.UNIT),"expiry restores each base, never replenishes")
		evidence["school_"+str(sid)]={"HP":hits,"MP":blue}
		# Actual negative conditions cleaned, positive remain.
		if sid==3:
			focus(s,"hero1");u.mp=u.max_mp;s.act(first,selected)
			focus(s,"hero1");u.mp=u.max_mp;s.act(second,selected)
			var c=Recovery.cleanse(v,true)
			ck(ids.all(func(id):return id in c) and v.max_hp==base_hp and v.max_mp==base_mp,"cleanse removes both actual negative cap states and recomposes")
	# Existing QA absolute-potion module is independent and reused
	# exactly, never replicate/assume its apply or expiry in this check.
	if potion:
		var draught=load("res://game/vital_draughts.gd")
		if not ck(draught!=null,"actual QA vital source module available"):finish();return
		var s=Sim.new().setup(b);s.start(profiles[2],44);var v=s.units.hero2;var base_hp=v.max_hp;var base_mp=v.max_mp
		var rec={"max_hp":{"item":"1100029","amount":1250,"at":1000,"until":1010},"max_mp":{"item":"1100034","amount":800,"at":1000,"until":1020}}
		draught.apply_unit(v,rec,1001)
		if not ck(v.max_hp==base_hp+1250 and v.max_mp==base_mp+800 and v.hp==v.max_hp and v.mp==v.max_mp,"actual QA absolute apply, not fixture reimplementation"):finish();return
		Layer.set_status(v,"200000",2,6,true);Layer.set_status(v,"200001",2,6,true)
		var gain=roundi(base_hp*.06);var mana=roundi(base_mp*.06)
		ck(v.max_hp==base_hp+1250+gain and v.max_mp==base_mp+800+mana and v.hp==base_hp+1250 and v.mp==base_mp+800,"independent base percentage excludes existing potion")
		Layer.set_status(v,"200000",2,6,true)
		ck(v.max_hp==base_hp+1250+gain,"actual duplicate refresh no compounding with potion")
		Layer.set_status(v,"300000",2,-6,true);Layer.set_status(v,"300001",2,-6,true)
		ck(v.max_hp==base_hp+1250 and v.max_mp==base_mp+800,"opposing skill layers combine once with existing absolute")
		var gone=Recovery.cleanse(v,true)
		ck(gone.has("300000") and gone.has("300001") and v.max_hp==base_hp+1250+gain and v.max_mp==base_mp+800+mana and not Support.state(v,"200000").is_empty() and not Support.state(v,"200001").is_empty(),"negative cleanse leaves actual positive and absolute layers")
		draught.expire_unit(v,1011)
		ck(v.max_hp==base_hp+gain and v.hp<=v.max_hp and v.max_mp==base_mp+800+mana,"actual QA HP expiry doesn't eat percent or MP layer")
		Layer.age(v);Layer.age(v)
		ck(v.max_hp==base_hp and v.max_mp==base_mp+800 and v.hp<=base_hp and v.mp<=v.max_mp,"skill expiry leaves actual MP absolute, no refill")
		draught.expire_unit(v,1021)
		ck(v.max_mp==base_mp and v.mp<=base_mp and not v.has(Layer.UNIT) and not v.has(Layer.ABSOLUTE),"absolute expires later, exact original maxima")
		s.start(profiles[2],45);v=s.units.hero2;draught.apply_unit(v,rec,1001)
		Layer.set_status(v,"300000",2,-6,true);var hp=v.hp
		draught.expire_unit(v,1011);var clipped=v.hp
		Layer.age(v);Layer.age(v)
		ck(v.max_hp==base_hp and v.hp==clipped and clipped<hp,"negative layer + potion expiration then true restore without free HP")
		evidence.potion={"base_hp":base_hp,"base_mp":base_mp,"potion_hp":1250,"potion_mp":800,"skill_hp":gain,"skill_mp":mana,"negative_after_expiry_hp":clipped}
	# Yuan distinct source identity never inherits another body's already
	# applied percentage from the copy used for independent construction.
	var p=profiles[2];var q=Infant.quote(p,src)
	if not ck(q.ok and Infant.commit(p,src,q,func(_x):return {"ok":true}).ok,"actual Yuan source contract"):finish();return
	var s=Sim.new().setup(b);s.start(p,50);focus(s,"hero1")
	var hero=s.units.hero1;Layer.set_status(hero,"200000",2,6,true);var hmax=hero.max_hp
	if not ck(s.enable_yuanying(p,src) and not s.yuan_reserve.has(Layer.UNIT) and Support.state(s.yuan_reserve,"200000").is_empty() and hero.max_hp==hmax,"new Yuan permanent attributes not subtract/inherit main's percentage layer"):finish();return
	var ymax=s.yuan_reserve.max_hp
	ck(s.switch_yuanying() and s.units.hero1.max_hp==ymax and s.switch_yuanying() and s.units.hero1.max_hp==hmax,"actual swap keeps each body layer independently")
	var f=FileAccess.open(Limit.LOCAL,FileAccess.WRITE);f.store_string('{"shura_curse_mode":"guide_ordinary"}');f.close();var shura=preload("res://game/martial_school.gd").new().setup_school(3);shura.load_source(src)
	ck(shura.rows["300000"].cost==64 and shura.rows["300000"].source_mp==140 and shura.rows["300000"].source_gp==500 and shura.rows["300000"].guide_mp==64 and shura.rows["300000"].local_gp==0,"explicit separate source-conflict alternative, raw route still verified")
	f=FileAccess.open(Limit.LOCAL,FileAccess.WRITE);f.store_string('{"shura_curse_mode":"unknown"}');f.close()
	ck(Limit.settings().is_empty(),"invalid config no silent default")
	finish()
