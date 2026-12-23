extends SceneTree
const Trap=preload("res://fx/native_trap_presentation.gd")
const Arena=preload("res://app/arena.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const P=preload("res://game/progression.gd")
var checks=0;var errors=[];var stage;var fx
func ck(ok:bool,name_:String):
	checks+=1
	if not ok:errors.append(name_);printerr("NATIVE_TRAP_FAIL ",name_)
func tick(dt:float):
	stage._process(dt);fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func place(id:String,grade:int,cell:String)->Dictionary:
	var spec=stage.trap_recipes[id+":"+str(grade)]
	return {"kind":"trap_place","skill":id,"rank":grade,"cell":cell,"target":cell,"owner":"hero1","actor":"hero1","source_body":stage.actor_sources.hero1,"trap_groups":spec.groups.duplicate(),"status_group":spec.status,"tick_group":spec.tick,"source_route":fx.describe(id,grade),"amount":15 if id=="501224" else 70,"ends_round":3}
func record(e:Dictionary)->Dictionary:
	var r=e.duplicate(true);r.side="ally";return r
func mark(key:String):
	var img=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);img.fill(Color.CYAN)
	fx.groups[key]={"src":"atlases/routing-marker.webp","frames":1,"duration":2.,"fps":1,"w":8,"h":8,"cols":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5]}
	fx._textures[key]=ImageTexture.create_from_image(img)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=B.new();b.setup();var p=P.new().setup(b);var sim=S.new().setup(b);sim.start(p.new_profile(),63)
	var snap=sim.snapshot();stage=Arena.new();root.add_child(stage);stage.size=Vector2(1200,620);stage.set_meta("prepared_fx_cache",args[1]);stage.setup(args[0],{},snap);fx=stage.sk_fx
	for u in snap.units:u.source_appearance=stage.actor_sources[u.id];u.local_counter_melee=true
	snap.traps={};stage.update_state(snap)
	ck(stage.trap_recipes.size()==18,"all 18 exact ordinal and status original rows independently verified")
	for i in range(1,10):
		for id in ["501224","501225"]:
			var k=id+":"+str(i);var st=stage.trap_recipes[k]
			var r=fx.describe(id,i)
			ck(st.groups==Trap.columns(id,i) and st.status==("buff504" if id=="501224" else "magic_406_ground") and st.tick==("NULL" if id=="501224" else "trample_mine1"),"actual grade-specific source status and trap tuples "+k)
			ck(int(r.actions.uHitCount)==0 and int(r.actions.uIntoneAction)==901 and int(r.actions.bHasAtk)==(0 if id=="501224" else 1),"actual ground original data no ordinary unit contact "+k)
	var cell="cell:5:5";var ice=place("501224",1,cell);var fire=place("501225",1,cell)
	ck(Trap.place_ok(snap,stage.actor_sources,ice,stage.trap_recipes,ice.source_route) and Trap.place_ok(snap,stage.actor_sources,fire,stage.trap_recipes,fire.source_route),"actual ground placement proofs exact source grades/owner/cell")
	var bad=ice.duplicate(true);bad.target="enemy1";ck(not Trap.place_ok(snap,stage.actor_sources,bad,stage.trap_recipes,ice.source_route),"reject pretending a unit is ground target")
	bad=ice.duplicate(true);bad.trap_groups[1]="magic_501225_3";ck(not Trap.place_ok(snap,stage.actor_sources,bad,stage.trap_recipes,ice.source_route),"reject other grade trap group")
	ck(Trap.cell_valid("cell:0:0") and Trap.cell_valid("cell:11:9") and not Trap.cell_valid("cell:01:2") and not Trap.cell_valid("cell:12:2") and not Trap.cell_valid("enemy2"),"strict local actual cell identity")
	var fx0=fx.issued_fx;var snd0=fx.issued_sounds;var phases=[]
	fx.action_cue.connect(func(id,ph,code):phases.append([id,ph,code]))
	stage.play_events([ice]);snap.traps[cell]=record(ice);stage.update_state(snap)
	ck(phases==[["501224","intone",901]] and fx._queue.is_empty() and fx.issued_sounds==snd0 and stage.toast.contains("原攻击门关闭"),"ice has real original audio file but attack gate disabled; no false placement hit/sound")
	ck(stage.tips.any(func(q):return q.id==cell and q.text=="布置冰冻陷阱") and fx.issued_fx==fx0,"truthful local placement receipt, actual source missing")
	ck(fx.audio.inventory.has("sound/skill-bdxj.wav") and not fx.missing_audio_refs("501224").has("sound/skill-bdxj.wav") and fx.missing_audio_refs("501225").has("sound/skill-yyxj.wav"),"exact ice source file present, fire source absent, no borrow")
	stage.tips.clear();snap.traps.clear();stage.update_state(snap)
	stage.play_events([fire]);snap.traps[cell]=record(fire);stage.update_state(snap)
	ck(phases.slice(1)==[["501225","intone",901],["501225","attack",0]] and fx._queue.is_empty() and fx.issued_fx==fx0 and fx.issued_sounds==snd0,"actual fire enabled attack phase has missing exact sound but no legacy unit impact")
	snap.traps.clear();stage.update_state(snap)
	# Future resource routing proof only: in-memory marker not original source.
	mark("magic_501224");mark("magic_501225_1");mark("buff504")
	stage.play_events([ice]);snap.traps[cell]=record(ice);stage.update_state(snap)
	ck(fx.active.any(func(q):return q.source_group=="magic_501224" and q.pos.is_equal_approx(stage.size*Trap.cell_uv(cell))) and fx.active.filter(func(q):return q.source_group=="magic_501225_1" and q.has("status_key")).size()==1,"first/second exact ordinal local role mapping at true ground cell")
	stage.update_state(snap);ck(fx.active.filter(func(q):return q.source_group=="magic_501225_1").size()==1,"living grid trap only one persistent original group")
	snap.traps.clear();stage.update_state(snap);ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"actual expiration removes grid persistent")
	for u in snap.units:
		if u.id=="enemy2":u.trap_frozen=record(ice);u.trap_frozen.turns=1
	stage.update_state(snap);ck(fx.active.filter(func(q):return q.source_group=="buff504" and q.has("status_key") and q.pos.is_equal_approx(stage._chest("enemy2"))).size()==1,"actual frozen victim status only independently verified raw group")
	for u in snap.units:
		if u.id=="enemy2":u.erase("trap_frozen")
	stage.update_state(snap);ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"actual thaw clears state; no substituted group")
	# Run these once the actual shared Grid implementation is present in
	# the integrated mechanism tree. No substitute path algorithm here.
	if ResourceLoader.exists(Trap.GRID):
		var grid=load(Trap.GRID);var units={}
		for u in snap.units:units[u.id]=u
		var planned=grid.path(units,"enemy2","hero1")
		ck(not planned.is_empty(),"true common Grid path for actual original seats")
		var tile=str(planned[0]);ice=place("501224",1,tile);var ir=record(ice);snap.traps[tile]=ir
		stage.update_state(snap);stage.tips.clear()
		mark("magic_501225_beat");mark("magic_501225");mark("buff225");mark("trample_mine1");mark("magic_406_ground")
		var move={"kind":"trap_move","actor":"enemy2","target":"hero1","skill":"attack","cells":[tile],"cancelled":true,"source_body":stage.actor_sources.enemy2}
		var step=ice.duplicate(true);step.merge({"kind":"trap_step","actor":"enemy2","target":tile,"stepping_body":stage.actor_sources.enemy2},true)
		var trigger=ice.duplicate(true);trigger.merge({"kind":"trap_trigger","actor":"hero1","target":"enemy2","target_body":stage.actor_sources.enemy2,"amount":0},true)
		var freeze=trigger.duplicate(true);freeze.merge({"kind":"freeze","amount":1,"current_attack_cancelled":true},true)
		var fake_move=move.duplicate(true);fake_move.cells=["cell:0:0"]
		ck(Trap.route_feedback(snap,stage.actor_sources,move) and not Trap.route_feedback(snap,stage.actor_sources,fake_move),"actual shared Grid prefix only, reject unrelated path")
		ck(not Trap.trigger_record(snap,stage.actor_sources,[move,step,trigger],2,stage.trap_recipes).is_empty() and Trap.trigger_record(snap,stage.actor_sources,[trigger],0,stage.trap_recipes).is_empty(),"ground contact requires actual matching prior step and trap record")
		stage.play_events([move,step,trigger,freeze])
		snap.traps.clear()
		for u in snap.units:
			if u.id=="enemy2":u.trap_frozen=ir.duplicate(true);u.trap_frozen.turns=1
		stage.update_state(snap)
		ck(stage.trap_path_feedback.cells==[tile] and stage.trap_path_feedback.cancelled and fx.active.filter(func(q):return q.source_group=="magic_501225_1" and q.has("status_key")).size()==1,"actual stopped route only; retiring ground visible until contact")
		tick(.10)
		ck(not fx.active.any(func(q):return q.source_group=="magic_501225_beat" or q.source_group=="buff504"),"no early hit or frozen layer before actual local cell arrival")
		tick(.08);tick(.08)
		ck(fx.active.any(func(q):return q.source_group=="magic_501225_beat" and q.pos.is_equal_approx(stage.size*Trap.cell_uv(tile))) and fx.active.filter(func(q):return q.source_group=="buff504" and q.has("status_key")).size()==1 and fx.active.filter(func(q):return q.source_group=="magic_501225_1" and q.has("status_key")).is_empty(),"only actual cell contact, frozen victim independent group, consumed ground retires")
		ck(stage.tips.any(func(q):return q.id=="enemy2" and q.text=="冰冻 · 中止本次攻击") and stage.actors.enemy2.action!="attack","actual interrupted attack has no normal attack presentation")
		for u in snap.units:
			if u.id=="enemy2":u.erase("trap_frozen")
		stage.update_state(snap);tick(4.);stage.tips.clear();fx.clear_fx()
		# Fire actual contact plus normal melee aftermath, then periodic status.
		fire=place("501225",1,tile);var fr=record(fire);snap.traps[tile]=fr;stage.update_state(snap)
		move.cells=planned;move.cancelled=false
		step=fire.duplicate(true);step.merge({"kind":"trap_step","actor":"enemy2","target":tile,"stepping_body":stage.actor_sources.enemy2},true)
		trigger=fire.duplicate(true);trigger.merge({"kind":"trap_trigger","actor":"hero1","target":"enemy2","target_body":stage.actor_sources.enemy2,"amount":0},true)
		var initial=trigger.duplicate(true);initial.merge({"kind":"damage","amount":211,"phase":"trap_trigger"},true)
		var burn=trigger.duplicate(true);burn.merge({"kind":"debuff","amount":3,"stat":"trap_burn","damage_per_turn":211},true)
		var actual_cast={"kind":"cast","skill":"attack","actor":"enemy2","target":"hero1","amount":0}
		var actual_damage={"kind":"damage","skill":"attack","actor":"enemy2","target":"hero1","amount":72}
		stage.play_events([move,step,trigger,initial,burn,actual_cast,actual_damage])
		snap.traps.clear()
		for u in snap.units:
			if u.id=="enemy2":u.trap_burning=fr.duplicate(true);u.trap_burning.turns=3;u.trap_burning.power=211
		stage.update_state(snap)
		var before=stage.actors.enemy2.action
		tick(.26)
		ck(stage.tips.any(func(q):return q.id=="enemy2" and q.text=="阳炎 −211") and not stage.tips.any(func(q):return q.id=="hero1" and q.text=="−72") and before!="attack","fire contact result before actual surviving normal attack")
		tick(1.)
		ck(stage.tips.any(func(q):return q.id=="hero1" and q.text=="−72") and stage.actors.enemy2.action=="attack","following actual ordinary attack after real route")
		tick(4.);stage.tips.clear()
		var periodic=initial.duplicate(true);periodic.phase="tick"
		stage.play_events([periodic]);tick(.18)
		ck(stage.tips.filter(func(q):return q.id=="enemy2" and q.text=="阳炎持续 −211").size()==1 and fx.active.filter(func(q):return q.skill_id=="501225" and q.source_group=="trample_mine1" and not q.has("status_key")).size()==1,"actual periodic event uses independently verified event group once")
		for u in snap.units:
			if u.id=="enemy2":u.erase("trap_burning")
		stage.update_state(snap)
		ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"only actual remaining status lifetime")
	fx.audio.shutdown();stage.queue_free();await process_frame
	print("NATIVE_TRAP_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"actual original recipes/cache/actors, isolated UI event proof, only in-memory routing markers for future source"}));quit(0 if errors.is_empty() else 1)
