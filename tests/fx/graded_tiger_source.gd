extends SceneTree
## Real native rank source/cache and exact historical periodic-actor receipt.
const A=preload("res://app/arena.gd")
const B=preload("res://rules/rule_book.gd")
const S=preload("res://game/battle_sim.gd")
const P=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("GRADED_TIGER_FX_FAIL ",t)
func tick(dt:float):
	fx._process(dt)
	for tw in get_processed_tweens():tw.custom_step(dt)
func ev(k:String,id:String,from:String,to:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":from,"target":to,"amount":n}
func cast(id:String,rank:int)->Dictionary:
	var r=ev("cast",id,"hero1","enemy2",18);r.merge({"rank":rank,"source_route":fx.describe(id,rank),"source_body":ar.actor_sources.hero1});return r
func proof(id:String,kind:String,rank:int,amount:int)->Dictionary:
	var e=ev(kind,id,"hero1","enemy2",amount)
	e.merge({"rank":rank,"source_id":"hero1","source_body":ar.actor_sources.hero1,"source_appearance":ar.actor_sources.hero1,"source_pet_key":"","source_pet_uid":"","target_body":ar.actor_sources.enemy2})
	return e
func marker(g:String):
	var im=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);im.fill(Color.CYAN)
	fx.groups[g]={"src":"atlases/test-only.webp","frames":1,"duration":.5,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1}
	fx._textures[g]=ImageTexture.create_from_image(im)
