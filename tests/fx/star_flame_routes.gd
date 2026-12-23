extends SceneTree
## Real native bodies/source routes, isolated outcomes; never invent missing groups.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[];var fact={}
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("STAR_FLAME_FX_FAIL ",t)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func e(k:String,id:String,from:String,to:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":from,"target":to,"amount":n}
func cast(id:String,who:String)->Dictionary:
	var out=e("cast",id,"hero1",who,18);out.rank=1;out.source_route=fx.describe(id).duplicate(true)
	if id=="500052":out.merge({"main_pet_id":"pet1","main_pet_key":"actual-key-fixture","main_pet_uid":"birth-fixture","main_pet_appearance":"monster_101","main_pet_stars":10,"target_count":3,"assist_actor":"pet1"})
	return out
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),91)
	var snap=sim.snapshot();var extra={}
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"actual-key-fixture","assist_uid":"birth-fixture","assist_stars":10},true);u.erase("starter_portrait_look")
		if u.id=="enemy2":extra=u.duplicate(true);extra.merge({"id":"enemy3","source_type":"211300","source_appearance":"monster_443","name":"孙悟空原身路由夹具"},true)
	snap.units.append(extra);ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	var flame=fx.describe("200640");var shadow=fx.describe("500052")
	ck(flame.groups.map(func(q):return q.name)==["magic_cd_discharge","magic_200640_screen","magic_200640"] and int(flame.actions.uAtkAction)==612 and int(flame.actions.uAtkDelay)==1800 and int(flame.actions.uHitCount)==1 and flame.sounds.attack=="sound/skill-pl-xyfm.wav","actual exact flame source one visual hit and original sound reference")
	ck(shadow.groups.map(func(q):return q.name)==["charharb","surfcond_lower","surfcond_screen","moonattack","moon_hit","backtrack"] and int(shadow.actions.uIntoneAction)==901 and int(shadow.actions.uAtkAction)==610 and int(shadow.actions.uBackAction)==752 and int(shadow.actions.uHitCount)==3 and int(shadow.actions.uHitInterval)==1800 and int(shadow.actions.uFlyIndex)==2 and shadow.sounds.is_empty(),"actual precise moon source routes/three beats/flight/return/no source sound")
	ck(ar.native_flight_refs.get("2",[])==["charharb_arrow"] and ar.native_flight_refs.get("1",[])==["fly_kulou"],"actual original flyeffect index2/1 direct groups; trajectory not inferred")
	var before=fx.issued_fx;var snd=fx.issued_sounds
	var f=[cast("200640","enemy2"),e("damage","200640","hero1","enemy2",61),e("damage","200640","hero1","enemy1",56)]
	var p=Plan.plan(f,0,flame.actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(c):return c.id)==["enemy2","enemy1"] and p.effect_time=={1:1.8,2:1.8},"two actual targets one flame visual beat")
	var only=[f[0],f[1]];ck(Plan.plan(only,0,flame.actions,ar._chest,ar._foot).pulses[0].contacts.size()==1,"one legal target only stays one, no inferred area")
	ar.play_events(f)
	ck(ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原音") and (ar.actors.hero1.action=="source:612" if ar.actors.hero1.has_source_action(612) else ar.toast.contains("缺动作612")),"true flame native body or explicit missing")
	tick(1.79);ck(ar.tips.is_empty() and fx.issued_fx==before,"no prematurely invented flame impact")
	tick(.03);ck(ar.tips.map(func(q):return q.text)==["−61","−56"] and fx.issued_sounds==snd and fx.issued_fx==before,"two actual flame losses despite absent original groups/audio")
	tick(4.);ar.tips.clear();fx.clear_fx();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle")
	var moon=[cast("500052","enemy3"),e("damage","500052","pet1","enemy3",94),e("damage","500052","pet1","enemy2",72),e("defeat","500052","pet1","enemy2",0),e("damage","500052","pet1","enemy1",80),e("damage","500052","hero1","enemy1",999),e("damage","500052","pet2","enemy1",999)]
	p=Plan.plan(moon,0,shadow.actions,ar._chest,ar._foot)
	ck(Plan.star_owner(ar.source_state,ar.actor_sources,moon[0]) and p.pulses.size()==3 and p.pulses[0].contacts.map(func(c):return c.id)==["enemy3","enemy2","enemy1"] and p.pulses[1].contacts.map(func(c):return c.id)==["enemy3","enemy1"] and p.pulses[2].contacts.map(func(c):return c.id)==["enemy3","enemy1"] and is_equal_approx(p.effect_time[1],5.6) and is_equal_approx(p.effect_time[2],2.) and is_equal_approx(p.effect_time[4],5.6),"true primary pet hits one time numerically, 3 source beats and no later ghost receiver")
	ar.play_events(moon)
	ck(ar.actors.hero1.info().path.ends_with("/610.c3") and ar.toast.contains("缺6组原演出") and ar.toast.contains("原飞行组未接：charharb_arrow（原组缺）"),"source exact zero-delay 901→610 attack pose, missing 6 groups/flight; no replacement spell")
	tick(1.99);ck(ar.actors.pet1.action=="idle" and ar.tips.is_empty(),"no early primary pet motion")
	tick(.03);ck(ar.actors.pet1.action=="source:401" and ar.actors.pet1.info().path.ends_with("monster/101/401.c3") and ar.tips.map(func(q):return q.text)==["−72"],"contributor's own original 401 at first original beat, one numeric loss for defeated enemy")
	tick(1.8);ck(ar.tips.filter(func(q):return q.text in ["−94","−80"]).is_empty(),"middle visual beat does not replay true HP result")
	tick(1.8);ck(ar.tips.filter(func(q):return q.text in ["−94","−80"]).map(func(q):return q.text)==["−94","−80"] and fx.issued_sounds==snd and fx.issued_fx==before,"third raw beat displays actual survivor HP only once; no invented art/audio")
	fact={"native_primary_pet_clip":"monster/101/401.c3","primary_timing":[2.,3.8,5.6],"flame_timing":1.8,"native_expected_missing":["magic_cd_discharge","magic_200640_screen","magic_200640","charharb","surfcond_lower","surfcond_screen","moonattack","moon_hit","backtrack"]}
	tick(5.);ar.tips.clear();fx.clear_fx();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle")
	var fake=moon.duplicate(true);fake[0].main_pet_uid="different";ar.play_events(fake);tick(2.01)
	ck(ar.actors.hero1.action=="idle" and ar.actors.pet1.action=="idle" and ar.toast.contains("主将原个体、星级或外观不匹配"),"incorrect contributor identity never triggers native source graphics/actor")
	ar.play_events([cast("200082","enemy1")]);tick(2.01);ck(ar.actors.hero1.action=="idle" and fx.issued_fx==before and fx.issued_sounds==snd,"reward passive raw MagicType stub never triggers spurious active effects")
	ar.free();print("STAR_FLAME_FX ",JSON.stringify({"checks":checks,"errors":errors,"facts":fact,"scope":"real original actors/exact missing source references, isolated visual outcomes"}));quit(0 if errors.is_empty() else 1)
