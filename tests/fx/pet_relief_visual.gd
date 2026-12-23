extends SceneTree
const Arena=preload("res://app/arena.gd")
const HUD=preload("res://app/battle_hud.gd")
const Book=preload("res://rules/rule_book.gd")
const Prog=preload("res://game/progression.gd")
const Sim=preload("res://game/battle_sim.gd")
class MockChooser extends Control:
	var enabled=true
	var count=0
	func available()->bool:return enabled
	func open()->void:count+=1
var checks={}
func ck(k,v):checks[k]=v
func pet(snap,id,typ,model,display,hp=200):
	var s=snap.duplicate(true)
	for u in s.units:
		if u.id=="pet1":
			u.source_type=typ;u.source_appearance=model;u.source_pet_id=id;u.name=display;u.hp=hp
			for key in ["starter_portrait_look","right_hand"]:u.erase(key)
	return s
func pet_ev(a,b,ua,ub,why="manual"):
	return {"kind":"pet_swap","skill":"relief","actor":"hero1","target":"pet1","previous_id":a,"new_id":b,"previous_appearance":ua,"new_appearance":ub,"reason":why}
func fire(ar,id,kind="damage"):
	ar.play_events([{"kind":"cast","skill":id,"actor":"pet1","target":"enemy1","rank":1},{"kind":kind,"skill":id,"actor":"pet1","target":"enemy1","rank":1,"stat":"incoming_damage","percent":10,"amount":2}])
