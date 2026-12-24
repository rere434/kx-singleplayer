extends SceneTree
## Real original table rows and prior genuine read-only character. All
## destinations are AUTHORED checker floors. Source media missing rejection
## is tested first; the subsequent independent model-witness fixture explicitly
## tests program logic without pretending to render a native resource.
const S=preload("res://quests/school_park/source.gd")
const R=preload("res://game/school_park_rules.gd")
const State=preload("res://game/school_park_state.gd")
const K=preload("res://quests/school_park/contract.gd")
const W=preload("res://world/kx_world.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Book=preload("res://rules/rule_book.gd")
const E=preload("res://game/school_park_encounter.gd")
const Catch=preload("res://game/school_park_capture.gd")
const J=preload("res://game/pet_journal.gd")
const Cap=preload("res://game/capture_system.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
class AuthoredModelWitness extends "res://quests/school_park/source.gd":
	func check_media(s:int)->bool:
		media={"ready":true,"binding":"AUTHORED QA witness, not actual media".sha256_text(),"look":R.PARK[s][6]}
		return true
	func media_current()->bool:return true
class UIApp extends Node:
	var screen="world"
	var training=false
	var block_save=false
	var profile={}
	var source=""
	var supplement=""
	var world_view
	var notice=""
	var school_park_source
	var launch_count=0
	var request={}
	func _start_school_park(host,q:Dictionary)->bool:
		launch_count+=1;request=q.duplicate(true)
		return host.queued==q and world_view.state().cell==q.cell
	func tell(x:String):notice=x
class UIJournal extends Node:
	var world
	var npc_dispatch
	var multi_hunt
	var cultivation_story
	var school_hearts
	var _track_hunt=false
	var _track_story=false
	var story_routing=false
	var story_level_step=100
	var page=Control.new()
	var overview=Control.new()
	var skin=preload("res://app/quest_journal_skin.gd").new()
	var depot_writer:Callable
	func _ready():add_child(page);add_child(overview)
var world
var p={}
var logic=K.new()
var model
var f_ok=false
var errors=[]
var checks=0
var writes=0
var allow=false
var origin_hash=""
func _initialize():call_deferred("run")
func ck(v:bool,s:String)->bool:
	checks+=1
	if not v:errors.append(s);printerr("PARK_CONTRACT_FAIL ",s)
	else:print("PARK_CONTRACT_OK ",s)
	return v
func done():
	print("SCHOOL_PARK_CONTRACT ",JSON.stringify({"checks":checks,"errors":errors,"authored_terrain":true,"authored_model_witness_for_logic_only":true,"durable_player_writes":0,"candidate_writer_calls":writes,"phase":State.state(p).get("tutorial",{}).get("phase")}))
	if is_instance_valid(world):world.free()
	quit(0 if errors.is_empty() else 1)
func writer(_p:Dictionary)->Dictionary:writes+=1;return {"ok":allow}
func landing_write(c:Dictionary,dst:Dictionary,w,old:Dictionary,root_:String,key:String,validator:Callable)->Dictionary:
	writes+=1
	if not allow or w!=world or not is_same(old,p) or root_!=model.root or key!=State.KEY:return {"ok":false}
	var a=old.duplicate(true);var b=c.duplicate(true);a.erase(key);b.erase(key)
	return {"ok":Compare.same_data(a,b) and validator.call(old.duplicate(true),c.duplicate(true),dst.duplicate(true),w.state())}
func steps()->bool:
	for i in range(7000):
		if world.state().steps_left==0:break
		world._process(.09)
	return world.state().steps_left==0
func at(n:Dictionary)->bool:
	f_ok=false
	if not logic.route(p,world,n) or not steps() or not logic.at(world,n):return false
	world.request_source_quest();return f_ok
func here_domain(dom:String)->bool:
	var true_dom="1000" if dom=="9000" else ("10142" if dom=="10254" else dom)
	var z=model.terrain.get(true_dom,{})
	if z.is_empty():return false
	var map=S.target_file(1,true_dom);var c=z.check.start
	if world.state().get("map")!=map and not world.setup(model.root,map):return false
	var r=world.restore_state({"map":map,"cell":[c.x,c.y],"logical_arrival":dom,"leader":0,"zoom":1.1})
	world.resume_world();return r
func task(t:int)->Dictionary:
	var q=logic.tutorial_quote(p,world)
	if not q.ok:return q
	return logic.tutorial_confirm(p,world,q,t,writer)
func go_hero(s)->bool:
	for i in 32:
		if s.actor=="hero1":return true
		if s.result!="" or not s.auto_step().ok:break
	return false
func run():
	var a={};for arg in OS.get_cmdline_user_args():a[arg.get_slice("=",0)]=arg.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-park-proof-") or not a.has("--fixture") or not a.has("--role"):quit(3);return
	origin_hash=FileAccess.get_sha256(a["--role"]);var old=JSON.parse_string(FileAccess.get_file_as_string(a["--role"])).profile;p=old.duplicate(true)
	var now=R.Rest.now()
	# Explicit deterministic capture policy only within this isolated test HOME.
	var cfg=FileAccess.open(R.OVER,FileAccess.WRITE);cfg.store_string('{"capture_base_bp":10000,"capture_injury_bp":0,"local_enemy_atk":1,"local_enemy_hp":10000,"local_enemy_spd":1}');cfg.close()
	var strict=S.new()
	if not ck(strict.prepare(a["--fixture"],"",1) and strict.terrain.size()==3 and not strict.media.ready,"real source rows across AUTHORED floor fixture; true native model still absent"):print(strict.review());done();return
	model=strict;logic.set_source(model,100)
	world=W.new();world.size=Vector2(900,570);world.set_avatar_enabled(false);root.add_child(world);world.set_travel_gate(func(_i):return true)
	if not ck(R.school(p)==1 and R.n(p.level,30,70) and here_domain("3000"),"actual prior genuine school1 role in authored school floor/domain"):done();return
	world.source_quest_requested.connect(func(dom,id,pos):f_ok=logic.contact(p,world,dom,id,pos))
	var mentor=S.point(1,"mentor");var guard=S.point(1,"guardian");var exit=S.point(1,"exit")
	ck(not logic.tutorial_quote(p,world).ok and writes==0,"no original quest acceptance from overview alone")
	if not ck(at(mentor),"actual authored route walks to exact original mentor, then F"):print(world.state());done();return
	ck(not task(now).ok and Compare.same_data(p,old) and writes==1,"failed quest acceptance callback retains original account")
	allow=true
	if not ck(task(now).ok and int(State.state(p).tutorial.phase)==1 and at(guard),"accept first exactly once; real route to guard"):done();return
	if not ck(task(now).ok and State.state(p).tutorial.paid.has("3791") and at(guard) and task(now).ok and int(State.state(p).tutorial.phase)==3,"original 3600 XP first award, explicit second acceptance and new catch baseline"):done();return
	if not ck(at(guard) and not logic.tutorial_quote(p,world).ok and not logic.cross_quote(p,world,true,now).ok,"strict real no-model entry and no earlier/roster native catch payout"):done();return
	model=AuthoredModelWitness.new()
	if not ck(model.prepare(a["--fixture"],"",1) and model.terrain.size()==3,"explicit test-only model witness, authored terrain—not native asset visual"):done();return
	logic.set_source(model,100)
	if not ck(at(guard),"same exact authored world at actual guard F"):done();return
	var q=logic.cross_quote(p,world,true,now)
	if not ck(q.ok,"exact guard and source condition yields explicit local visit quote"):print(q);done();return
	var copy=p.duplicate(true);var pos=world.save_state();allow=false
	ck(not logic.cross(p,world,q,now,landing_write).ok and Compare.same_data(p,copy) and Compare.same_data(world.save_state(),pos),"failed atomic visit callback preserves original map/cell/daily ticket")
	allow=true
	if not ck(logic.cross(p,world,q,now,landing_write).ok and State.active(p) and world.state().map=="pet-shu" and world.state().known_travel_domain=="10142","actual World install after same-account candidate callback, explicit 10142"):print(world.state(),State.state(p));done();return
	ck(not State.allowed_world(p,"10254","pet-shu") and not logic.cross_quote(p,world,true,now).ok,"shared-image holy-ground domain cannot use local admission/capture or bypass daily ticket")
	# Headless original task window and actual manual movement signal.
	var app=UIApp.new();world.add_child(app);app.profile=p;app.source=model.root;app.world_view=world;app.school_park_source=model
	var journal=UIJournal.new();app.add_child(journal);journal.world=world;journal.depot_writer=writer
	var ui=preload("res://quests/school_park/panel.gd").new();journal.add_child(ui);ui.setup(journal,app)
	ui.open()
	ck(ui.win.visible and ui.body.text.contains("本机日票") and ui.visit.disabled and ui.action.disabled and app.launch_count==0,"actual compact original-style panel opens with no remote task or return action")
	ui.cancel();var foot=world.state().cell;var goal=Vector2i(foot[0]+22,foot[1])
	var expected_plan=State.plan(p,R.Rest.now(),model.policy)
	if not ck(world.move_to_cell(goal,false,true) and steps(),"real manual walking route, not programmatic spawn"):done();return
	await process_frame;await process_frame
	ck(app.launch_count==1 and app.request.get("plan")==expected_plan and app.request.get("cell")==world.state().cell and world.state().cell!=[goal.x,goal.y] and State.state(p).visit.battles==0,"actual manual_walked threshold halts remaining route at real grid; same planned ticket given to host only once, no fake reward")
	ui.free();app.free()
	var birth=Birth.new();if not ck(birth.open(model.root,"").ok,"true original native birth source in private copied tables"):done();return
	var book=Book.new();book.setup()
	var plan=State.plan(p,now,model.policy);var r=E.make(book,p,model,plan,now)
	if not ck(r.ok and r.native and r.sim.units.enemy1.source_type=="402700" and r.sim.units.enemy1.source_appearance=="monster_537","real battle simulator with exact native species links; no visual assertion"):print(r);done();return
	var entry=State.begin_battle(p,now,model.policy,plan,str(r.sim.battle_id));if not ck(entry.ok,"one saved candidate per real simulator id"):done();return
	p.assign(entry.profile);var catcher=Catch.new()
	if not ck(catcher.setup(model,birth,r.sim,p,writer) and go_hero(r.sim) and not catcher.choices().is_empty(),"actual capture backend same current real simulator and legal hero action"):print(catcher.condition());done();return
	var id=catcher.choices()[0];var mark=catcher.ticket();allow=false;copy=p.duplicate(true);var random=catcher.rng.state
	ck(not catcher.attempt(id,mark).ok and Compare.same_data(p,copy) and r.sim.units.has(id) and catcher.rng.state==random,"failed capture writer retains actual enemy, action, RNG, existing cage and daily attempt count")
	allow=true;var fought=catcher.attempt(id,mark)
	if not ck(fought.ok and fought.code=="caught" and not r.sim.units.has(id) and State.state(p).visit.successes==1 and not catcher.attempt(id,mark).ok,"actual backend capture removes true chosen enemy only after candidate callback, once per ticket"):print(fought);done();return
	var key=fought.pet_id;var uid=p.capture.cages[key].pet.birth6.uid
	if not ck(State.owns(p,p.capture.cages[key].pet,key) and J.valid(p[J.KEY]) and p[J.KEY].individuals[uid].acq.route=="local_school_park","real Birth algorithm, native exact journal proof and persistent UID"):print(p.get(J.KEY));done();return
	var cap=Cap.new();cap.attach_profile(p)
	if not ck(cap.release_cage(p,key).ok and p.pets[key].birth6.uid==uid and p.pets[key].origin=="local_school_park" and State.owns(p,p.pets[key],key),"existing cage release keeps original birth UID and native receipt, does not relabel training"):done();return
	var sealed=State.finish(p,R.Rest.now(),str(r.sim.battle_id),"left")
	if not ck(sealed.ok and sealed.profile.gold==p.gold and sealed.profile.wins==p.wins,"actual started ticket can leave without normal victory or unrelated rewards"):done();return
	p.assign(sealed.profile)
	# Move to actual return flag; no original model claim is needed to leave.
	if not ck(at(exit),"actual authored park path to exact original return flag, F"):print(world.state());done();return
	q=logic.cross_quote(p,world,false,R.Rest.now())
	if not ck(q.ok and logic.cross(p,world,q,R.Rest.now(),landing_write).ok and not State.active(p) and world.state().known_travel_domain=="3000","explicit same-day local guard return closes ticket permanently"):print(q);done();return
	if not ck(at(guard) and not logic.cross_quote(p,world,true,R.Rest.now()).ok and task(R.Rest.now()).ok and int(State.state(p).tutorial.phase)==4,"return same day cannot re-enter; actual newly captured native now supports exact quest award"):done();return
	if not ck(at(guard) and task(R.Rest.now()).ok and int(State.state(p).tutorial.phase)==5,"explicit third task acceptance requires first two receipt chain"):done();return
	ck(here_domain("9000") and not logic.route(p,world,S.CITY),"same city image 9000 denied, not original 1000 NPC")
	var gold=p.gold
	if not ck(here_domain("1000") and at(S.CITY) and task(R.Rest.now()).ok and int(State.state(p).tutorial.phase)==6 and p.gold==gold+30,"actual authored city domain path, exact 李乙F, one original1500/3000→local reward"):print(world.state());done();return
	var cold=JSON.parse_string(JSON.stringify(p))
	ck(not State.state(cold).is_empty() and State.owns(cold,cold.pets[key],key) and J.valid(cold[J.KEY]) and not logic.tutorial_quote(p,world).ok,"cold task/cage/journal numeric semantics; completed cannot re-pay")
	ck(FileAccess.get_sha256(a["--role"])==origin_hash,"prior genuine player file never written")
	done()
