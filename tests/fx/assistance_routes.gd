extends SceneTree
## Actual source art and native actors; explicit isolated presentation event fixture.
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var count=0;var errors=[];var receipt={}
func ck(ok:bool,name_:String):
	count+=1
	if not ok:errors.append(name_);printerr("ASSIST_FX_FAIL ",name_)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func make_cast(id:String)->Dictionary:return {"kind":"cast","skill":id,"actor":"hero1","target":"enemy3","amount":18,"rank":1,"main_pet_id":"pet1","main_pet_key":"known-main","main_pet_uid":"original-birth-fixture","main_pet_appearance":"monster_101","main_pet_stars":10,"target_count":3,"source_route":fx.describe(id).duplicate(true)}
func ev(k:String,id:String,who:String,tar:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":tar,"amount":n}
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),91)
	var snap=sim.snapshot();var enemy3={}
	for u in snap.units:
		if u.id=="pet1":u.merge({"source_type":"200110","source_appearance":"monster_101","source_pet_id":"known-main","assist_uid":"original-birth-fixture","assist_stars":10},true);u.erase("starter_portrait_look")
		if u.id=="enemy2":enemy3=u.duplicate(true);enemy3.merge({"id":"enemy3","source_type":"211300","source_appearance":"monster_443","name":"原孙悟空表现夹具"},true)
	snap.units.append(enemy3)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	ck(ar.loaded.hero1 and ar.loaded.pet1 and ar.loaded.enemy3,"true original caster, main pet and third opponent bodies")
	var w=fx.describe("100007");var sh=fx.describe("600007")
	ck(w.groups.map(func(q):return q.name)==["shhill_raw","shhill_scre","shhill_all","shhill_floor","shhill_si"] and int(w.actions.uAtkAction)==641 and int(w.actions.uHitCount)==2 and int(w.actions.uHitInterval)==500 and w.sounds.is_empty(),"actual source beast attack group and original two-beat timing")
	ck(sh.groups.map(func(q):return q.name)==["100knife1_conjure","shadowkill"] and int(sh.actions.bHasAtk)==0 and int(sh.actions.uIntoneAction)==903 and int(sh.actions.uHitCount)==3 and int(sh.actions.uHitInterval)==0 and sh.sounds.intone=="sound/skill-byzr.wav","actual equal-time shadow beats, never use disabled 401 field")
	var e=[make_cast("100007"),ev("damage","100007","pet1","enemy3",67),ev("damage","100007","pet1","enemy2",58),ev("defeat","100007","pet1","enemy2",0),ev("damage","100007","pet1","enemy1",72),ev("damage","100007","hero1","enemy3",974),ev("damage","100007","pet2","enemy1",333),ev("damage","100007","pet1","enemy1",72)]
	var p=Plan.plan(e,0,w.actions,ar._chest,ar._foot)
	ck(Plan.star_owner(ar.source_state,ar.actor_sources,e[0]) and p.pulses.size()==2 and p.pulses[0].contacts.map(func(q):return q.id)==["enemy3","enemy2","enemy1"] and p.pulses[1].contacts.map(func(q):return q.id)==["enemy3","enemy1"] and p.effect_time=={1:2.3,2:1.8,4:2.3},"true own pet defeats one; no other actor or duplicate and no ghost second hit")
	var snd=fx.issued_sounds;var start=fx.issued_fx
	ar.play_events(e)
	ck(ar.actors.hero1.action=="source:641" and ar.actors.hero1.info().path.ends_with("/641.c3") and ar.actors.pet1.action=="idle" and fx.active.size()==1 and fx.active[0].source_group=="shhill_scre" and ar.toast.contains("缺3组原演出"),"actual caster and real native screen group with honest omissions")
	tick(1.79);ck(ar.tips.is_empty() and ar.actors.pet1.action=="idle" and fx.issued_fx-start==1,"no early made-up pet hit")
	tick(.03)
	ck(ar.actors.pet1.action=="source:401" and ar.actors.pet1.info().path.ends_with("monster/101/401.c3") and fx.issued_fx-start==4 and ar.tips.map(func(q):return q.text)==["−58"],"own pet native 401 local synchronized one actual defeated recipient")
	tick(.49)
	ck(fx.issued_fx-start==6 and ar.tips.map(func(q):return q.text)==["−58","−67","−72"] and fx.issued_sounds==snd,"actual source screen and 5 native target art calls, exactly three numeric results")
	receipt.beast={"visible_group_calls":fx.issued_fx-start,"native_pet_action":ar.actors.pet1.info().path,"native_caster_action":ar.actors.hero1.info().path,"results":ar.tips.map(func(q):return q.text)}
	tick(5.);fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle")
	var f=[make_cast("600007"),ev("damage","600007","hero1","enemy3",35),ev("damage","600007","hero1","enemy2",38),ev("damage","600007","hero1","enemy1",31),ev("damage","600007","pet1","enemy1",999)]
	var pp=Plan.plan(f,0,sh.actions,ar._chest,ar._foot)
	ck(pp.motions==[{"at":0.0,"code":903}] and pp.pulses.size()==3 and pp.pulses.all(func(q):return q.contacts.size()==3) and pp.effect_time.size()==3,"shadow only actual hero damage and three original visual beats at same time")
	start=fx.issued_fx;snd=fx.issued_sounds;ar.play_events(f);tick(.02)
	ck(ar.actors.hero1.action=="source:903" and ar.actors.hero1.info().path.ends_with("/903.c3") and ar.actors.pet1.action=="idle" and fx.issued_fx-start==1 and fx.issued_sounds-snd==1 and fx.active[0].source_group=="100knife1_conjure","exact real shadow caster group and original WAV, no pet extra motion")
	ck(ar.tips.map(func(q):return q.text)==["−35","−38","−31"] and ar.toast.contains("缺1组原演出"),"three real outcomes despite original three beats; missing shadow hit explicitly disclosed")
	receipt.shadow={"visible_group_calls":fx.issued_fx-start,"source_sound":fx.audio.last_ref,"native_caster_action":ar.actors.hero1.info().path,"results":ar.tips.map(func(q):return q.text)}
	tick(5.);fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle");start=fx.issued_fx;snd=fx.issued_sounds
	var bad=f.duplicate(true);bad[0].main_pet_uid="different-individual";ar.play_events(bad);tick(.02)
	ck(ar.actors.hero1.action=="idle" and ar.actors.pet1.action=="idle" and fx.issued_fx==start and fx.issued_sounds==snd and ar.toast.contains("主将原个体、星级或外观不匹配"),"wrong individual never substitutes original effect or sound")
	tick(5.);fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle")
	var no_route=e.duplicate(true);no_route[0].erase("source_route");ar.play_events(no_route);tick(.02)
	ck(fx.issued_fx==start and ar.actors.hero1.action=="idle" and ar.actors.pet1.action=="idle" and ar.toast.contains("本阶缓存缺失或不匹配"),"unproven original cast cannot trigger any source action or graphic")
	tick(4.);fx.clear_fx();ar.tips.clear();ar.actors.hero1.set_action("idle");ar.actors.pet1.set_action("idle")
	ar.play_events(e);var swap=snap.duplicate(true)
	for u in swap.units:
		if u.id=="pet1":u.source_pet_id="different-pet";u.assist_uid="different-birth"
	ar.update_state(swap);tick(1.9)
	ck(ar.actors.pet1.action=="idle" and not Plan.star_owner(ar.source_state,ar.actor_sources,e[0]),"same species replacement does not replay departed main pet's late attack clip")
	ar.free();print("ASSISTANCE_FX ",JSON.stringify({"checks":count,"errors":errors,"facts":receipt,"scope":"actual native assets and bodies; isolated committed-event presentation fixtures only"}));quit(1 if not errors.is_empty() else 0)
