extends SceneTree
## Proven original I–XII presentation equivalence, isolated outcomes only.
## Actual high-rank learning is verified separately by the mechanism host.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var n=0;var errors=[]
func ck(ok:bool,s:String):
	n+=1
	if not ok:errors.append(s);printerr("LATE_RANK_FX_FAIL ",s)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,a:String,v:String,amount:int)->Dictionary:return {"kind":k,"skill":id,"actor":a,"target":v,"amount":amount}
func cast(id:String,mp:int)->Dictionary:
	var x=ev("cast",id,"hero1","enemy2",mp);x.rank=12;x.source_route=fx.describe(id,12).duplicate(true)
	if id in ["100007","600007"]:x.merge({"main_pet_id":"pet1","main_pet_key":"main-fixture","main_pet_uid":"birth-fixture","main_pet_appearance":"monster_101","main_pet_stars":0,"target_count":2,"assist_actor":"pet1" if id=="100007" else "hero1"})
	return x
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot()
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"main-fixture","assist_uid":"birth-fixture","assist_stars":0},true);u.erase("starter_portrait_look")
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	for id in ["100007","600007","600003"]:
		ck(not fx.describe(id,1).is_empty() and range(1,13).all(func(r):return fx.describe(id,r)==fx.describe(id,1)),"all twelve genuinely recovered original route actions/sounds/groups are exact, not guessed "+id)
	var base_fx=fx.issued_fx;var base_snd=fx.issued_sounds
	var beast=[cast("100007",180),ev("damage","100007","pet1","enemy2",91),ev("damage","100007","pet1","enemy1",84)]
	ar.play_events(beast);var q=fx._queue.filter(func(x):return str(x.id)=="100007" and x.ph=="hit")
	ck(q.size()==2 and q.all(func(x):return int(x.level)==12 and x.impact.contacts.size()==2) and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,2.3) and ar.toast.contains("12阶") and ar.toast.contains("缺3组原演出") and ar.actors.hero1.action=="source:641","explicit true rank12 beast original route, true two targets, honest missing phases")
	tick(1.83);ck(ar.actors.pet1.info().path.ends_with("monster/101/401.c3") and ar.actors.pet1.action=="source:401" and fx.issued_fx==base_fx+3 and ar.tips.is_empty(),"source rank12 real original screen/first target particles and true main body's own 401")
	tick(.5);ck(fx.issued_fx==base_fx+5 and fx.issued_sounds==base_snd and ar.tips.map(func(x):return x.text)==["−91","−84"],"two true numeric results, original two visual beats only, no fake raw sound")
	tick(4.);ar.tips.clear();fx.clear_fx();ar.actors.pet1.set_action("idle")
	base_fx=fx.issued_fx;base_snd=fx.issued_sounds
	var shadows=[cast("600007",180),ev("damage","600007","hero1","enemy2",88),ev("damage","600007","hero1","enemy1",93)]
	ar.play_events(shadows);tick(.02)
	ck(ar.toast.contains("12阶") and ar.actors.hero1.action=="source:903" and ar.actors.pet1.action=="idle" and fx.issued_fx==base_fx+1 and fx.issued_sounds==base_snd+1 and fx.active[0].source_group=="100knife1_conjure" and fx.audio.last_ref.to_lower()=="sound/skill-byzr.wav","actual rank12 shadow original graphic/sound and own caster; no borrowed primary motion")
	ck(ar.tips.map(func(x):return x.text)==["−88","−93"],"only two true rank12 numeric results despite three original raw beats")
	tick(4.);ar.tips.clear();fx.clear_fx()
	base_fx=fx.issued_fx;base_snd=fx.issued_sounds
	var heal=ev("heal","600003","hero1","hero1",69);heal.phase="drain";heal.actual_initial_loss=460
	ar.play_events([cast("600003",250),ev("damage","600003","hero1","enemy2",460),heal]);tick(.02)
	ck(ar.toast.contains("12阶") and ar.actors.hero1.action=="source:401" and fx.active.size()==1 and fx.active[0].source_group=="bloodknife" and fx.active[0].pos==ar._chest("enemy2") and fx.issued_fx==base_fx+1 and fx.issued_sounds==base_snd+1 and fx.audio.last_ref.to_lower()=="sound/skill-xixue.wav","actual rank12 original drain complete available group/true original own sound, no self-attack graphic")
	ck(ar.tips.map(func(x):return x.text)==["−460","饮血 +69"],"rank12 actual single target loss plus true own 69 heal only")
	tick(4.);ar.tips.clear();fx.clear_fx();ar.actors.hero1.set_action("idle");base_fx=fx.issued_fx;base_snd=fx.issued_sounds
	var bad=beast.duplicate(true);bad[0].source_route.actions.uHitCount="9";ar.play_events(bad);tick(2.4)
	ck(ar.toast.contains("本阶缓存缺失或不匹配") and ar.actors.hero1.action=="idle" and ar.actors.pet1.action=="idle" and fx.issued_fx==base_fx and fx.issued_sounds==base_snd,"malformed rank12 provenance cannot substitute any lower or wrong route")
	ar.free();print("LATE_SCHOOL_NATIVE_RANK_FX ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual all 36 original source presentation ranks, rank12 isolated outcome fixtures; no claim of actual high-rank learning yet"}));quit(0 if errors.is_empty() else 1)
