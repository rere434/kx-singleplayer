extends SceneTree
const Arena=preload("res://app/arena.gd")
const Plan=preload("res://fx/secondary_school.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Progress=preload("res://game/progression.gd")
const HUD=preload("res://app/battle_hud.gd")
const GROUPS={"200020":["magic_zl_discharge","magic_200020"],"200007":["magic_fz_discharge","magic_200007_screen","magic_200007"],"300067":["conjure-xiuluo","magic_300007_screen","magic_300007"]}
const AUDIO={"200020":"sound/skill-pl-xlxj.wav","200007":"sound/skill-pl-tfht.wav","300067":"sound/skill-mxhg.wav"}
var tests=0;var errors=[];var ar;var fx
func ck(ok:bool,n:String):
	tests+=1
	if not ok:errors.append(n);printerr("SUPPORT_FX_FAIL ",n)
func event(k:String,id:String,tar:String,n:int)->Dictionary:
	return {"kind":k,"skill":id,"actor":"hero1","target":tar,"amount":n}
func tick(s:float):
	fx._process(s)
	for tw in get_processed_tweens():tw.custom_step(s)
func markers(r:Dictionary):
	# Synthetic temporary routing markers, NEVER represent actual native art.
	for ref in r.groups:
		var tex=Image.create_empty(8,8,false,Image.FORMAT_RGBA8);tex.fill(Color.PURPLE)
		fx.groups[ref.name]={"src":"atlases/routing-marker-only.webp","frames":1,"duration":5.,"fps":1,"w":8,"h":8,"cols":1}
		fx._textures[ref.name]=ImageTexture.create_from_image(tex)
func _initialize():run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args();if args.size()!=2:quit(2);return
	var b=Book.new();b.setup();var g=Progress.new().setup(b);var sim=Sim.new().setup(b);sim.start(g.new_profile(),83)
	ar=Arena.new();root.add_child(ar);ar.size=Vector2(1200,620);ar.set_meta("prepared_fx_cache",args[1]);ar.setup(args[0],{},sim.snapshot());fx=ar.sk_fx
	var hud=HUD.new();ar.add_child(hud);hud.setup(args[0]);hud.sync(sim.snapshot(),[],false)
	for id in GROUPS:
		var r=fx.describe(id);var act=612 if id!="300067" else 611;var delay=1.8 if id!="300067" else 1.0
		ck(r.groups.map(func(x):return x.name)==GROUPS[id] and r.sounds.attack==AUDIO[id],"source skill "+id+" exact own group and audio")
		ck(int(r.actions.uAtkAction)==act and int(r.actions.uHitCount)==1 and int(r.actions.uAtkDelay)==int(delay*1000),"source action, true hit time "+id)
		ck(r.groups.all(func(x):return fx.groups.get(x.name,{}).get("status")=="source_group_missing") and fx.missing_audio_refs(id)==[AUDIO[id]],"actual sample missing own native groups and audio")
		ck(hud.command_art.lookup(id,0)!=null and hud.command_art.lookup(id,1)!=null,"real normal and grey icon "+id)
		var tar="hero2" if id!="300067" else "enemy2";var other="pet1" if id!="300067" else "enemy1"
		var kind=Plan.SUPPORT_KINDS[id];var cast=event("cast",id,tar,18);cast.rank=1;cast.source_route=r.duplicate(true)
		var actual=event(kind,id,tar,0 if id=="200020" else 2);var second=event(kind,id,other,1)
		if id!="200020":
			actual.merge({"stat":Plan.SUPPORT_STATS[id],"percent":10,"refreshed":true});second.merge({"stat":Plan.SUPPORT_STATS[id],"percent":10,"refreshed":false})
		if id=="300067":actual.scope="physical";second.scope="all_direct"
		var want=[tar] if id=="200020" else [tar,other]
		var e=[cast,actual];if id!="200020":e.append(second)
		# Ignore different source spell, wrong stat, and duplicate outcomes.
		var wrong=event(kind,id,"pet2",2);wrong.stat="outgoing_damage";wrong.percent=10
		if id=="200020":wrong.actor="hero2"
		e.append(wrong);e.append(actual.duplicate(true));e.append(event("damage","100003",tar,45))
		# Real plan should accept full-life healing, and status refresh/current durations.
		var p=Plan.plan(e,0,r.actions,ar._chest,ar._foot)
		ck(p.pulses.size()==1 and p.pulses[0].contacts.map(func(x):return x.id)==want and p.effect_time.size()==want.size() and p.effect_time.values().all(func(t):return is_equal_approx(t,delay)) and p.motions==[{"at":0.0,"code":act}],"only committed receiver events and exact native delay "+id)
		# Keep only this legitimate cast/results for actual presentation smoke.
		e=e.slice(0,1+want.size());var labels=[Plan.support_label(actual)] if id=="200020" else [Plan.support_label(actual),Plan.support_label(second)]
		var before=fx.issued_fx;var snd=fx.issued_sounds
		ar.play_events(e)
		ck(ar.toast.contains(Plan.NAMES[id]) and ar.toast.contains("缺%d组原演出"%GROUPS[id].size()) and ar.toast.contains("缺动作%d"%act) and ar.toast.contains("缺原音"),"own missing material disclosure "+id)
		if id=="300067":ck(ar.toast.contains("原飞行组未接") and int(r.actions.uFlyIndex)==1,"explicitly unsupported source fly index 1")
		tick(delay-.03);ck(ar.tips.is_empty(),"no result labels before original hit cue "+id);tick(.04)
		ck(ar.tips.map(func(q):return q.text)==labels and ar.tips.map(func(q):return q.id)==want and fx.issued_fx==before and fx.issued_sounds==snd,"real result labels without substituted art or audio "+id)
		tick(3.);ar.tips.clear();fx.clear_fx();markers(r)
		ar.play_events(e);tick(delay+.02)
		var expected=r.groups.filter(func(q):return q.phase=="hit" and q.anchor=="target").size()*want.size()+r.groups.filter(func(q):return q.phase!="hit" or q.anchor!="target").size()
		ck(fx.issued_fx-before==expected and fx.active.all(func(q):return q.source_group in GROUPS[id]) and fx.active.filter(func(q):return q.anchor_kind=="target").size()==want.size(),"temporary markers route each real target and screen only once "+id)
		tick(5.);ar.tips.clear();fx.clear_fx();before=fx.issued_fx
		var invalid=e.duplicate(true);invalid[0].erase("source_route")
		ar.play_events(invalid);tick(.02)
		ck(fx.issued_fx==before and ar.toast.contains("本阶缓存缺失或不匹配") and fx._queue.is_empty(),"missing source proof never plays other material "+id)
		tick(5.);ar.tips.clear();fx.clear_fx()
		if id=="200020":ck(Plan.support_label(actual)=="生命已满" and Plan.support_label(event("heal",id,tar,317))=="+317","true full-life and actual recovery amount")
		else:ck(labels[0].contains("10% · 2回合") and labels[1].contains("10% · 余1回合"),"actual status application vs unchanged old duration "+id)
	ck(Plan.support_label({"kind":"debuff","skill":"300067","stat":"incoming_damage","percent":10,"amount":2,"scope":"physical"}).begins_with("物理承伤") and Plan.support_label({"kind":"debuff","skill":"300067","stat":"incoming_damage","percent":10,"amount":2,"scope":"all_direct"}).begins_with("直接承伤"),"label reflects configured real vulnerability scope")
	var state={"hp":90,"school_support_status":{"200007":{"turns":2,"percent":10},"300067":{"turns":1,"percent":10}}}
	ck(Plan.support_status(state)==["护2","化1"],"two actual live state counters")
	state.school_support_status["200007"].turns=0;ck(Plan.support_status(state)==["化1"],"expired protection not drawn")
	state.hp=0;ck(Plan.support_status(state).is_empty(),"defeated units no stale status")
	ar.free();print("SUPPORT_FX_ROUTES ",JSON.stringify({"checks":tests,"errors":errors,"scope":"real original source rows; temporary route markers only"}));quit(1 if not errors.is_empty() else 0)
