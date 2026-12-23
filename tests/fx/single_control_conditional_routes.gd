extends SceneTree
## Only source-authenticated native recipes, actual avatars and isolated events;
## temporary routing marker for a future available material is not client art.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
const IDS=["300026","300075","300076","400306","400304"]
var ar;var fx;var checks=0;var errors=[];var motions=[]
func ck(ok:bool,k:String):
	checks+=1
	if not ok:errors.append(k);printerr("SINGLE_CONTROL_FX_FAIL ",k)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,who:String,target:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":target,"amount":n}
func cast(id:String,tar:String="enemy2")->Dictionary:
	var e=ev("cast",id,"hero1",tar,10);e.rank=1;e.source_route=fx.describe(id,1).duplicate(true);return e
func result(id:String,condition_met:bool=true)->Dictionary:
	var e=ev(Plan.control_type(id) if id in Plan.NEW_CONTROL else "damage",id,"hero1","enemy2",2 if id=="300026" else 3 if id in Plan.NEW_CONTROL else 125)
	e.rank=1
	if id in Plan.NEW_CONTROL:e.active_skill=id;e.refreshed=true
	else:e.merge({"condition":Plan.CONDITIONAL[id],"condition_met":condition_met,"bonus_pct":15 if condition_met else 0,"effective_damage_pct":125 if condition_met else 110,"source_body":ar.actor_sources.hero1})
	return e
func act(e:Array):
	ar.tips.clear();fx.clear_fx();ar.play_events(e)
func set_status(snap:Dictionary,id:String=""):
	for u in snap.units:
		if u.id!="enemy2":continue
		u.school_control_status={id:{"turns":3}} if id in ["300075","300076"] else {}
		u.shura_sleep=2 if id in ["300026","300526"] else 0
		u.shura_sleep_id=id if u.shura_sleep>0 else ""