func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(2);return
	var book=Book.new();book.setup();var g=Prog.new().setup(book);var sim=Sim.new().setup(book);sim.start(g.new_profile(),31)
	var s=pet(sim.snapshot(),"one","200110","monster_101","火云老道");s.actor="hero1"
	var ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.setup(args[0],{},s)
	var h=HUD.new();ar.add_child(h);h.setup(args[0]);var p=MockChooser.new();p.name="PetReliefPicker";h.add_child(p);h.sync(s,[],false);h.open_mode("assist")
	var b=h.get_node_or_null("CommandDetail").find_child("SummonPet",true,false)
	ck("original DDS title 召唤, trimmed 68x27 and all four states",b!=null and b.get_meta("source_stem","")=="replace" and b.get_meta("source_dimensions",Vector2.ZERO)==Vector2(68,27) and ["normal","emboss","click","unclick"].all(func(x):return h.image_for("replace"+x)!=null))
	ck("part of assist, no fake original sixth column",b!=null and h.sidebar.find_child("SummonPet",true,false)==null)
	ck("strict source shortcut, missing/alternate/duplicate is not hardwired",h.source_summon_hotkey and not HUD.summon_default_key("[SUMMON]\nKey=ALT,X") and not HUD.summon_default_key("[SUMMON]\nKey=ALT,C\nKey=ALT,C") and not HUD.summon_default_key("[OTHER]\nKey=ALT,C"))
	b.pressed.emit();ck("open picker does not itself swap",p.count==1 and ar.swaps_seen==0)
	var ev=InputEventKey.new();ev.pressed=true;ev.alt_pressed=true;ev.keycode=KEY_C;h._unhandled_key_input(ev)
	ck("ALT+C opens eligible chooser",p.count==2)
	p.enabled=false;h.open_relief();h._unhandled_key_input(ev);p.enabled=true;h.auto_on=true;h._unhandled_key_input(ev);h.auto_on=false;h.cast_lock=true;h._unhandled_key_input(ev);h.cast_lock=false
	ck("blocked modes cannot force chooser",p.count==2)
	var old=weakref(ar.actors.pet1);var stable=weakref(ar.actors.pet2);var oldfoot=ar.actors.pet1.position;var cc=ar.sk_fx.issued_sounds
	ar.update_state(pet(s,"one","200110","monster_101","火云老道",0))
	ck("defeated old pet has scheduled 330 and KO state",ar.flags.pet1.has("ko"))
	ar._pop("pet1","old-only",Color.WHITE);ar._pop("enemy1","other-target",Color.WHITE)
	var s2=pet(s,"two","211300","monster_443","孙悟空")
	ar.play_events([pet_ev("one","two","monster_101","monster_443","defeat")]);ar.update_state(s2)
	ck("authoritative same slot now different real body",ar.actor_sources.pet1=="monster_443" and ar.actors.pet1.unit_id=="monster_443" and ar.actors.pet1.info().path=="c3/monster/443/100.c3")
	ck("old node freed, neighbor unchanged",old.get_ref()==null and stable.get_ref()==ar.actors.pet2)
	ck("true body and original texture loaded",ar.loaded.pet1 and ar.actors.pet1.info().parts[0].path=="c3/monster/443/1" and ar.actors.pet1.info().parts[0].triangles>0)
	ck("same foot/side local facing left, no center teleport",ar.actors.pet1.position==oldfoot and ar.actors.pet1.look_dir==-1)
	ck("both proper names and defeat reason",ar.toast.contains("火云老道") and ar.toast.contains("孙悟空") and ar.toast.contains("倒下") and ar.last_swap.reason=="defeat")
	ck("old KO and old hit label cleared only for changed pet",not ar.flags.pet1.has("ko") and not ar.tips.any(func(x):return x.text=="old-only") and ar.tips.any(func(x):return x.text=="other-target"))
	for tw in get_processed_tweens():tw.custom_step(.4)
	ck("late old KO cannot knock down new owner",ar.actors.pet1.action=="idle" and not ar.flags.pet1.has("ko"))
	ck("no borrowed summoning stage FX or WAV",ar.sk_fx.issued_sounds==cc and ar.sk_fx.issued_fx==0)
	fire(ar,"6101342")
	ck("same slot can now play true 71-frame monkey motion",ar.actors.pet1.info().path=="c3/monster/443/975.c3" and ar.actors.pet1.info().frames==71)
	ar.play_events([pet_ev("two","one","monster_443","monster_101")]);ar.update_state(s)
	fire(ar,"6101374","debuff")
	ck("returned fire daoist never borrows preceding monkey clip",ar.actors.pet1.unit_id=="monster_101" and ar.toast.contains("950") and ar.actors.pet1.action=="idle")
	for tw in get_processed_tweens():tw.custom_step(1.23)
	ck("retired monkey cannot belatedly hit the target/restore a freed node",not ar.tips.any(func(x):return x.text=="−2"))
	ck("normal refresh does not reload model",ar.swaps_seen==2)
	ar.play_events([pet_ev("one","unreal","monster_101","monster_443")]);ar.update_state(s)
	ck("forged swap event without actual snapshot ignored",ar.swaps_seen==2 and ar.actors.pet1.unit_id=="monster_101")
	var s3=pet(s,"three","200110","monster_101","同种二号");var before=weakref(ar.actors.pet1)
	ar.play_events([pet_ev("one","three","monster_101","monster_101")]);ar.update_state(s3)
	ck("same species, different unique pet still retires old occupant",before.get_ref()==null and ar.last_swap.to=="three" and ar.last_swap.reason=="manual")
	var su=pet(s3,"missing","999999","monster_9999","外观未收齐")
	ar.update_state(su)
	ck("missing original shows separate honest placeholder, never previous pet",not ar.actors.pet1.visible and ar.actor_sources.pet1=="monster_9999" and not ar.loaded.pet1 and ar.toast.contains("缺本机外观"))
	ar.update_state(s2);ck("back from missing visual correctly restores counters",ar.loaded.pet1 and ar.missing_units==0)
	# Synthetic queue probes use original seat geometry, not supposed original summon art.
	var fx=ar.sk_fx;fx.clear_fx()
	fx._queue.assign([{"id":"test","ph":"hit","src":ar._chest("enemy1"),"dst":ar._chest("pet1"),"impact":{"contacts":[{"id":"pet1","pos":ar._chest("pet1")},{"id":"hero2","pos":ar._chest("hero2")}],"ground":(ar._foot("pet1")+ar._foot("hero2"))/2.}},{"id":"test","ph":"hit","src":ar._chest("pet1"),"dst":ar._chest("enemy2")},{"id":"test","ph":"hit","src":ar._chest("enemy1"),"dst":ar._chest("pet1")}])
	fx.retire_seat("pet1",ar._chest("pet1"),ar._foot("pet1"))
	ck("cancel outgoing stale bursts, drop departed target but retain other recipient",fx._queue.size()==1 and fx._queue[0].impact.contacts.size()==1 and fx._queue[0].impact.contacts[0].id=="hero2" and fx._queue[0].impact.ground.is_equal_approx(ar._foot("hero2")))
	fx.clear_fx()
	var snd=ar.sk_fx.audio.retirement_probes();ar.free()
	var deadline=Time.get_ticks_msec()+2500
	while snd.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<deadline:await process_frame
	print("RELIEF_VISUAL ",JSON.stringify(checks));quit(1 if false in checks.values() else 0)