func set_wound(snap:Dictionary,grade:int,amount:int):
	for u in snap.units:
		if u.id!="enemy2":continue
		u.school_support_status={} if amount<=0 else {"400001":{"turns":amount,"percent":5,"rank":grade,"source_id":"hero1","source_body":ar.actor_sources.hero1,"source_appearance":ar.actor_sources.hero1,"source_pet_key":"","source_pet_uid":"","status_group":"buff_542","tick_group":"beat_300","scope":"personal_turn","power":40}}
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=B.new();b.setup();var p=P.new().setup(b);var sim=S.new().setup(b);sim.start(p.new_profile(),63);var snap=sim.snapshot()
	ar=A.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},snap);fx=ar.sk_fx
	for u in snap.units:u.source_appearance=ar.actor_sources[u.id]
	ar.update_state(snap)
	for rank in range(1,13):
		var tiger=fx.describe("400027",rank);var injury=fx.describe("400001",rank);var suffix=str(mini(5,ceili(rank/2.)))
		ck(tiger.groups.map(func(q):return q.name)==["beat_300_"+suffix] and int(tiger.actions.uIntoneAction)==380 and int(tiger.actions.uAtkAction)==607 and int(tiger.actions.uAtkDelay)==1600 and int(tiger.actions.uHitCount)==1 and int(tiger.actions.uBackAction)==381 and tiger.sounds.attack=="sound/skill-mhp.wav","actual tiger exact rank "+str(rank))
		ck(injury.groups.map(func(q):return q.name)==["beat_301"+("_"+suffix if rank>2 else "")] and int(injury.actions.uIntoneAction)==380 and int(injury.actions.uAtkAction)==602 and int(injury.actions.uAtkDelay)==2200 and int(injury.actions.uHitCount)==1 and injury.sounds.attack=="sound/skill-mz-hsx.wav","actual injury exact rank "+str(rank))
		ck(ar._exact_status_ref("400001",rank).get("name")=="buff_542" and ar._exact_status_ref("400001",rank,true).get("name")=="beat_300","independent original historical grade status and tick "+str(rank))
	ck(fx.groups.get("beat_301",{}).has("src") and not fx.groups.get("beat_301_5",{}).has("src") and not fx.groups.get("beat_300_5",{}).has("src") and fx.missing_audio_refs("400001",12).has("sound/skill-mz-hsx.wav") and fx.missing_audio_refs("400027",12).has("sound/skill-mhp.wav"),"actual original I–II art exists, higher assets and both raw audio missing")
	var low=proof("400001","damage",1,200);low.phase="initial"
	var wounded=proof("400001","debuff",1,3);wounded.merge({"stat":"internal_injury","damage_per_turn":40,"refreshed":true,"source_status_group":"buff_542","source_event_group":"beat_300"})
	var before=fx.issued_fx;ar.play_events([cast("400001",1),low,wounded]);tick(2.22)
	ck(fx.issued_fx==before+1 and fx.active.any(func(q):return q.source_group=="beat_301" and q.pos.is_equal_approx(ar._chest("enemy2"))) and ar.tips.map(func(q):return q.text)==["−200","内伤 · 每回合 −40 · 3回合"],"actual grade I native rendered atlas once; actual first HP/status receipt")
	tick(5.);ar.tips.clear();fx.clear_fx()
	var high=proof("400001","damage",12,300);high.phase="initial"
	var st=wounded.duplicate(true);st.rank=12
	var c=cast("400001",12);var bogus=proof("400001","damage",12,999);bogus.phase="tick" # not an initial hit, missing exact status receipt
	var plan=Plan.plan([c,high,st,bogus],0,fx.describe("400001",12).actions,ar._chest,ar._foot,ar.actor_sources)
	ck(plan.pulses.size()==1 and plan.pulses[0].contacts.map(func(z):return z.id)==["enemy2"] and plan.effect_time.size()==2 and is_equal_approx(plan.effect_time[1],2.2),"one true exact XII initial hit, periodic receipt never counted as initial")
	before=fx.issued_fx;ar.play_events([c,high,st]);set_wound(snap,12,3);ar.update_state(snap);tick(2.24)
	ck(fx.issued_fx==before and ar.toast.contains("12阶") and ar.toast.contains("缺1组原演出") and ar.toast.contains("原内伤周期组缺") and ar.tips.map(func(q):return q.text)==["−300","内伤 · 每回合 −40 · 3回合"],"high actual source missing, never borrow visible lower beat_301 atlas")
	tick(4.);ar.tips.clear();fx.clear_fx();marker("beat_300")
	var future=proof("400001","damage",12,40);future.merge({"phase":"tick","source_status_group":"buff_542","source_event_group":"beat_300"})
	ck(Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[future],0),"real applied grade and original source history match")
	var wrong=future.duplicate(true);wrong.rank=1
	ck(not Plan.advanced_tick_receipt(ar.source_state,ar.actor_sources,[wrong],0),"old state cannot be replaced by current lower learned grade")
	var own=ar.actor_sources.duplicate(true);own.hero1="player_0003"
	ck(Plan.advanced_tick_receipt(ar.source_state,own,[future],0),"real original history survives caster body switch")
	var last=fx.last_action;before=fx.issued_fx;ar.play_events([future]);tick(.3)
	ck(fx.issued_fx==before+1 and fx.last_action==last and fx.active.any(func(q):return q.source_group=="beat_300" and q.pos==ar._chest("enemy2")) and ar.tips.map(func(z):return z.text)==["内伤 −40"],"future exact original verified periodic group once, never first-hit or cast")
	tick(4.);ar.tips.clear();fx.clear_fx()
	# Even an available candidate image cannot substitute for absent source row.
	ar.graded_status.erase("400001:12");before=fx.issued_fx
	ar.play_events([future]);tick(.3)
	ck(fx.issued_fx==before and ar.tips.map(func(q):return q.text)==["内伤 −40"],"missing exact XII original status source refuses borrow even if identical raw names")
	set_wound(snap,12,0);ar.update_state(snap);tick(4.);ar.tips.clear();fx.clear_fx()
	var strong=proof("400027","damage",12,273)
	ar.play_events([cast("400027",12),strong]);tick(1.62)
	ck(ar.tips.map(func(q):return q.text)==["−273"] and ar.toast.contains("12阶") and ar.toast.contains("缺原音") and fx.issued_fx==before,"actual high tiger one target no original lower-rank borrowed image or persistent state")
	tick(4.);ar.tips.clear();fx.clear_fx();last=fx.last_action
	for id in ["100708","200082","600001"]:ar.play_events([cast(id,12)])
	tick(5.)
	ck(fx.last_action==last and ar.tips.is_empty() and not fx.active.any(func(q):return q.skill_id in ["100708","200082","600001"]),"all three graded reward passive raw stubs never play")
	fx.audio.shutdown();ar.free();print("GRADED_TIGER_NATIVE_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"original all 24 direct routes, 12 independent status rows, actual I art and truthful XII source gap; one future marker only"}));quit(0 if errors.is_empty() else 1)
