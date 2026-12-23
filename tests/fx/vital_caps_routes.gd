extends SceneTree
const Arena=preload("res://app/arena.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const Plan=preload("res://fx/secondary_school.gd")
const INFO={
	"200000":[["magic_fz_discharge","magic_200000_screen","magic_200000"],"sound/skill-pl-yjxs.wav",612,1800,0,"magic600_2"],
	"200001":[["magic_fz_discharge","magic_200001_screen","magic_200001_hit"],"sound/skill-pl-lsst.wav",612,1800,0,"magic601_2"],
	"300000":[["conjure-xiuluo","magic_300000_screen","magic_300000"],"sound/skill-xl-xsz.wav",611,1000,320,"magic500_2"],
	"300001":[["conjure-xiuluo","magic_300001_screen","magic501_1"],"sound/skill-xl-hmz.wav",611,1000,320,"magic501_2"]}
var ar;var fx;var checks=0;var errors=[]
func ck(ok:bool,label:String):
	checks+=1
	if not ok:errors.append(label);printerr("VITAL_CAP_FX_FAIL ",label)
func tick(t:float):
	fx._process(t)
	for tw in get_processed_tweens():tw.custom_step(t)
func e(id:String,target:String,pct:int,basis:int=1000,flat:int=50,prior:int=1040)->Dictionary:
	var after=basis+flat+roundi(float(basis)*pct*.01)
	return {"kind":Plan.SUPPORT_KINDS[id],"skill":id,"actor":"hero1","target":target,"amount":2,"stat":Plan.SUPPORT_STATS[id],"percent":pct,"refreshed":true,"base_max":basis,"absolute_max":flat,"skill_delta":after-basis-flat,"before_max":basis+flat,"after_max":after,"before_current":prior,"after_current":mini(prior,after)}
func mark(group:String):
	# Explicit local 8x8 placeholder ONLY to test future exact original group
	# routing/lifetime; never shipped nor claimed to be a restored source.
	var img=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);img.fill(Color.CYAN)
	fx.groups[group]={"src":"atlases/route-only.webp","frames":1,"duration":.2,"fps":1,"cellW":8,"cellH":8,"displayW":8,"screenScale":1.,"anchor":[.5,.5],"cols":1};fx._textures[group]=ImageTexture.create_from_image(img)
func _initialize():run.call_deferred()
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),63)
	var snap=sim.snapshot();ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",a[1]);ar.setup(a[0],{},snap);fx=ar.sk_fx
	for id in INFO:
		var info:Array=INFO[id];var r=fx.describe(id)
		ck(r.groups.map(func(q):return q.name)==info[0] and int(r.actions.uAtkAction)==info[2] and int(r.actions.uAtkDelay)==info[3] and int(r.actions.uHitAction)==info[4] and int(r.actions.uHitCount)==1 and r.sounds.attack==info[1],id+" exact original groups/action/time/audio")
		ck(r.groups[1].anchor==("ground" if id=="200000" else "screen"),id+" honor actual original ground versus full screen source field")
		ck(ar.control_refs[id].name==info[5] and ar.control_refs[id].field=="strStatusEffect" and not Plan.PERIODIC.has(id),id+" exact independent original persistent state but NULL periodic group")
		ck(info[0].all(func(k):return not fx.groups.get(k,{}).has("src")) and not fx.groups.get(info[5],{}).has("src") and fx.missing_audio_refs(id,1).size()==1,id+" accurately missing source materials and sound; no borrowed effects")
		var pct=6*Plan.CAP_SIGN[id];var targets=["hero2","pet1"] if pct>0 else ["enemy2","enemy1"]
		var cast={"kind":"cast","skill":id,"actor":"hero1","target":targets[0],"amount":94,"rank":1,"source_route":r.duplicate(true)}
		var x=e(id,targets[0],pct);var y=e(id,targets[1],pct,900,0,900)
		var p=Plan.plan([cast,x,y],0,r.actions,ar._chest,ar._foot);var delay=float(info[3])*.001
		ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(q):return q.id)==targets and p.effect_time=={1:delay,2:delay},id+" true two signed capacity results trigger exactly one source beat")
		var malformed=x.duplicate(true);malformed.percent=-pct;var not_damage=x.duplicate(true);not_damage.kind="damage";var absent=x.duplicate(true);absent.erase("after_current")
		var bad=x.duplicate(true);bad.after_current=x.after_current+1
		ck(not Plan.support_result(id,malformed) and not Plan.support_result(id,not_damage) and not Plan.support_result(id,absent) and not Plan.support_result(id,bad),id+" rejects wrong sign, fabricated damage and incomplete/inconsistent current values")
		var n=fx.issued_fx;var snd=fx.issued_sounds;ar.play_events([cast,x,y,not_damage])
		ck(ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原音") and ar.toast.contains("缺原持续状态组") and (ar.actors.hero1.action=="source:%d"%info[2] if ar.actors.hero1.has_source_action(info[2]) else ar.toast.contains("缺动作%d"%info[2])),id+" actual original missing media and own action disclosed")
		tick(delay-.01);ck(ar.tips.is_empty(),id+" no early or fake damage result")
		tick(.03)
		var want=[Plan.support_label(x),Plan.support_label(y)]
		ck(ar.tips.map(func(q):return q.text)==want and ar.tips.map(func(q):return q.id)==targets and fx.issued_fx==n and fx.issued_sounds==snd,id+" actual capacity/current labels only; missing art never invented")
		ck(want[0].contains("1050→1110" if pct>0 else "1050→990") and want[0].contains("上限") and (not want[0].contains("当前") if pct>0 else want[0].contains("当前1040→990")),id+" explicit cap/current distinction; never report direct HP or MP gain/loss")
		tick(4.);ar.tips.clear();fx.clear_fx()
		mark(info[5])
		var actor=snap.units.filter(func(u):return u.id==targets[0])[0]
		actor.school_support_status={id:{"turns":2,"percent":pct,"scope":Plan.SUPPORT_STATS[id]}}
		ar.play_events([cast,x]);ar.update_state(snap)
		ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),id+" no actual lasting state layer before original beat")
		tick(delay+.02)
		ck(fx.active.filter(func(q):return q.has("status_key")).size()==1 and fx.active[0].source_group==info[5] and Plan.support_status(actor)==[{"200000":"命↑2","200001":"法↑2","300000":"命↓2","300001":"法↓2"}[id]],id+" exact future original status reference, authentic signed active turn indicator")
		actor.school_support_status.clear();ar.update_state(snap);ck(fx.active.filter(func(q):return q.has("status_key")).is_empty(),id+" authoritative removal immediately ends layer")
		tick(4.);ar.tips.clear();fx.clear_fx();fx.groups.erase(info[5])
	ar.free();print("VITAL_CAP_NATIVE_FX ",JSON.stringify({"checks":checks,"errors":errors,"scope":"real original source rows & presently missing resources; isolated events, no new gameplay eligibility; temporary markers are not native art"}));quit(0 if errors.is_empty() else 1)
