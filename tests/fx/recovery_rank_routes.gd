extends SceneTree
## Source rows and event-only regression: does not give a new player learned
## skills. Authentic learned action integration tested separately.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Roots=["200020","200024","200007","200032","200083"]
const Sounds={"200020":"sound/skill-pl-xlxj.wav","200024":"sound/skill-pl-yqxj.wav","200007":"sound/skill-pl-tfht.wav","200032":"sound/tskill-magic.wav","200083":"sound/skill-pl-xlxj.wav"}
var ar;var fx;var count=0;var errors=[]
func ck(ok:bool,label:String):
	count+=1
	if not ok:errors.append(label);printerr("RECOVERY_RANK_FX_FAIL ",label)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func marker(group:String):
	var im=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);im.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/test-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures[group]=ImageTexture.create_from_image(im)
func status(id:String,rank_:int,target:String)->Dictionary:
	var e={"kind":Plan.SUPPORT_KINDS[id],"skill":id,"actor":"hero1","target":target,"amount":50,"rank":rank_}
	if id in Plan.GRADED_STATUS:e.merge({"amount":Plan.GRADE_TURNS[rank_-1],"stat":Plan.SUPPORT_STATS[id],"percent":10,"refreshed":true},true)
	return e
func cast(id:String,rank_:int,target:String)->Dictionary:
	return {"kind":"cast","skill":id,"actor":"hero1","target":target,"amount":95,"rank":rank_,"source_route":fx.describe(id,rank_).duplicate(true)}
