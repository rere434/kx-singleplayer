extends SceneTree
const Source=preload("res://game/school_immortal_arrays.gd")
const Arrays=preload("res://game/school_shushan_arrays.gd")
const GP=preload("res://game/god_power.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var passed=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passed+=1
	else:errors.append(s);printerr("IMMORTAL_ARRAY_FAIL ",s)
	return v
func end():
	print("IMMORTAL_ARRAYS_GUARD ",JSON.stringify({"passed":passed,"errors":errors,"scope":"actual source and read-only genuine M72 archive; detached controlled qualification/GP and state tests, not paid player history"}));quit(0 if errors.is_empty() else 1)
func put(d:Dictionary):
	var h=FileAccess.open(Source.OVER,FileAccess.WRITE);h.store_string(JSON.stringify(d));h.close()
func run():
	var src="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var raw=FileAccess.get_file_as_bytes(path);var old=JSON.parse_string(raw.get_string_from_utf8())
	if not ck(old is Dictionary and old.profile.created_role.school_id==1 and old.profile.martial_lessons.known.get("100705")==12,"genuine earlier Shushan qualification source read only"):end();return
	var p=old.profile;var book=Book.new();book.setup()
	if not ck(book.load_school_training(src).ok,"actual six-school source load"):end();return
	var m=book.combat_school_advanced[1]
	if not ck(Source.IDS.all(func(i):return m.immortal_arrays.limit.get(i,0)==(0 if i=="100023" else 12)) and m.rank_row("100023",1).is_empty(),"default strict 36 true rows, only Lingxiao conflict locked"):print("GAPS ",m.immortal_arrays.gap);end();return
	if not ck(Arrays.IDS.all(func(i):return m.array_ranks.limit.get(i,0)==12),"all original ordinary array48 remain available"):end();return
	for mode in ["actual_5670","historical_guide"]:
		put({"lingxiao_mode":mode})
		ck(m.rank_row("100022",1).is_empty(),"old cached new source policy invalidated; no silent fallback")
		m.load_source(src)
		if not ck(Source.IDS.all(func(i):return m.immortal_arrays.limit.get(i,0)==12),"all source48 under explicit "+mode):print("GAPS ",m.immortal_arrays.gap);end();return
		for id in Source.IDS:
			var q=Source.FACT[id]
			for n in range(1,13):
				var row=m.rank_row(id,n)
				if not ck(Source.row_valid(id,row) and GP.binds(id,row) and row.level==130 and row.rank==n and row.required_god_rank==(19 if id=="100023" and mode=="historical_guide" else 10+q.need) and row.source_contribution==(180 if n==1 else 0) and row.route_proof.actions.uIntoneAction=="902" and row.route_proof.actions.uAtkAction=="0" and row.route_proof.groups.is_empty() and row.route_proof.sounds.is_empty() and row.battle_array_groups==Source.groups_for(id,n),"actual original "+id+":"+str(n)+":"+mode):end();return
			ck(m.rank_row(id,92).is_empty() and m.rank_row(id,13).is_empty(),"raw extra/non-tree rank excluded")
			ck(Source.eligible(p,src,m.rank_row(id,1)).is_empty(),"actual M72 non-ascended character not granted GP course")
	var birth=Birth.new();birth.open(src);book.attach_egg_source(src,birth)
	for id in Source.IDS:
		var sk=m.rank_row(id,12);var sim=Sim.new().setup(book);sim.start(p,72)
		var u=sim.units.hero1;sim.actor="hero1";sim.order.erase("hero1");sim.order.push_front("hero1");sim.pos=0
		# Controlled qualification only in detached battle object, no player save,
		# no assertions of actual ascent, earnings or tuition on these counters.
		sim._school_rows[id]=sk.duplicate(true);u.skills.append(id)
		u.god_rank=19;u.max_god_power=1948;u.god_power=1000;u.mp=2000;u.max_mp=2000
		sim.god_context={"auth":{"owner":{"school":1},"rank":19,"cap":1948,"policy":{"recovery_per_action":0}},"ticket":sim.battle_id,"spend":0,"spells":{},"actions":0,"gain":0}
		u.local_pet_office={}
		var q=Source.FACT[id]
		if q.office:
			ck(sim.targets(id).is_empty(),"detached no real-identity office refused")
			u.local_pet_office={"parts":[{"role":"111","type":"402700","uid":"controlled-only","key":"fixture","stars":q.stars-1,"formation_break_resist_bp":0}]}
			ck(sim.targets(id).is_empty(),"controlled below exact threshold refused")
			u.local_pet_office.parts[0].stars=q.stars
		else:ck(not sim.targets(id).is_empty(),"gold source has no invented office prerequisite")
		sim.god_context.auth.owner.school=4
		ck(sim.targets(id).is_empty(),"wrong actual school context cannot borrow original learned row")
		sim.god_context.auth.owner.school=1
		var old_gp=int(u.god_power);var old_mp=int(u.mp)
		u.god_power=int(sk.gp_cost)-1
		ck(sim.targets(id).is_empty() and not sim.act(id,"hero1").ok and u.mp==old_mp,"insufficient GP before mana charge")
		u.god_power=old_gp
		var alive=sim.targets(id);var spd={};var hp={}
		for uid in alive:spd[uid]=sim.units[uid].spd;hp[uid]=sim.units[uid].hp
		if not ck("hero1" in alive and not sim.act(id,"enemy1").ok and u.mp==old_mp and u.god_power==old_gp,"wrong target no spend"):end();return
		var z=sim.act(id,"hero1")
		var c=z.get("events",[]).filter(func(e):return e.kind=="cast" and e.skill==id);var b=z.get("events",[]).filter(func(e):return e.kind=="buff" and e.skill==id)
		if not ck(z.ok and c.size()==1 and b.size()==alive.size() and c[0].array_targets==alive and c[0].gp_before-c[0].gp_after==sk.gp_cost and c[0].mp_before-c[0].mp_after==sk.cost and c[0].source_mode==sk.source_mode and c[0].learned_immortal and c[0].office_required==q.office and c[0].office_uid==("controlled-only" if q.office else "") and c[0].office_stars==(q.stars if q.office else 0) and c[0].first_turn_remaining.is_empty(),"detached exact MP/GP and same-body cast to live allies; no unrelated first-turn effect"):end();return
		for e in b:
			var v=sim.units[e.target];var scope=Source.scope(id,12,e.target);var state=Arrays.active(v)
			if not ck(not state.is_empty() and state.serial==c[0].formation_serial and state.rank==12 and state.target_body==v.source_appearance and scope.keys().all(func(k):return e.get(k)==scope[k] and state.get(k)==scope[k]) and e.before_speed==spd[e.target] and v.hp==hp[e.target] and e.source_status_group=="noconfirm074" and e.source_event_group=="NULL","detached exact independent ally layer, actual evidence fields"):end();return
			var out=Arrays.direct(v,{"side":"enemy"},1000);var inc=Arrays.direct({"side":"enemy"},v,1000)
			ck((out.is_empty() if scope.out_pct==0 else out.after==1000+10*scope.out_pct) and (inc.is_empty() if scope.in_pct==0 else inc.after==1000+10*scope.in_pct),"correct direct damage factor once")
			Arrays.age(v,state.serial);ck(v.formation==sk.turns,"fresh cast not aged")
			for i in range(int(sk.turns)):Arrays.age(v)
			ck(Arrays.active(v).is_empty() and v.formation==0 and v.spd==spd[e.target],"exact expiry and restoration")
		ck(not z.events.any(func(e):return e.kind=="damage" and e.skill==id),"original hit marker not damage")
		ck(GP.reconcile({id:1},int(sk.gp_cost),1) and not GP.reconcile({id:2},int(sk.gp_cost),2),"exact GP ledger binds one cast")
	put({"lingxiao_mode":"strict"});m.load_source(src)
	var copy=p.duplicate(true);copy.martial_lessons.known["100023"]=12
	ck(m.read(copy).ok and m.read(copy).known["100023"]==12 and m.current_row(copy,"100023").is_empty() and not m.check(copy,"100023").ok,"strict reapplied retains previous learned rank but never grants")
	ck(FileAccess.get_file_as_bytes(path)==raw,"original save bytes untouched")
	end()
