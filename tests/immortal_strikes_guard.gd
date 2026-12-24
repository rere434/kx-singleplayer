extends SceneTree
const Book=preload("res://rules/rule_book.gd")
const Direct=preload("res://game/school_immortal_strikes.gd")
const GP=preload("res://game/god_power.gd")
const Role=preload("res://game/role_creation.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
const Rise=preload("res://game/ascension_authority.gd")
var count=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,n:String)->bool:
	if v:count+=1
	else:errors.append(n);printerr("IMMORTAL_STRIKES_FAIL ",n)
	return v
func finish():
	print("IMMORTAL_STRIKES_GUARD ",JSON.stringify({"passed":count,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(v:Dictionary):
	var f=FileAccess.open(Direct.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	var src="";var actual=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):actual=a.trim_prefix("--profile=")
	var old_bytes=FileAccess.get_file_as_bytes(actual);var real=JSON.parse_string(old_bytes.get_string_from_utf8()).profile
	var b=Book.new();b.setup()
	if not ck(b.load_school_training(src).ok and GP.authority(real,src).get("rank")==11,"real existing first-ascent profile and native courses"):finish();return
	var role=Role.new();role.load_local(src);var growth=Growth.new().setup(b)
	for id in Direct.IDS:
		var q=Direct.FACT[id];var m=b.combat_school_advanced[q.sid];var p=role.candidate(growth,q.sid,0,"受控原仙术","adventure").profile;p.level=170;p.gold=10000
		# Readonly structural fixtures; no progression or private save alteration.
		for grade in range(1,13):
			var row=m.rank_row(id,grade)
			if not ck(row.get("rank")==grade and row.cost==65 and row.gp_cost==q.gp and row.required_god_rank==q.rank and row.source_needgod==q.need and row.targets==1 and row.hits==1 and row.percent==q.pct[grade-1] and row.source_visual_beats==int(q.beats),"strict original grade "+id+":"+str(grade)):finish();return
			ck(row.route_proof.groups.is_empty() and row.route_proof.sounds.is_empty() and row.route_proof.actions.uAtkAction==q.attack and row.route_proof.actions.uAtkDelay==q.delay and row.route_proof.actions.uHitCount==q.beats,"exact media recipe")
			ck(not m.check(p,id).ok and Direct.eligible(real,src,row).is_empty(),"real rank11 and same-school mortal both locked")
		ck(m.rank_row(id,13).is_empty() and m.rank_row(id,92).is_empty(),"no unlearnable raw92")
		put({"gate_mode":"first_ascension_local"})
		ck(m.rank_row(id,1).is_empty(),"config change immediately rejects stale source")
		m.load_source(src)
		var row=m.rank_row(id,12)
		ck(row.required_god_rank==11 and not Direct.eligible(real,src,row).is_empty() and not m.check(p,id).ok,"opt-in still requires true ascension")
		# Detached controlled simulator. Deliberately insert a source row into the
		# actual earned rank11 user's action model, not a learned/persisted spell.
		var s=Sim.new().setup(b);s.start(real,146)
		s._school_rows[id]=row.duplicate(true)
		if not ck(s.enable_god_power(real,src),"detached real GP owner / controlled school action row"):finish();return
		var u=s.units.hero1;s.actor="hero1";s.pos=s.order.find("hero1")
		u.mp=2000;u.max_mp=2000
		var v=s.units.enemy1;v.hp=20000;v.max_hp=20000
		var target_hp=v.hp;var other=s.units.enemy2.hp;var before_gp=int(u.god_power)
		if not ck(before_gp>=q.gp and s.targets(id).has("enemy1"),"controlled legitimate GP ledger and actual target"):finish();return
		var r=s.act(id,"enemy1")
		if not ck(r.ok and r.events[0].kind=="cast","controlled cast"):finish();return
		var cast=r.events[0]
		var damage=r.events.filter(func(e):return e.kind=="damage" and e.skill==id)
		ck(cast.gp_before==before_gp and cast.gp_after==before_gp-q.gp and cast.gp_cost==q.gp and cast.rank==12 and cast.immortal_direct_targets==["enemy1"] and cast.source_visual_beats==int(q.beats) and cast.source_body==u.source_appearance and cast.target_body==v.source_appearance,"one actual GP spend and scoped source")
		ck(damage.size()==1 and damage[0].rank==12 and damage[0].source_body==u.source_appearance and damage[0].target_body==v.source_appearance and damage[0].amount==target_hp-v.hp and s.units.enemy2.hp==other and damage[0].source_visual_beats==int(q.beats),"one HP event despite original three presentation beats")
		ck(u.mp==2000-65 and s.god_context.spend==q.gp,"one MP and GP charge")
		s.actor="hero1";s.pos=s.order.find("hero1");u.god_power=q.gp-1;var old_mp=u.mp
		ck(not s.act(id,"enemy1").ok and u.mp==old_mp and s.god_context.spend==q.gp,"cannot spend insufficient GP")
		ck(GP.reconcile({id:1},q.gp,1) and not GP.reconcile({id:2},q.gp,2),"actual ledger reconciliation counts exact root")
		put({});m.load_source(src)
		ck(m.rank_row(id,12).required_god_rank==q.rank,"strict mode restore")
	ck(FileAccess.get_file_as_bytes(actual)==old_bytes,"actual source save untouched")
	finish()
