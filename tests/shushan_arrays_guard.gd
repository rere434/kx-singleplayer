extends SceneTree
const School=preload("res://game/martial_school.gd")
const Arrays=preload("res://game/school_shushan_arrays.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Office=preload("res://game/pet_offices.gd")
const Accuracy=preload("res://game/school_accuracy.gd")
var passed=0;var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	if v:passed+=1
	else:errors.append(s);printerr("SHUSHAN_ARRAY_FAIL ",s)
	return v
func end():
	print("SHUSHAN_ARRAYS_GUARD ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var source="";var profile_path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):source=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):profile_path=arg.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(profile_path);var orig=JSON.parse_string(bytes.get_string_from_utf8())
	if not ck(orig is Dictionary and orig.profile.created_role.school_id==1,"real old learned source archive only for controlled template"):end();return
	var book=Book.new();book.setup()
	if not ck(book.load_school_training(source).ok,"original school sources loaded"):end();return
	var m=book.combat_school_advanced[1]
	if not ck(Arrays.IDS.all(func(i):return m.array_ranks.limit.get(i,0)==12),"four original full ranks"):print("ARRAY_GAPS ",m.array_ranks.gap);end();return
	var birth=Birth.new();birth.open(source)
	book.attach_egg_source(source,birth)
	if not ck(book.pet_offices.admitted.get("111",{}).has("402700") and not book.pet_offices.admitted["111"].has("201600"),"real original officer 111 uniquely Snow Ape"):print("OFFICE ",book.pet_offices.issue);end();return
	var source_off=book.pet_offices.rows["111"]["402700"]
	ck(source_off.size()==101 and source_off[12]==[0,60] and source_off[20]==[1,100] and source_off[70]==[4,350],"101 independent exact real source officer rows")
	var p=orig.profile.duplicate(true)
	# Only the detached guard fixture sets learning/office/stars. Actual purchases
	# and legitimate acquired qualification are separately tested by host.
	for id in Arrays.IDS:p.martial_lessons.known[id]=12
	for id in Arrays.IDS:
		var q=Arrays.FACT[id]
		for rank_ in range(1,13):
			var r=m.rank_row(id,rank_)
			if not ck(r.rank==rank_ and r.cost==q.mp[rank_-1] and r.level==q.lv[rank_-1] and r.stars_required==q.stars and r.percent==rank_+1 and r.source_status_turns==0 and r.route_proof.actions.uIntoneAction=="901" and r.route_proof.groups.size()==1 and r.route_proof.groups[0].name=="lineupchange" and r.battle_array_groups.size()==3,"real original grade "+id+":"+str(rank_)):end();return
		ck(m.rank_row(id,13).is_empty(),"no extra rank")
		var s=Sim.new().setup(book);s.start(p,72)
		var u=s.units.hero1;s.actor="hero1";s.pos=s.order.find("hero1");var sk=s._skill(id)
		if not ck(sk.rank==12 and s.targets(id).is_empty(),"controlled learned owner without appointment blocked"):end();return
		u.local_pet_office={"parts":[{"role":"111","type":"402700","uid":"controlled-only","key":"fixture","stars":q.stars-1,"formation_break_resist_bp":0}]}
		ck(s.targets(id).is_empty(),"controlled one star below source gate")
		u.local_pet_office.parts[0].stars=q.stars
		ck(not Arrays.office(u).is_empty(),"controlled qualifying officer exactly at threshold")
		var before=s.snapshot();var mp=int(u.mp)
		# Controlled mana sufficient only inside detached object.
		u.mp=maxi(mp,int(sk.cost)+1)
		mp=int(u.mp);var legal=s.targets(id);var old_spd={}
		for uid in legal:old_spd[uid]=s.units[uid].spd
		var z=s.act(id,"hero1")
		var cast=z.get("events",[]).filter(func(x):return x.kind=="cast" and x.skill==id)
		var buffs=z.get("events",[]).filter(func(x):return x.kind=="buff" and x.skill==id)
		if not ck(z.ok and cast.size()==1 and buffs.size()==legal.size() and cast[0].mp_before-cast[0].mp_after==sk.cost and cast[0].office_stars==q.stars and cast[0].target_count==legal.size(),"controlled real sim application exact fee/all eligible"):end();return
		for b in buffs:
			var v=s.units[b.target]
			var a=Arrays.active(v)
			var front=b.target in ["hero1","pet1"]
			var speed=-int(sk.speed_magnitude) if id in ["100705","100706"] else int(sk.percent) if id=="100740" or front else 0
			var out=int(sk.percent) if id in ["100705","100706"] else 0
			var incoming=int(sk.percent) if id=="100740" else -int(sk.percent) if id=="100741" and not front else 0
			ck(not a.is_empty() and a.rank==12 and a.serial==cast[0].formation_serial and a.out_pct==out and a.in_pct==incoming and a.speed_pct==speed and b.before_speed==old_spd[b.target] and b.after_speed==v.spd and b.target_body==v.source_appearance and v.formation==sk.turns,"controlled exact scope, rank, unchanged HP, speed receipt per actual occupied seat")
			var incoming_test=Arrays.direct({"side":"enemy"},v,1000)
			var outgoing_test=Arrays.direct(v,{"side":"enemy"},1000)
			ck((incoming_test.is_empty() if incoming==0 else int(incoming_test.after)==1000+10*incoming) and (outgoing_test.is_empty() if out==0 else int(outgoing_test.after)==1000+10*out) and Arrays.direct(v,{"side":"ally"},1000).is_empty(),"direct one-batch percentage, never friendly/HP costs/periodic")
			var original_turns=v.formation
			Arrays.age(v,cast[0].formation_serial)
			ck(v.formation==original_turns,"fresh self sequence never aged immediately")
			for _n in range(original_turns):Arrays.age(v)
			ck(v.spd==old_spd[b.target] and v.formation==0 and not v.has(Arrays.STATE),"controlled exact per-recipient duration plus lossless cleanup")
		ck(not z.events.any(func(x):return x.kind=="damage" and x.skill==id),"no invented damage or 320 contacts")
	# Red-lotus source says first round against monsters. A detached explicit
	# initiative fixture proves no rewind and no duplicate acting seats.
	var s=Sim.new().setup(book);s.start(p,72)
	s.order=["hero1","enemy1","pet1","enemy2","hero2"];s.pos=0;s.round_no=1
	for k in ["enemy1","enemy2"]:s.units[k].original_monster_target=true
	var red=m.rank_row("100706",12)
	ck(Arrays.first_order(s,s.units.hero1,red)==["pet1","hero2","enemy1","enemy2"] and s.order==["hero1","pet1","hero2","enemy1","enemy2"],"controlled genuine source-monster gate remaining order only")
	s.order=["hero1","enemy1","pet1","enemy2","hero2"];s.pos=1
	ck(Arrays.first_order(s,s.units.hero1,red)==["pet1","hero2","enemy2"] and s.order.slice(0,2)==["hero1","enemy1"],"controlled already acted enemy never replayed")
	s.order=["hero1","enemy1","pet1","enemy2","hero2"];s.pos=0;s.units.enemy2.original_monster_target=false
	ck(Arrays.first_order(s,s.units.hero1,red).is_empty() and s.order[1]=="enemy1","controlled not falsely original monster, no initiative")
	s.units.enemy2.original_monster_target=true;s.round_no=2
	ck(Arrays.first_order(s,s.units.hero1,red).is_empty(),"controlled no first strike beyond round one")
	# Direct check actual original-versus-config source gating, fresh source
	# invalidates old ready model even if learned data is read intact.
	var f=FileAccess.open(Arrays.OVER,FileAccess.WRITE);f.store_string('{"turns":2}');f.close()
	ck(m.rank_row("100705",12).is_empty() and m.read(p).ok,"stale exact grade unavailable, prior save preserved")
	ck(FileAccess.get_file_as_bytes(profile_path)==bytes,"source archive untouched")
	end()
