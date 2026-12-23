extends "res://tests/trio_followup_host.gd"
## Production events from actually learned skills, not data-only fixtures.
var phases={}
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail=="actual two enemy HP loss and MP1":
		var ar=ui.stage;var fx=ar.sk_fx
		var q=fx._queue.filter(func(e):return str(e.id)=="300054" and e.ph=="hit")
		var a=super.ck(q.size()==1 and q[0].impact.contacts.map(func(c):return c.id)==["enemy2","enemy1"],"live wind original one beat both committed enemies")
		var b=super.ck(ar.toast.contains("缺3组原演出") and ar.toast.contains("缺原音") and fx.last_action=="300054:attack:611","live wind own original route and omissions")
		phases.wind={"toast":ar.toast,"cue":fx.last_action,"contacts":q[0].impact.contacts.map(func(c):return c.id) if not q.is_empty() else []}
		return a and b
	if detail=="actual original self-cast spends a full turn, no HP loss":
		var ar=ui.stage;var fx=ar.sk_fx
		var a=super.ck(ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音") and ar.actors.hero1.action=="source:613","actual charge only own route and genuine 613")
		var b=super.ck(fx.last_action=="400020:hit:320" and ar.source_state.units.any(func(u):return u.id=="hero1" and Follow.pending(u)),"actual own charge snapshot ready for label")
		phases.charge={"toast":ar.toast,"cue":fx.last_action,"action":ar.actors.hero1.info().path}
		return a and b
	if detail=="real selected single discharge, zero second MP; charge consumed":
		var ar=ui.stage;var fx=ar.sk_fx
		var a=super.ck(ar.toast.contains("原释放演出缺证") and not fx._queue.any(func(e):return str(e.id)=="400020") and not fx.active.any(func(e):return e.skill_id=="400020"),"actual discharge never replays original charge phase")
		phases.release={"toast":ar.toast,"pending_own_fx":fx._queue.filter(func(e):return str(e.id)=="400020").size()}
		return a
	return good
func done():
	var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	super.ck(phases.has("wind") if sid==3 else phases.has("charge") and phases.has("release"),"actual required skill stage receipts")
	evidence["presentation"]=phases
	super.done()
