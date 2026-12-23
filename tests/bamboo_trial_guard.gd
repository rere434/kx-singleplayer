extends SceneTree
const Trial=preload("res://quests/bamboo_trial/trial.gd")
const Role=preload("res://game/role_creation.gd")
const Book=preload("res://rules/rule_book.gd")
const Growth=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
var checks=0
var failures=[]
func ck(value:bool,note:String):
	checks+=1
	if not value:failures.append(note);printerr("TRIAL_GUARD_FAIL ",note)
func _initialize():call_deferred("run")
func run():
	var home=OS.get_environment("HOME")
	if not home.get_file().begins_with("kx-bamboo-guard-") or not ProjectSettings.globalize_path("user://").begins_with(home+"/"):quit(2);return
	var source=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
	var defaults=JSON.parse_string(FileAccess.get_file_as_string("res://rules/bamboo_trial.json"))
	ck(Trial.valid_policy(defaults).ok,"shipped policy")
	for patch in [
		{"min_wins":0},{"min_wins":true},{"min_wins":1.5},
		{"rewards":{"first_silver":-1}},{"rewards":{"first_xp":2001}},{"rewards":{"item":"anything"}},
		{"stages":{"grove":{"wood_guard_percent":81}}},{"stages":{"grove":{"percent":74}}},
		{"stages":{"grove":{"enemy1":{"hp":50001}}}},{"stages":{"outpost":{"enemy2":{"spd":0}}}},
		{"stages":{"grove":{"enemy1":{"type":"200110"}}}},{"stages":{"other":{"percent":100}}},
		{"schema":"kx.local-bamboo-trial/2"}
	]:ck(not Trial.valid_policy(defaults,patch).ok,"reject illegal local override "+str(patch))
	var override={"min_wins":5,"rewards":{"first_silver":75,"first_xp":10},"stages":{"grove":{"percent":120,"wood_guard_percent":40,"enemy1":{"hp":3000}}}}
	var custom=Trial.valid_policy(defaults,override)
	ck(custom.ok and custom.values.rewards.first_silver==75 and custom.values.stages.grove.enemy2==defaults.stages.grove.enemy2 and custom.values.stages.grove.enemy1.atk==defaults.stages.grove.enemy1.atk,"deep override preserves unspecified fields")
	for invalid in [
		{"version":2,"receipts":[]},{"version":1,"receipts":["bad"]},{"version":1,"receipts":[Trial.PREFIX+"2/1-1-1"]},
		{"version":1,"receipts":[Trial.PREFIX+"1/forged"]},{"version":1,"receipts":[Trial.PREFIX+"1/1-1-1",Trial.PREFIX+"1/1-1-1"]},
		{"version":1,"receipts":[],"extra":true}
	]:ck(not Trial.ledger({"claimed":[],Trial.KEY:invalid}).ok,"reject malformed receipt")
	ck(Trial.ledger({}).stage==0,"old missing field remains pristine")
	ck(Trial.ledger({"claimed":[],Trial.KEY:{"version":1,"receipts":[Trial.PREFIX+"1/1798047802811543-60822677--9223371319561674528"]}}).get("stage")==1,"actual Godot negative ObjectID ticket accepted")
	ck(Trial.same_data({"x":[2,1]},{"x":[2.0,1.]}) and not Trial.same_data({"x":[true]},{"x":[1]}),"exact JSON numeric normalization, not bool")
	var b=Book.new();b.setup();b.load_accessories(source);b.load_school_training(source);b.load_native_traits(source)
	var gp=Growth.new().setup(b);gp.load_birth_source(source,"")
	var rc=Role.new();rc.load_local(source)
	var p=rc.candidate(gp,6,1,"机械验收").get("profile",{})
	if p.is_empty():ck(false,"source role fixture");quit(1);return
	ck(not Trial.guide_state(p).eligible and not p.has(Trial.KEY),"new character guide read-only")
	# Explicit fixture for mechanical gate only, not ordinary gameplay or a saved reward.
	p[Trial.KEY]={"version":1,"receipts":[Trial.PREFIX+"1/123-456-789"]};p.claimed=["fixture-1","fixture-2","fixture-3"];p.wins=3
	ck(Trial.guide_state(p,custom.values).stage==1 and Trial.guide_state(p,custom.values).eligible,"completed first-stage survives raised threshold")
	var plan=Trial.new()
	ck(not plan.prepare("").ok and not plan.status(p).ready,"no assets fails closed")
	var out=FileAccess.open("user://bamboo_trial.local.json",FileAccess.WRITE);out.store_string(JSON.stringify(override));out.close()
	if not ck_prepare(plan,source,custom.values):quit(1);return
	var w={"map":"bamboo","external":true,"source":source,"tour":false,"engaged":false,"steps_left":0,"cell":[23,25]}
	var remote=w.duplicate(true);remote.steps_left=1
	ck(not plan.begin(b,p,remote,8).ok,"moving actor cannot start")
	var bad=w.duplicate(true);bad.tour=true
	ck(not plan.begin(b,p,bad,8).ok,"terrain tour cannot start")
	var r=plan.begin(b,p,w,8)
	if not r.ok:ck(false,"configured actual model encounter "+str(r));quit(1);return
	var sim=r.sim
	ck(sim.units.enemy1.max_hp==3600 and sim.units.enemy1.name=="BOSS树妖" and sim.local_boss_armor_pct==40 and sim.wood_guard_active(),"configured HP 3000×120%=3600 and 40% armor")
	var target=sim.units.enemy1;var ally=sim.units.hero1;var e=[];var initial=target.hp
	sim._apply(e,ally,target,"attack",100)
	ck(initial-target.hp==60 and e.any(func(x):return x.kind=="local_wood_guard" and x.amount==40),"100 direct damage reduced to60, exact prevented amount")
	# Isolated status probe, not an actual win or economic receipt.
	sim.units.enemy2.hp=0
	var after=target.hp;e.clear();sim._apply(e,ally,target,"attack",100)
	ck(after-target.hp==100 and not sim.wood_guard_active() and not e.any(func(x):return x.kind=="local_wood_guard"),"guard defeated, same hit loses zero damage")
	ck(not plan.settle(p,sim,func(_candidate):return {"ok":true}).ok,"not a true win")
	var ordinary=Sim.new().setup(b);ordinary.start(p,7)
	ck(not ordinary.wood_guard_active() and ordinary.local_boss_armor_pct==0,"ordinary battle unchanged")
	plan.cancel();var signature=plan.source_sig["ini/monstertype.ini"];plan.source_sig["ini/monstertype.ini"]="fixture wrong hash"
	ck(not plan.begin(b,p,w,9).ok,"changed source fingerprint rejects launch")
	plan.source_sig["ini/monstertype.ini"]=signature
	out=FileAccess.open("user://bamboo_trial.local.json",FileAccess.WRITE);out.store_string(JSON.stringify({"min_wins":4}));out.close()
	ck(not plan.begin(b,p,w,9).ok,"stale configuration preview cannot launch")
	print("BAMBOO_TRIAL_GUARD ",JSON.stringify({"checks":checks,"errors":failures,"direct_with_armor":60,"direct_without_armor":100}))
	quit(0 if failures.is_empty() else 1)
func ck_prepare(plan,source,values)->bool:
	var r=plan.prepare(source);var passed=r.ok and Trial.same_data(plan.policy,values)
	ck(passed,"actual local policy and exact four original source rows: "+str(r));return passed