func add_marker(key:String):
	var mark=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);mark.fill(Color.CYAN)
	fx.groups[key]={"src":"atlases/test-only-marker.webp","frames":1,"duration":.2,"fps":1,"w":8,"h":8,"cols":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5]}
	fx._textures[key]=ImageTexture.create_from_image(mark)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},sim.snapshot());fx=ar.sk_fx
	ar.confusion_motion.connect(func(who,target,clip):motions.append([who,target,clip]))
	var expected={
		"300026":[611,1.,["conjure-xiuluo","skill064"],"", "magic300526_statuslast"],
		"300075":[611,1.,["conjure-xiuluo","magic_300028_screen","magic_300028"],"sound/skill-xl-xsxt.wav","magic_300028_sta"],
		"300076":[611,1.,["conjure-xiuluo","magic_300027_screen","magic_300027"],"sound/skill-xl-xsfl.wav",""],
		"400306":[606,2.5,["magic_400306_beat"],"sound/skill-mz-dnfg.wav",""],
		"400304":[604,4.,["magic_304","beat_304"],"sound/skill-mz-cylx.wav",""]}
	var snap=sim.snapshot()
	for id in IDS:
		var x=expected[id];var r=fx.describe(id,1);var d=result(id)
		ck(not r.is_empty() and r.groups.map(func(q):return q.name)==x[2] and r.sounds.get("attack","")==x[3] and int(r.actions.uAtkAction)==x[0] and int(r.actions.uAtkDelay)==int(1000*x[1]) and int(r.actions.uHitAction)==320 and int(r.actions.uHitCount)==1,"individual exact original route "+id)
		ck(r.groups.all(func(q):return not fx.groups.get(q.name,{}).has("src")) and fx.missing_audio_refs(id)==([] if x[3]=="" else [x[3]]),"sample missing media explicitly; original no sound is not missing "+id)
		var seq=[cast(id),d];var p=Plan.plan(seq,0,r.actions,ar._chest,ar._foot)
		ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==["enemy2"] and p.effect_time=={1:x[1]} and p.motions==[{"at":0.,"code":x[0]}],"one actual result at original time "+id)
		var wrong=d.duplicate(true);wrong.target="enemy1";var wrong_p=Plan.plan([cast(id),wrong],0,r.actions,ar._chest,ar._foot)
		ck(wrong_p.effect_time.is_empty() and wrong_p.pulses[0].contacts.is_empty(),"wrong selected target cannot create original contact "+id)
		var failed=ev("resist",id,"hero1","enemy2",0);var miss=Plan.plan([cast(id),failed],0,r.actions,ar._chest,ar._foot)
		ck(miss.pulses[0].contacts.is_empty() and miss.effect_time.is_empty(),"actual unsuccessful cast no fictional hit "+id)
		var invalid=cast(id);invalid.rank=2;ck(Plan.plan([invalid,d],0,r.actions,ar._chest,ar._foot).is_empty(),"no borrowing I route for unadmitted rank "+id)
		var before=fx.issued_fx;var snd=fx.issued_sounds;act(seq)
		if id in Plan.NEW_CONTROL:set_status(snap,id);ar.update_state(snap)
		ck(ar.toast.begins_with(Plan.NAMES[id]) and ar.toast.contains("缺%d组原演出"%x[2].size()) and (ar.toast.contains("缺原音")==not str(x[3]).is_empty()),"actual visible missing boundaries "+id)
		if id=="300026":ck(ar.toast.contains("fly_kulou") and ar.control_refs[id].name==x[4],"own raw flight index and shared exact sleep state")
		if id=="300075":ck(ar.control_refs[id].name==x[4] and ar.toast.contains("缺原持续状态组"),"same named genuine native confusion state")
		if id=="300076":ck(ar.null_status_verified.has(id) and not ar.control_refs.has(id) and ar.toast.contains("原持续状态组空"),"actual NULL state distinct from missing old stone group")
		tick(x[1]-.02);ck(ar.tips.is_empty(),"no before actual source impact "+id)
		tick(.04)
		var label=Plan.control_label(id)+" · %d回合"%int(d.amount) if id in Plan.NEW_CONTROL else Plan.conditional_label(d)
		ck(ar.tips.filter(func(q):return q.id=="enemy2").map(func(q):return q.text)==[label] and fx.issued_fx==before and fx.issued_sounds==snd,"only actual one result with no fabricated pixels/audio "+id)
		if id in Plan.NEW_CONTROL:ck(Plan.control_states(snap.units.filter(func(u):return u.id=="enemy2")[0])=={id:d.amount},"persistent actual active source "+id)
		tick(5.);set_status(snap);ar.update_state(snap)
	# The two pairs sharing actual source groups are not substitution.
	ck(fx.describe("300075").groups==fx.describe("300028").groups and fx.describe("300076").groups==fx.describe("300027").groups,"verified source group sharing with multi-target counterparts")
	ck(Plan.control_status_ref(a[0],"300026")==Plan.control_status_ref(a[0],"300526") and Plan.verified_null_status(a[0],"300076") and not Plan.verified_null_status(a[0],"300027"),"exact status row including NULL")
	var d=result("300076");d.active_skill="300075";ck(not Plan.control_result(d),"reject unrelated active control source")
	d.active_skill="300027";d.refreshed=false;ck(Plan.control_result(d) and Plan.control_active_id(d)=="300027","explicit retained original control uses actual original active state, not new cast id")
	# Future source lookup marker only. Same group is kept alive through actual
	# same-kind source switch once, raw NULL cannot borrow old stone art.
	var sleepkey="magic300526_statuslast";add_marker(sleepkey);add_marker("magic_300027_sta");add_marker("magic_300028_sta")
	var sleep=result("300026");act([cast("300026"),sleep]);set_status(snap,"300026");ar.update_state(snap);ck(fx.active.is_empty(),"same sleep group delayed to original successful impact")
	tick(1.01);ck(fx.active.size()==1 and fx.active[0].source_group==sleepkey,"exact future state layer at own target")
	set_status(snap,"300526");ar.update_state(snap);ck(fx.active.size()==1 and fx.active[0].source_group==sleepkey,"two real source IDs sharing group never double-draw")
	set_status(snap,"300076");ar.update_state(snap);ck(fx.active.is_empty(),"source NULL lockstone never borrows old unique stone artwork")
	act([cast("300075"),result("300075")]);set_status(snap,"300075");ar.update_state(snap);tick(1.04)
	ck(fx.active.filter(func(q):return q.source_group=="magic_300028_sta").size()==1,"same genuine native confusion layer")
	var force=ev("confusion_attack","300075","enemy2","enemy1",0);var dmg=ev("damage","attack","enemy2","enemy1",76);dmg.phase="confusion"
	ck(Plan.confusion_forced([force,dmg],0) and not Plan.confusion_forced([force,ev("damage","attack","enemy1","enemy2",76)],0),"new actual confusion only one own ordinary attack")
	ar.tips.clear();ar.play_events([force,dmg]);tick(.3)
	ck(motions.size()==1 and motions[0][0]=="enemy2" and motions[0][1]=="enemy1" and motions[0][2].ends_with("/401.c3") and ar.tips.any(func(q):return q.id=="enemy1" and q.text=="−76"),"true forced actor's original 401 and real damage only")
	set_status(snap);ar.update_state(snap);ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"expired state clears")
	for id in ["400306","400304"]:
		var false_result=result(id,false);var true_result=result(id)
		ck(Plan.conditional_result(id,false_result) and Plan.conditional_label(false_result)=="−125" and Plan.conditional_result(id,true_result) and Plan.conditional_label(true_result).contains("增伤15%"),"conditional labels only true simulator proof "+id)
		false_result.condition="confusion";ck(not Plan.conditional_result(id,false_result),"false condition proof rejected "+id)
		true_result.condition_met=false;ck(not Plan.conditional_result(id,true_result),"bonus cannot be claimed on unmet condition "+id)
	fx.audio.shutdown();ar.queue_free();await process_frame
	print("SINGLE_CONTROL_CONDITIONAL_FX ",JSON.stringify({"checks":checks,"errors":errors,"actual_original_missing":true,"scope":"original source recipes and actual body; isolated event fixtures and in-memory markers only for future exact status art"}))
	quit(0 if errors.is_empty() else 1)
