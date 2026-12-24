extends SceneTree
const P=preload("res://game/school_penglai_immortal_compound.gd")
const GP=preload("res://game/god_power.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
const Dual=preload("res://game/school_combat_dual_attributes.gd")
const Recovery=preload("res://game/school_recovery.gd")
const Support=preload("res://game/school_support.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
var ok_count=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:ok_count+=1
	else:errors.append(s);printerr("PENGLAI_COMPOUND_FAIL ",s)
	return v
func finish():
	print("PENGLAI_COMPOUND_GUARD ",JSON.stringify({"passed":ok_count,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(cfg:Dictionary):
	var f=FileAccess.open(P.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(cfg));f.close()
func basic_layers():
	var u={"hp":1000,"max_hp":1000,"mp":500,"max_mp":500,"atk":200,"def":100,"spd":100}
	var pos={"scope":"attack_defense_pct","percent":25,"turns":3,"rank":12,"rounding":"nearest"}
	var neg={"scope":"attack_defense_pct","percent":-25,"turns":3,"rank":12,"rounding":"nearest"}
	ck(Dual.set_status(u,pos,true,Dual.POS).ok and u.atk==250 and u.def==125,"positive both numeric stats")
	ck(Dual.set_status(u,neg,true,Dual.ID).ok and u.atk==200 and u.def==100,"separate opposite layer cancel, not multiplication")
	ck("300102" in Recovery.cleanse(u,true) and u.atk==250 and u.def==125 and not Dual.state(u,Dual.POS).is_empty(),"cleanse negative only preserves actual buff")
	Support.age(u);Dual.age(u);ck(Dual.state(u,Dual.POS).turns==2,"once by recipient")
	Support.age(u);Dual.age(u);Support.age(u);Dual.age(u)
	ck(u.atk==200 and u.def==100 and Dual.state(u,Dual.POS).is_empty(),"expiry restores base")
	var a={"scope":"accuracy_evasion_pct","percent":55,"turns":3,"rank":12,"scale":1.0,"hit_scope":"all_direct"}
	ck(Accuracy.set_status(u,Accuracy.DUAL_POS,a,true).ok and Accuracy.chance_terms(u,{},"attack").accuracy==55. and Accuracy.chance_terms({},u,"attack").dodge==55.,"two positive direct hit terms")
	var b=a.duplicate();b.percent=-55
	ck(Accuracy.set_status(u,Accuracy.DUAL,b,true).ok and Accuracy.chance_terms(u,{},"attack").accuracy==0. and Accuracy.chance_terms({},u,"attack").dodge==0.,"same strength positive/negative cancel")
	ck("300101" in Recovery.cleanse(u,true) and Accuracy.chance_terms(u,{},"attack").accuracy==55.,"cleanse negative doesn't erase positive accuracy")
	ck(GP.reconcile({GP.GP_HIGH_KEY:1,"200114":1},1500,2) and not GP.reconcile({GP.GP_HIGH_KEY:1},500,1) and not GP.reconcile({GP.GP_HIGH_KEY:1,"200113":1},1500,2),"exact 1000GP variant distinct from same spell 500, old mixed accounting")
func run():
	var src="";var actual=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):actual=arg.trim_prefix("--profile=")
	basic_layers()
	var old=FileAccess.get_file_as_bytes(actual);var data=JSON.parse_string(old.get_string_from_utf8())
	if not ck(data is Dictionary and data.profile is Dictionary,"genuine same-school source save"):finish();return
	var p=data.profile;var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok,"actual original course source"):finish();return
	var m=b.school_training
	# Locate actual Penglai course model, without guessing its source.
	if not m.has_method("rank_row"):
		ck(false,"actual Penglai rank model");finish();return
	for mode in ["actual_5670","historical_guide"]:
		put({"source_mode":mode,"gate_mode":"first_ascension_local"})
		m.load_source(src)
		for id in P.IDS:
			var q=P.FACT[id]
			for n in range(1,13):
				var r=m.rank_row(id,n)
				if not ck(r.get("rank")==n,"exact original "+id+":"+str(n)+":"+mode):print("SOURCE_GAPS ",m.compound.gap," LIMITS ",m.compound.limit);finish();return
				var guided=mode=="historical_guide";var mp=int(q.first_mp) if n==1 and not guided else int(q.base_mp);var gp_cost=int(q.first_gp) if n==1 and not guided else 500
				var pct=[22,24,25][n-10] if guided and id=="200114" and n>=10 else int(q.pct[n-1]);var count=4 if guided and n==7 else int(P.TARGET[n-1])
				ck(r.cost==mp and r.gp_cost==gp_cost and r.targets==count and r.percent==pct and r.turns==3 and r.source_mode==mode and r.source_needgod==6 and r.source_original_god_rank==16 and r.source_contribution==(180 if n==1 else 0) and GP.binds(id,r),"version and native cost/proof")
				ck(r.status_group=="NULL" and r.tick_group=="NULL" and r.route_proof.groups.is_empty() and r.route_proof.actions.uIntoneAction=="902" and r.route_proof.actions.uAtkAction=="612","native zero visual groups and true animation order")
			ck(m.rank_row(id,89).is_empty() and m.rank_row(id,13).is_empty(),"raw extra and unsupported tier unavailable")
			for n in [1,12]:
				var row=m.rank_row(id,n);var s=Sim.new().setup(b);s.start(p,146);s._school_rows[id]=row
				if not ck(s.enable_god_power(p,src),"genuine prior owner detached controlled action"):finish();return
				var u=s.units.hero1;s.actor="hero1";s.pos=s.order.find("hero1");u.mp=2000;u.max_mp=2000
				# Six actual-position dictionary fixtures, not persisted battle.
				for i in range(3,6):
					var v=s.units.pet1.duplicate(true);v.id="pet"+str(i);s.units[v.id]=v
				var legal=s.targets(id);var old_gp=int(u.god_power)
				if not ck(legal.size()==6 and old_gp>=row.gp_cost and not s.act(id,"enemy1").ok,"controlled real owner and wrong side rejected"):finish();return
				var r=s.act(id,"hero1");var cast=r.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var got=r.get("events",[]).filter(func(e):return e.kind=="buff" and e.skill==id)
				if not ck(r.ok and cast.size()==1 and cast[0].gp_before==old_gp and cast[0].gp_after==old_gp-row.gp_cost and cast[0].source_mode==mode and got.size()==row.targets and got.all(func(e):return e.compound_stats==row.compound_stats and e.source_mode==mode and e.rank==n and e.target_body==s.units[e.target].source_appearance and e.source_status_group=="NULL"),"actual controlled once-applied versioned buffs, exact GP"):finish();return
				ck(int(u.mp)==2000-row.cost and Support.state(u,id).turns==3 and not r.events.any(func(e):return e.kind in ["damage","defeat"] and e.skill==id),"fresh own 3 turns, exact MP and no direct hurting")
				ck(GP.reconcile(s.god_context.spells,row.gp_cost,1),"variant actual accounting")
	put({"source_mode":"strict"})
	ck(P.IDS.all(func(id):return m.rank_row(id,1).is_empty()),"stale version immediate lock")
	m.load_source(src)
	var sample=p.duplicate(true);sample[m.store_key()].known["200113"]=12
	ck(m.read(sample).ok and m.current_row(sample,"200113").is_empty() and P.IDS.all(func(id):return m.rank_limit(id)==0),"strict conflict blocks all learned gameplay but retains saved course")
	put({});m.load_source(src)
	ck(P.IDS.all(func(id):return m.rank_row(id,12).required_god_rank==16) and P.eligible(p,src,m.rank_row("200113",12)).is_empty(),"default real original grade16 gate against actual grade11")
	ck(FileAccess.get_file_as_bytes(actual)==old,"genuine input unchanged")
	finish()
