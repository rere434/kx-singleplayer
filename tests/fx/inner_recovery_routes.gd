extends SceneTree
## Actual native bodies and source recipes; explicit isolated action outcome fixtures.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
const Plan=preload("res://fx/source_party_cast.gd")
var ar;var fx;var count=0;var errors=[];var got=[]
func ck(ok:bool,n:String):
	count+=1
	if not ok:errors.append(n);printerr("INNER_RECOVERY_FAIL ",n)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func cast(id:String,target:String,num:int)->Dictionary:
	return {"kind":"cast","skill":id,"actor":"pet1","target":target,"amount":num,"rank":1,"core_source_type":"200110","core_actor_appearance":"monster_101","source_route":fx.describe(id).duplicate(true)}
func ev(k:String,id:String,who:String,target:String,num:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":target,"amount":num}
func hp(s:Dictionary,id:String,num:int):
	for u in s.units:
		if u.id==id:u.hp=num
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();snap.actor="pet1"
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"fixture-actual"},true);u.erase("starter_portrait_look")
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	var hud=HUD.new();ar.add_child(hud);hud.setup(a[0]);hud.sync(snap,[{"id":"6197191","name":"复生","cost":1500,"enabled":true}],false);ar.target_picked.connect(func(id):got.append(id))
	var revive=fx.describe("6197191");var clean=fx.describe("6197196")
	ck(revive.groups.is_empty() and revive.sounds.is_empty() and int(revive.actions.uAtkAction)==901 and int(revive.actions.uAtkDelay)==1800 and int(revive.actions.uHitCount)==1,"actual active revival source is silent and has no original groups")
	ck(clean.groups.map(func(q):return q.name)==["magic_fz_discharge","eud_removebad"] and clean.sounds.is_empty() and int(clean.actions.uAtkAction)==901 and int(clean.actions.uAtkDelay)==1800 and int(clean.actions.uHitCount)==1 and clean.groups.all(func(q):return fx.groups.get(q.name,{}).get("status")=="source_group_missing"),"actual cleanser source original two missing groups and no native sound")
	var dead=snap.duplicate(true);hp(dead,"hero2",0);hp(dead,"enemy1",0);ar.update_state(dead)
	var same=ar.actors.hero2;var gen=ar._seat_generation.hero2;var orig=same.unit_id
	hud.arm("6197191");ar.show_legal_targets(["hero2","enemy1","hero1"])
	ck(ar._target_at(ar._foot("hero2"))=="hero2" and ar._target_at(ar._foot("enemy1"))=="" and ar._target_at(ar._foot("hero1"))=="","active pet revive can only pick real legal fallen friend, not live/hostile")
	var click=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.position=ar._foot("hero2");ar._gui_input(click);ck(got==["hero2"],"actual stage input handler resolves fallen friendly")
	var result=ev("revive","6197191","pet1","hero2",320);result.phase="core_active_revive"
	var e=[cast("6197191","hero2",1500),result]
	var c=Plan.contacts(e,0,revive.actions,ar._chest,ar._foot)
	ck(c.pulses.size()==1 and c.pulses[0].contacts.map(func(q):return q.id)==["hero2"] and c.effect_time=={1:1.8},"unique true source active revive one contact")
	ar.play_events(e)
	ck(ar.actors.pet1.action=="source:901" and ar.actors.pet1.info().path.ends_with("monster/101/901.c3") and fx.issued_fx==0 and fx.issued_sounds==0 and ar.toast.contains("原表无命中组") and not ar.toast.contains("缺1组"),"actual original own animal cast, native null group not mistaken for missing")
	var alive=dead.duplicate(true);hp(alive,"hero2",320);ar.update_state(alive);tick(1.81)
	ck(ar.actors.hero2==same and same.unit_id==orig and same.action=="idle" and ar._seat_generation.hero2==gen+1 and not ar.flags.hero2.has("ko") and ar.tips.map(func(t):return t.text)==["复生 +320"],"actual same hero body resumes without stale KO, one delayed true result")
	tick(4.);ar.tips.clear();fx.clear_fx()
	var cleaned=ev("cleanse","6197196","pet1","hero1",2);cleaned.phase="core_cleanse";cleaned.removed=["sleep","internal_injury"]
	var ce=[cast("6197196","hero1",1000),cleaned]
	ar.play_events(ce);tick(1.81)
	ck(ar.toast.contains("解除不良") and ar.toast.contains("缺2组原演出") and not ar.toast.contains("缺原音") and ar.tips.map(func(t):return t.text)==["解除2项不良状态"] and ar.tips[0].id=="hero1" and fx.issued_fx==0 and fx.issued_sounds==0,"actual pet cleanse own route, one result and no substitute")
	tick(4.);ar.tips.clear();fx.clear_fx();cleaned.amount=0;cleaned.removed=[];ar.play_events(ce);tick(1.81)
	ck(ar.tips.map(func(t):return t.text)==["无不良状态"],"legitimate zero-cleanse payment can still show actual zero result")
	cleaned.amount=1;ck(not Plan.core_active_result("6197196",cleaned),"bad removal count cannot fabricate result")
	tick(3.);ar.tips.clear();fx.clear_fx();ar.actors.pet1.set_action("idle")
	var ox=ar.actors.pet1;var op=ox.position;var before=ar._seat_generation.pet1
	var auto=ev("revive","6197197","pet1","pet1",200);auto.merge({"phase":"core_auto_revive","core_source_type":"200110","core_actor_appearance":"monster_101","core_pet_key":"fixture-actual"})
	var ao=[ev("damage","attack","enemy1","pet1",900),ev("defeat","attack","enemy1","pet1",0),auto]
	ck(Plan.auto_revive_result(ar.source_state,ar.actor_sources,ao,2),"real same-actor passive receipt must follow actual defeat")
	ar.play_events(ao);var revived=alive.duplicate(true);hp(revived,"pet1",200);ar.update_state(revived);tick(.4)
	ck(ar.actors.pet1==ox and ox.position==op and ar._seat_generation.pet1==before and not ar.flags.pet1.has("ko") and ar.tips.map(func(t):return t.text)==["−900","自动复活 +200"] and fx.issued_fx==0 and fx.issued_sounds==0,"same-action true revival does not fabricate corpse/replacement or raw passive motion/sound")
	tick(4.);ar.tips.clear();fx.clear_fx();ar.play_events([auto]);tick(.4)
	ck(ar.tips.is_empty(),"forged passive revive missing actual defeat cannot show")
	var wrong=ao.duplicate(true);wrong[2].core_pet_key="other-pet";ck(not Plan.auto_revive_result(ar.source_state,ar.actor_sources,wrong,2),"other individual's receipt refused")
	var reg=ev("heal","6198076","pet1","pet1",95);reg.phase="core_regen";ar.play_events([reg]);tick(.16)
	ck(ar.tips.map(func(t):return t.text)==["内丹回复 +95"] and fx.issued_fx==0 and fx.issued_sounds==0,"actual passive recovery just positive result")
	tick(4.);ar.tips.clear();reg.amount=0;ar.play_events([reg]);tick(.16);ck(ar.tips.is_empty(),"zero nonexistent regen not fabricated")
	var dodge=ev("evade","6197200","enemy1","pet1",0);dodge.incoming_skill="attack";dodge.chance=5
	ar.play_events([dodge]);tick(.16)
	ck(ar.tips.map(func(t):return t.text)==["闪避"] and ar.tips[0].id=="pet1" and fx.issued_fx==0 and fx.issued_sounds==0,"real passive evade result only no substitute damage, FX or audio")
	ar.free();print("INNER_RECOVERY_FX ",JSON.stringify({"checks":count,"errors":errors,"scope":"actual native bodies and rows; isolated visual state events only"}));quit(1 if not errors.is_empty() else 0)