func expect_groups(id:String,grade:int)->Array:
	var s="" if grade<=2 else "_"+str(mini(5,ceili(float(grade)/2.)))
	if id=="200032":return ["magic_200032"+s,"magic_200032"]
	if id=="200007":return ["magic_fz_discharge"+s,"magic_200007_screen"+s,"magic_200007"+s]
	return ["magic_zl_discharge"+s,"magic_200024"+s if id=="200024" else "magic_200020"+s]
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	for id in Roots:
		for grade in range(1,13):
			var route=fx.describe(id,grade);var names=expect_groups(id,grade)
			ck(route.groups.map(func(q):return q.name)==names and route.sounds.attack==Sounds[id] and int(route.actions.uAtkAction)==612 and int(route.actions.uAtkDelay)==1800 and int(route.actions.uHitCount)==1,"%s %d original exact grade onset/cast/hit/audio"%[id,grade])
			var c=cast(id,grade,"hero2");var st=status(id,grade,"hero2")
			var p=Plan.plan([c,st],0,route.actions,ar._chest,ar._foot)
			ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==["hero2"] and p.effect_time=={1:1.8},"%s %d exactly one actual rank-matched outcome"%[id,grade])
			if grade>1:
				var wrong=st.duplicate(true);wrong.rank=1
				ck(Plan.plan([c,wrong],0,route.actions,ar._chest,ar._foot).effect_time.is_empty(),"%s %d refuses lower result rank merge"%[id,grade])
			if id in Plan.GRADED_STATUS:
				var v=ar.graded_status.get(id+":"+str(grade),{})
				ck(v.get("state",{}).get("name")==Plan.GRADED_STATUS[id][0] and (not v.has("event") if id=="200007" else v.event.name=="magic_200024"),"%s %d independently verified original state/event row"%[id,grade])
	ck(Plan.plan([cast("200024",89,"hero2"),{"kind":"buff","skill":"200024","actor":"hero1","target":"hero2","amount":5,"rank":89,"stat":"heal_over_time","percent":18}],0,fx.describe("200024",89).actions,ar._chest,ar._foot).is_empty(),"special original grades not accepted as ordinary learned cast")
	ck(ar.graded_status.keys().filter(func(k):return str(k).get_slice(":",0) in ["200007","200024","200083"]).size()==36,"all 36 ordinary state rows individually validated, special grade records not admitted")
	# Authentic source group discovery does not mean rendering exists.
	ck(Roots.all(func(id):return expect_groups(id,12).all(func(q):return not fx.groups.get(q,{}).has("src"))),"all selected XII cast/hit groups presently absent")
	# I and II actually share all media; still require a genuine II source
	# row, not a fallback when the exact local recipe isn't present.
	var grade_two=cast("200020",2,"hero2");var two_recipe=fx.routes["200020:2"]
	fx.routes.erase("200020:2")
	ar.play_events([grade_two,status("200020",2,"hero2")])
	ck(ar.toast.contains("本阶缓存缺失或不匹配") and fx._queue.filter(func(q):return str(q.id)=="200020").is_empty(),"missing exact II source must not borrow identical I recipe")
	fx.routes["200020:2"]=two_recipe;tick(3.);ar.tips.clear();fx.clear_fx()
	var stale=cast("200020",12,"hero2");stale.source_route=fx.describe("200020",1)
	var old=fx.issued_fx;ar.play_events([stale,status("200020",12,"hero2")])
	ck(ar.toast.contains("本阶缓存缺失或不匹配") and fx.issued_fx==old,"source mismatch never borrows lower-grade art even if present")
	tick(3.);ar.tips.clear();fx.clear_fx()
	var snd=fx.issued_sounds;ar.play_events([cast("200020",12,"hero2"),status("200020",12,"hero2")])
	ck(ar.toast.contains("12阶") and ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音"),"exact XII heal media gap and grade exposed")
	tick(1.82);ck(ar.tips.map(func(q):return q.text)==["+50"] and fx.issued_sounds==snd,"actual heal label once despite unavailable native art")
	tick(3.);ar.tips.clear();fx.clear_fx()
	var actor=snap.units.filter(func(u):return u.id=="hero2")[0]
	var original=ar.actors.hero2
	actor.hp=0;ar.update_state(snap);tick(.26);ck(ar.flags.hero2.has("ko"),"true same source model dead fixture for grade-XII revive")
	snd=fx.issued_sounds
	ar.play_events([cast("200032",12,"hero2"),status("200032",12,"hero2")]);actor.hp=50;ar.update_state(snap)
	ck(ar.toast.contains("12阶") and ar.toast.contains("缺2组原演出") and not ar.toast.contains("缺原音") and fx.issued_sounds==snd+1,"XII revive: original TSkill audio available, source cast and hit missing, no substitution")
	tick(1.82);ck(ar.actors.hero2==original and not ar.flags.hero2.has("ko") and ar.actors.hero2.action=="idle" and ar.tips.map(func(q):return q.text)==["复起 +50"],"grade-XII true event still restores the original body, not invented resurrection motion")
	tick(3.);ar.tips.clear();fx.clear_fx()
	# Probes below are intentional synthetic routing markers, not original assets.
	marker("buff_607");marker("buff_624");marker("magic_200024")
	actor.school_support_status={"200007":{"turns":5,"percent":20,"rank":12}}
	ar.play_events([cast("200007",12,"hero2"),status("200007",12,"hero2")]);ar.update_state(snap)
	ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),"exact grade-XII protection layer delayed until committed original impact")
	tick(1.82);ck(fx.active.size()==1 and fx.active[0].source_group=="buff_607","future verified grade-XII protection layer, exact original group")
	actor.school_support_status["200007"].turns=0;ar.update_state(snap);ck(fx.active.is_empty(),"true grade-XII protective expiration")
	actor.school_support_status={"200024":{"turns":1,"percent":18,"rank":12},"200083":{"turns":2,"percent":10,"rank":5}}
	ar.update_state(snap);ck(fx.active.size()==1 and fx.active[0].source_group=="buff_624","same original status group dedup across distinct grade-XII/V true states")
	actor.school_support_status.erase("200024");ar.update_state(snap);ck(fx.active.size()==1,"remaining other grade status retains original group")
	actor.school_support_status.clear();ar.update_state(snap);ck(fx.active.is_empty(),"all high-grade actual states absent")
	var heal={"kind":"heal","skill":"200024","actor":"old-actor","target":"hero2","amount":119,"phase":"tick","rank":12}
	tick(3.);ar.tips.clear();fx.clear_fx();var action=fx.last_action;snd=fx.issued_sounds
	ar.play_events([heal]);tick(.16)
	ck(fx.active.size()==1 and fx.active[0].source_group=="magic_200024" and fx.active[0].pos==ar._chest("hero2") and ar.tips.map(func(q):return q.text)==["玉清 +119"] and fx.last_action==action and fx.issued_sounds==snd,"XII actual recovery tick uses exact original status event group, not magic_200024_5 or recast")
	tick(3.);ar.tips.clear();fx.clear_fx();ar.graded_status.erase("200024:12");var issued=fx.issued_fx
	ar.play_events([heal]);tick(.16)
	ck(fx.issued_fx==issued and ar.tips.map(func(q):return q.text)==["玉清 +119"],"missing actual XII state row cannot use rank-I periodic proof")
	var invalid=heal.duplicate(true);invalid.rank=89;tick(3.);ar.tips.clear();fx.clear_fx();ar.play_events([invalid]);tick(.16)
	ck(fx.issued_fx==issued,"unsupported special grade never receives ordinary original art")
	ar.free();print("RECOVERY_RANK_NATIVE_FX ",JSON.stringify({"checks":count,"errors":errors,"scope":"exact original ordinary grade rows & isolated actual-rank fixtures; synthetic probes only for future missing group routing"}));quit(0 if errors.is_empty() else 1)
