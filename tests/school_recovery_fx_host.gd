extends "res://tests/school_recovery_host.gd"
const FXPlan=preload("res://fx/secondary_school.gd")
var phases={};var tick_receipts=0
func action(label:String,id:String,target:String)->bool:
	if id not in ["200032","200024","200012"]:return super.action(label,id,target)
	var stage=ui.stage;var fx=stage.sk_fx;var snd=fx.issued_sounds
	var old=stage.actors[target];var body=old.unit_id;var pos=old.position;var generation=stage._seat_generation[target]
	var ok=false;var real_pointer=false
	if id=="200032":
		var hud=stage.get_node("BattleHUD")
		if click("法术") and click(label) and hud.chosen==id and stage.legal==[target] and stage._target_at(stage._foot(target))==target:
			# Do not emit a shortcut target signal: exercise the actual hit test/GUI input.
			var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=stage._foot(target);stage._gui_input(ev)
			ok=ui.sim.units[target].hp>0;real_pointer=ok
	elif id=="200024":
		fx.asset_missing.connect(func(skill,field,name_,_reason):
			if skill=="200024" and field=="strEventEffect" and name_=="magic_200024":tick_receipts+=1)
		ok=super.action(label,id,target)
	else:ok=super.action(label,id,target)
	if not ok:return false
	var q=fx._queue.filter(func(ev):return str(ev.id)==id and ev.ph=="hit")
	var r=fx.describe(id);var notice=stage.toast;var targets=[]
	for hit in q:
		for c in hit.impact.contacts:targets.append(c.id)
	var expected_snd=0 if id=="200024" else 1
	var a=super.ck(q.size()==1 and q[0].level==1 and is_equal_approx(q[0].time,1.8) and targets==[target],"actual one legal target and exact 1800ms source route "+id)
	var b=super.ck(fx.issued_sounds-snd==expected_snd and notice.contains("缺%d组原演出"%(1 if id=="200032" else 2)) and notice.contains("缺动作612"),"actual source audio and transparent own material gaps "+id)
	if id=="200032":b=super.ck(real_pointer and stage.actors[target]==old and old.unit_id==body and old.position==pos and stage._seat_generation[target]==generation+1 and not stage.flags[target].has("ko") and old.action=="idle","actual legal dead pointer revives same original 3D body in the same seat") and b
	if id=="200024":
		var ss=Support.state(ui.sim.units[target],id);var seen=stage.source_state.units.filter(func(u):return u.id==target)
		b=super.ck(not ss.is_empty() and seen.size()==1 and "疗%d"%int(ss.turns) in FXPlan.support_status(seen[0]) and stage.hot_event_ref.get("name")=="magic_200024","actual HoT status and exact periodic source proof") and b
	phases[id]={"actual_target":target,"groups":r.groups.map(func(g):return g.name),"cue":fx.last_action,"true_source_sounds":fx.issued_sounds-snd,"toast":notice,"same_actor":stage.actors[target]==old,"actual_pointer":real_pointer}
	return a and b
func done():
	super.ck(phases.has("200032") and phases.has("200024") and phases.has("200012"),"all three genuine source recovery action receipts")
	super.ck(tick_receipts==2,"two actual personal-turn periodic source-event attempts, no replay cast")
	evidence["presentation"]=phases;evidence["periodic_original_group_attempts"]=tick_receipts
	super.done()
