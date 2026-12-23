extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,t:String):
	checks+=1
	if not ok:errors.append(t);printerr("LASTING_FX_FAIL ",t)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func e(k:String,id:String,who:String,dst:String,n:int)->Dictionary:return {"kind":k,"skill":id,"actor":who,"target":dst,"amount":n}
func cast(id:String,who:String)->Dictionary:
	var x=e("cast",id,"hero1",who,1);x.rank=1;x.source_route=fx.describe(id).duplicate(true);return x
func state(snap:Dictionary,who:String,id:String,n:int)->void:
	for u in snap.units:
		if u.id!=who:continue
		u.school_support_status={id:{"turns":n,"percent":5 if id=="400001" else 18}} if n>0 else {}
func mark(group:String):
	# Explicit synthetic 8x8 temporary marker; never shipped or called raw art.
	var img=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);img.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/test-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures[group]=ImageTexture.create_from_image(img)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	ck(ar.control_refs["400001"].name=="buff_542" and ar.control_refs["200024"].name=="buff_624" and ar.injury_event_ref.name=="beat_300" and ar.hot_event_ref.name=="magic_200024","real independent original status versus event groups")
	ck(["buff_542","buff_624","beat_300","magic_200024"].all(func(k):return not fx.groups.get(k,{}).has("src")),"hard real native material absence; no approximations")
	mark("buff_542");mark("buff_624")
	var wound=e("debuff","400001","hero1","enemy2",3);wound.merge({"stat":"internal_injury","damage_per_turn":10,"refreshed":true})
	ar.play_events([cast("400001","enemy2"),e("damage","400001","hero1","enemy2",200),wound]);state(snap,"enemy2","400001",3);ar.update_state(snap)
	ck(fx.active.filter(func(x):return x.has("status_key")).is_empty(),"no status art before true first injury beat")
	tick(2.21)
	var active=fx.active.filter(func(x):return x.has("status_key"))
	ck(active.size()==1 and active[0].source_group=="buff_542" and active[0].pos==ar._chest("enemy2"),"exact original injury status reference only at real victim, no borrowed recovery group")
	tick(.8);ck(fx.active.filter(func(x):return x.has("status_key")).size()==1,"persistent original group timing remains independent from initial hit")
	state(snap,"enemy2","400001",1);ar.update_state(snap)
	ck(fx.active.filter(func(x):return x.has("status_key")).size()==1,"true remaining injury retains one status")
	state(snap,"enemy2","400001",0);ar.update_state(snap)
	ck(fx.active.filter(func(x):return x.has("status_key")).is_empty(),"removed injury stops true persistent state")
	var hot=e("buff","200024","hero1","hero2",2);hot.merge({"stat":"heal_over_time","percent":18,"refreshed":true})
	ar.play_events([cast("200024","hero2"),hot]);state(snap,"hero2","200024",2);ar.update_state(snap)
	var route=fx.describe("200024");var p=Plan.plan([cast("200024","hero2"),hot],0,route.actions,ar._chest,ar._foot)
	ck(fx.active.filter(func(x):return x.has("status_key")).is_empty(),"true healing state not drawn early")
	tick(float(p.effect_time[1])+.03)
	active=fx.active.filter(func(x):return x.has("status_key"))
	ck(active.size()==1 and active[0].source_group=="buff_624" and active[0].pos==ar._chest("hero2"),"exact recovery status group on true friendly receiver")
	for u in snap.units:
		if u.id=="hero2":u.hp=0
	ar.update_state(snap);ck(fx.active.filter(func(x):return x.has("status_key")).is_empty(),"defeat cleans persistent state; no stale status on body")
	ar.free();print("LASTING_NATIVE_STATUS ",JSON.stringify({"checks":checks,"errors":errors,"scope":"actual source specifications; temporary markers validate lifecycle, not restored original materials"}));quit(0 if errors.is_empty() else 1)
