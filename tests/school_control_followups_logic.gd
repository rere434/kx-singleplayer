extends "res://tests/school_assistance_logic.gd"
const Extra=preload("res://game/school_control_followups.gd")
const Seal=preload("res://game/school_control.gd")
const Sleep=preload("res://game/trio_branch_lessons.gd")
const Bridge=preload("res://game/control_resistance_bridge.gd")
const R=preload("res://game/school_recovery.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
func finish():print("CONTROL_FOLLOWUPS_LOGIC ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-control-followups-logic-"),"isolated actual source fixture"):finish();return
	var src="";var cache="";var medicine=false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
		if a=="--with-medicine":medicine=true
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and b.pet_arts.load_local(src).ok,"actual local source and original monster identity"):finish();return
	var g=Growth.new().setup(b);var role=Role.new();role.load_local(src)
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")));var profiles={}
	for sid in [3,4]:
		var m=b.combat_school_advanced[sid];var ids=Extra.COURSE_IDS[sid]
		if not ck(ids.all(func(id):return m.rows.has(id)),"actual all five original source roots "+m.control_followups.error):finish();return
		var p=role.candidate(g,sid,0,"控制续修","adventure").profile;p.level=130;p.gold=10000
		ck(ids.all(func(id):return not m.quote(p,id).ok),"real prerequisites all locked")
		for id in (["300526","300027","300028"] if sid==3 else ["400028","400027"]):
			if not ck(learn(m,p,id),"actual original prerequisite "+id):finish();return
		for id in ids:
			var row=m.rows[id];var low=p.duplicate(true);low.level=row.level-1
			ck(not m.quote(low,id).ok,"actual required player level "+id)
			var before=p.duplicate(true);var q=m.quote(p,id)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==before,"failed true storage not charged"):finish();return
			if not ck(learn(m,p,id) and p.gold==before.gold-row.branch_fee and int(m.read(p).known[id])==1,"true one fee and exact original rank I"):finish();return
			ck(row.rank==1 and row.cost==Extra.FACT[id].mp and fx.routes.has(id+":1") and Extra.Rank.exact_route(row.route_proof,fx.routes[id+":1"]),"exact full native route")
		profiles[sid]=JSON.parse_string(JSON.stringify(p))
	var sh=Sim.new().setup(b);sh.start(profiles[3],17);sh.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(sh,"hero1")
	var u=sh.units.hero1;var v=sh.units.enemy2
	for id in Extra.COURSE_IDS[3]:
		sh.start(profiles[3],17);sh.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(sh,"hero1");u=sh.units.hero1;v=sh.units.enemy2
		var sk=sh._school_rows[id];sk.escape_pct=0;sk.sleep_escape_pct=0
		var kind=str(sk.kind);var mp=u.mp;var hp=v.hp;var other=sh.units.enemy1.hp;var current=sh.rng.state
		ck(not sh.act(id,"hero2").ok and u.mp==mp and sh.rng.state==current,"invalid ally selection no mana/RNG")
		if not ck(Seal.susceptible_pct(v,sk)==100 and Seal.susceptible_pct(sh.units.pet1,sk)==sk.person_pct,"true original wild not borrowed owned-person species"):finish();return
		var r=sh.act(id,v.id);var states=r.events.filter(func(x):return x.kind==kind and x.skill==id)
		if not ck(r.ok and u.mp==mp-sk.cost and v.hp==hp and sh.units.enemy1.hp==other and states.size()==1 and states[0].target==v.id and states[0].amount==sk.turns and states[0].chance_pct==100 and states[0].active_skill==id,"single actual monster controlled, other untouched, no direct damage"):finish();return
		evidence[id]={"mp":sk.cost,"turns":sk.turns,"person":sk.person_pct,"wild":sk.monster_pct,"actual":states}
		var consumed=0
		# Single control intentionally leaves the earlier enemy able to
		# act; drive legal actual turns until the selected true target is
		# reached instead of jumping past unaffected units.
		for n in 35:
			if consumed==int(sk.turns) or sh.result!="":break
			var ev=sh.act("defend",sh.actor)
			if not ev.ok:break
			for z in ev.events:
				if z.skill==id and ((z.target==v.id and z.kind=="skip") if kind!="confusion" else (z.actor==v.id and z.kind=="confusion_attack")):consumed+=1
		if not ck(consumed==int(sk.turns),"actual source-id personal actions consumed "+id+" count "+str(consumed)):finish();return
		ck(int(v.get("shura_sleep",0))<=0 if kind=="sleep" else Seal.state(v,id).is_empty(),"actual state expired after exact individual opportunities")
		# One source initial draw + one native resistance draw, no duplicated
		# medicine or alternate control probability. Isolate this source
		# application to compare RNG exactly, independently of initiative.
		sh.start(profiles[3],24);u=sh.units.hero1;v=sh.units.enemy2;sk=sh._school_rows[id]
		var field="core_"+str(sk.kind)+"_resist";v[field]=100
		var mirror=RandomNumberGenerator.new();mirror.state=sh.rng.state;mirror.randf();mirror.randf()
		var checked=[]
		if id=="300026":Sleep.apply_sleep(sh,checked,u,sk,v.id,[v.id],id)
		else:Seal.cast(sh,checked,u,id,v.id,[v.id],sk)
		if not ck(checked.size()==1 and checked[0].kind=="resist" and checked[0].skill==id and sh.rng.state==mirror.state and (int(v.get("shura_sleep",0))==0 if id=="300026" else Seal.state(v,id).is_empty()),"shared exact post-hit core single check 100%, no fake control"):finish();return
		v.erase(field)
		checked=[]
		if id=="300026":Sleep.apply_sleep(sh,checked,u,sk,v.id,[v.id],id)
		else:Seal.cast(sh,checked,u,id,v.id,[v.id],sk)
		var cleaned=R.cleanse(v,false)
		ck(id in cleaned and (int(v.get("shura_sleep",0))==0 if id=="300026" else Seal.state(v,id).is_empty()),"actual cleanse removes correct new source family")
	# Two source spell forms share one family, not two skips or two escape RNG.
	sh.start(profiles[3],29);u=sh.units.hero1;v=sh.units.enemy2
	var e=[]
	Seal.cast(sh,e,u,"300076",v.id,[v.id],sh._school_rows["300076"])
	var old=sh._school_rows["300027"].duplicate(true);old.monster_pct=100
	Seal.cast(sh,e,u,"300027",v.id,[v.id],old)
	ck(Seal.family_id(v,"stone")=="300027" and Seal.state(v,"300076").is_empty() and Seal.state(v,"300027").turns==2,"same true stone family refresh replaces latest; no dual durations")
	var newer=sh._school_rows["300076"].duplicate(true);newer.refresh=false
	Seal.cast(sh,e,u,"300076",v.id,[v.id],newer)
	ck(Seal.family_id(v,"stone")=="300027" and e[-1].active_skill=="300027" and not e[-1].refreshed,"refresh disabled retains actual old body/source")
	Sleep.apply_sleep(sh,e,u,sh._school_rows["300026"],v.id,[v.id],"300026")
	var prev=sh._school_rows["300526"].duplicate(true);prev.monster_pct=100
	Sleep.apply_sleep(sh,e,u,prev,v.id,[v.id],"300526")
	ck(Sleep.sleep_id(v)=="300526" and v.shura_sleep==2 and not v.has("shura_sleep_id"),"one shared sleep field, original new successful cast replaces prior")
	# Distinct hard state and confusion can coexist, their actual separate
	# countdowns age once, hard state suppresses forced attack that turn.
	Seal.cast(sh,e,u,"300075",v.id,[v.id],sh._school_rows["300075"])
	Seal.state(v,"300027").escape_pct=0;Seal.state(v,"300075").escape_pct=0
	var active=Seal.advance_control(sh,[],v)
	ck(Seal.active_id(active,"stone")=="300027" and Seal.active_id(active,"confusion")=="300075","different families remain independent")
	Seal.clear(v);ck(v.get(Seal.KEY,{}).is_empty(),"actual control defeat clears both groups")
	Sleep.apply_sleep(sh,e,u,sh._school_rows["300026"],v.id,[v.id],"300026");Seal.clear(v)
	ck(not v.has("shura_sleep_id") and int(v.get("shura_sleep",0))==0,"new sleep clears on actual defeat before same-body revive")
	# Two actual source spells interact in an isolated cross-school fixture.
	# The existing ordinary formal party includes one taught main character;
	# this is not claimed as a naturally obtainable two-school party.
	var zen=Sim.new().setup(b)
	for id in Extra.COURSE_IDS[4]:
		var src_control="300026" if id=="400306" else "300076"
		for cond in [false,true]:
			zen.start(profiles[4],37);zen.order=["hero1","hero2","enemy1","enemy2","pet1"];focus(zen,"hero1")
			var z=zen.units.hero1;var foe=zen.units.enemy2;var sk=zen._skill(id);var hp=foe.hp;var mp=z.mp
			var state_events=[]
			if cond:
				var real=sh._school_rows[src_control].duplicate(true)
				if src_control=="300026":
					real.sleep_wake_on_damage=true;Sleep.apply_sleep(zen,state_events,sh.units.hero1,real,foe.id,[foe.id],src_control)
				else:Seal.cast(zen,state_events,sh.units.hero1,src_control,foe.id,[foe.id],real)
				ck(state_events.size()==1 and Extra.condition_met(foe,sk.condition),"condition from real actual independently verified source skill cast, not hand-set fake status")
			var saved=zen.rng.state;var raw=zen._damage(z,foe,1.);zen.rng.state=saved
			var expected=mini(hp,maxi(1,roundi(raw*(1.25 if cond else 1.10))))
			var hit=zen.act(id,foe.id);var ev=hit.events.filter(func(x):return x.kind=="damage" and x.skill==id)
			if not ck(hit.ok and z.mp==mp-sk.cost and hp-foe.hp==expected and ev.size()==1 and ev[0].amount==expected and ev[0].condition_met==cond and ev[0].bonus_pct==(15 if cond else 0) and ev[0].effective_damage_pct==(125. if cond else 110.),"one actual damage conditional "+id+"/"+str(cond)):finish();return
			if cond and src_control=="300026":ck(int(foe.get("shura_sleep",0))==0 and hit.events.any(func(z_):return z_.skill=="300026" and z_.get("reason")=="受伤惊醒"),"bonus uses pre-hit actual sleep before configured wake")
			evidence[id+":"+str(cond)]={"raw":raw,"actual":expected,"state_cast":state_events,"event":ev[0]}
	# A legitimate miss must not produce a fake conditional damage receipt.
	zen.start(profiles[4],43);focus(zen,"hero1");var z=zen.units.hero1;var foe=zen.units.enemy2
	Sleep.apply_sleep(zen,[],sh.units.hero1,sh._school_rows["300026"],foe.id,[foe.id],"300026")
	Accuracy.set_status(foe,"200011",{"scope":"dodge_pct","turns":2,"percent":20,"rank":1,"scale":5.,"hit_scope":"all_direct"},true)
	var hp=foe.hp;var failed_=zen.act("400306",foe.id)
	ck(failed_.ok and foe.hp==hp and failed_.events.any(func(x):return x.kind=="evade" and x.incoming_skill=="400306") and not failed_.events.any(func(x):return x.kind=="damage" and x.skill=="400306"),"real evaded conditional hit never fake-adds damage")
	# New explicit physical interpretation affects only these two IDs.
	zen.start(profiles[4],54);z=zen.units.hero1;foe=zen.units.enemy2
	foe.core_evade=37;foe.core_evade_scope="physical"
	ck(z.conditional_physical and Accuracy.chance_terms(z,foe,"400306").chance==37 and Accuracy.chance_terms(z,foe,"400304").chance==37,"actual default new physical strikes enter one existing native physical scope")
	z.conditional_physical=false
	ck(Accuracy.chance_terms(z,foe,"400306").chance==0 and Accuracy.chance_terms(z,foe,"400304").chance==0 and Accuracy.chance_terms(z,foe,"attack").chance==37,"nonphysical variant affects only two new typed skills, old attacks unchanged")
	foe.school_support_status={"300067":{"turns":2,"percent":10,"scope":"physical"}}
	ck(Extra.Support.incoming(foe,"400304",100,true)==110 and Extra.Support.incoming(foe,"400304",100,false)==100 and Extra.Support.incoming(foe,"attack",100,false)==110,"same local type also controls physical vulnerability, no old range change")
	if medicine:
		# Real QA's exact trusted source module, not a duplicated probability
		# model. Use a controlled pet record with actual recognized item and
		# a real present person's own starter UID; QA validates its ledger.
		if not ck(Bridge.available("stone") and Bridge.available("confusion") and Bridge.available("sleep"),"actual QA shared resistance methods found"):finish();return
		var D=load(Bridge.DRAUGHT);sh.start(profiles[3],60);u=sh.units.enemy1;v=sh.units.pet1
		for group in ["sleep","stone","confusion"]:
			var item="1100060" if group=="sleep" else "1100055" if group=="stone" else "1100050"
			var key=D.unit_key(group);var field="core_"+group+"_resist"
			v[key]={"item":item,"points":3,"pct":3,"started":sh.round_no,"expires":sh.round_no+11,"roster":v.source_pet_id,"uid":str(v.get("assist_uid",""))}
			v[field]=97
			if not ck(D.bonus_pct(v,sh.round_no,group)==3,"actual QA method recognizes exact owned active pet "+group):finish();return
			var r=[];var rng=RandomNumberGenerator.new();rng.state=sh.rng.state;rng.randf()
			var id="300026" if group=="sleep" else "300076" if group=="stone" else "300075"
			if not ck(Bridge.resists(sh,r,u,v,id,group) and sh.rng.state==rng.state and r.size()==1 and r[0].skill==id and r[0].get(group+"_draught_pct")==3 and r[0].get(group+"_resist_pct")==100,"actual combined 97%+3% uses QA one roll with exact source event"):finish();return
			v.erase(key);v.erase(field)
	# Explicit source-conflict alternatives, preserving all raw values.
	var f=FileAccess.open(Extra.LOCAL,FileAccess.WRITE);f.store_string('{"sleep_duration_mode":"guide_text","stone_mana_mode":"guide_text","bonus_mode":"after_base","damage_classification":"nonphysical"}');f.close()
	b=Book.new();b.setup();b.load_school_training(src)
	var model=b.combat_school_advanced[3]
	ck(model.rows["300026"].turns==3 and model.rows["300026"].source_turns==2 and model.rows["300026"].guide_turns==3 and model.rows["300076"].cost==51 and model.rows["300076"].source_mp==44 and model.rows["300076"].guide_mp==51,"explicit text alternative retains actual raw two values")
	var sk_=b.combat_school_advanced[4].rows["400306"]
	ck(sk_.bonus_mode=="after_base" and not sk_.conditional_physical,"explicit local alternate 110%×1.15 and nonphysical source interpretation")
	zen=Sim.new().setup(b);zen.start(profiles[4],62);focus(zen,"hero1");z=zen.units.hero1;foe=zen.units.enemy2
	Sleep.apply_sleep(zen,[],sh.units.hero1,model.rows["300026"],foe.id,[foe.id],"300026")
	var alternate=zen.act("400306",foe.id)
	ck(not z.conditional_physical and alternate.ok and alternate.events.any(func(x):return x.kind=="damage" and x.skill=="400306" and is_equal_approx(x.effective_damage_pct,126.5) and x.condition_met),"actual alternate loaded via real role model applies 126.5% to genuine sleep")
	f=FileAccess.open(Extra.LOCAL,FileAccess.WRITE);f.store_string('{"stone_mana_mode":"invalid"}');f.close()
	ck(Extra.settings().is_empty(),"invalid source conflict config rejects")
	finish()
