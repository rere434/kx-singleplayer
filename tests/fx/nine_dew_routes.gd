extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
var ar;var fx;var n=0;var errors=[]
func ck(ok:bool,s:String):
	n+=1
	if not ok:errors.append(s);printerr("NINE_DEW_FX_FAIL ",s)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func ev(k:String,id:String,a:String,v:String,num:int)->Dictionary:return {"kind":k,"skill":id,"actor":a,"target":v,"amount":num}
func mark(group:String):
	var img=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);img.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/route-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures[group]=ImageTexture.create_from_image(img)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	var r=fx.describe("200083")
	ck(r.groups.map(func(q):return q.name)==["magic_zl_discharge","magic_200020"] and int(r.actions.uAtkAction)==612 and int(r.actions.uAtkDelay)==1800 and int(r.actions.uHitCount)==1 and r.sounds.attack=="sound/skill-pl-xlxj.wav","actual separately original nine-dew source route and original single beat")
	ck(ar.control_refs["200083"].name=="buff_624" and ar.dew_event_ref.name=="magic_200024" and ar.hot_event_ref==ar.dew_event_ref and not fx.groups.get("buff_624",{}).has("src") and not fx.groups.get("magic_200024",{}).has("src"),"independently actual source-proven shared lasting and tick groups; currently absent")
	var c=ev("cast","200083","hero1","hero2",192);c.rank=1;c.source_route=r.duplicate(true)
	var x=ev("buff","200083","hero1","hero2",2);x.merge({"stat":"heal_over_time","percent":10,"refreshed":true})
	var y=x.duplicate(true);y.target="pet1"
	var p=Plan.plan([c,x,y],0,r.actions,ar._chest,ar._foot)
	ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==["hero2","pet1"] and p.effect_time=={1:1.8,2:1.8},"actual two recipients each one original onset; no counterfeit initial heal")
	var start=fx.issued_fx;var snd=fx.issued_sounds;ar.play_events([c,x,y])
	ck(ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音") and ar.toast.contains("缺原持续状态组") and ar.toast.contains("缺原甘露周期组") and (ar.actors.hero1.action=="source:612" if ar.actors.hero1.has_source_action(612) else ar.toast.contains("缺动作612")),"exact own missing motion/source audio and distinct original period status disclosed")
	tick(1.79);ck(ar.tips.is_empty() and fx.issued_fx==start,"no invented early healing")
	tick(.03);ck(ar.tips.map(func(q):return q.text)==["甘露 · 10% · 2回合","甘露 · 10% · 2回合"] and fx.issued_fx==start and fx.issued_sounds==snd,"actual committed status result labels only, raw source art absent")
	tick(4.);ar.tips.clear();fx.clear_fx();var previous=fx.last_action
	var h=ev("heal","200083","removed-old-healer","hero2",140);h.phase="tick"
	var k=h.duplicate(true);k.target="pet1";k.amount=0
	ar.play_events([h,k]);tick(.16)
	ck(ar.tips.map(func(q):return q.text)==["甘露 +140","甘露 · 生命已满"] and ar.tips.map(func(q):return q.id)==["hero2","pet1"] and fx.issued_fx==start and fx.last_action==previous and fx.issued_sounds==snd,"actual independent HP results, expired original caster never replays first spell")
	# Temporary routing markers verify a future fully recovered separate group,
	# not any generated or claimed original material.
	tick(4.);ar.tips.clear();fx.clear_fx();mark("magic_200024");var old=ev("heal","200024","hero1","hero2",67);old.phase="tick";ar.play_events([old,h]);tick(.16)
	ck(fx.active.size()==2 and fx.active.all(func(q):return q.source_group=="magic_200024" and q.pos==ar._chest("hero2")) and ar.tips.map(func(q):return q.text)==["玉清 +67","甘露 +140"],"two genuine future exact same source tick group references are separate real recovery events")
	tick(4.);ar.tips.clear();fx.clear_fx();start=fx.issued_fx
	var weaker=ev("hot_suppressed","200083","hero1","hero2",0)
	ar.play_events([weaker]);tick(.16)
	ck(fx.issued_fx==start and ar.tips.map(func(q):return q.text)==["甘露 · 本回合未叠加"],"actual suppressed weaker status does not create invented original tick or HP result")
	tick(4.);ar.tips.clear();fx.clear_fx();mark("buff_624")
	var state={"200024":{"turns":1,"percent":18},"200083":{"turns":2,"percent":10}}
	for u in snap.units:
		if u.id=="hero2":u.school_support_status=state
	ar.update_state(snap)
	ck(fx.active.size()==1 and fx.active[0].source_group=="buff_624" and Plan.support_status(snap.units.filter(func(u):return u.id=="hero2")[0])==["疗1","露2"],"shared actual original state group displayed once, two independent state turn labels")
	state.erase("200024");ar.update_state(snap);ck(fx.active.size()==1,"remaining actual dew state retains same original group")
	state.clear();ar.update_state(snap);ck(fx.active.is_empty(),"all real healing states expired, remove shared group")
	ar.free();print("NINE_DEW_NATIVE_FX ",JSON.stringify({"checks":n,"errors":errors,"scope":"actual original raw routes/assets with isolated event fixtures, temporary routing markers are not original material"}));quit(0 if errors.is_empty() else 1)
