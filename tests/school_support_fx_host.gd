extends "res://tests/school_support_host.gd"
## Real source course purchases, actual legal battle outcomes, and exact native cues.
const FXPlan=preload("res://fx/secondary_school.gd")
var phases={}
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	var ids={"real selected ally actual HP restoration and exact source MP":"200020","actual two owner/companion statuses with source turns, not same outgoing buff":"200007","real source curse two actual enemies with no fabricated onset damage":"300067"}
	if not ids.has(detail):return good
	var sid=ids[detail];var ar=ui.stage;var fx=ar.sk_fx;var r=fx.describe(sid)
	var q=fx._queue.filter(func(e):return str(e.id)==sid and e.ph=="hit")
	var got=[];var label_states={}
	for hit in q:
		for c in hit.impact.contacts:got.append(c.id)
	got.sort()
	var want=["hero1","hero2"] if sid=="200007" else ["enemy1","enemy2"] if sid=="300067" else got.duplicate()
	var delay=1.0 if sid=="300067" else 1.8
	var a=super.ck(q.size()==1 and q[0].level==1 and is_equal_approx(q[0].time,delay) and got==want and (got.size()==1 if sid=="200020" else got.size()==2),"actual native target contacts, rank and source delay "+sid)
	if sid=="200020":a=super.ck(got.size()==1 and ui.sim.units[got[0]].side=="ally","actual one friendly receives healing not an enemy") and a
	else:
		for u in ar.source_state.units:
			if u.id in got:label_states[u.id]=FXPlan.support_status(u)
		var expected="护2" if sid=="200007" else "化2"
		a=super.ck(label_states.size()==2 and label_states.values().all(func(v):return expected in v),"actual live snapshot has matching visible status counters "+sid) and a
	var groups=r.groups.map(func(q):return q.name)
	var need=2 if sid=="200020" else 3;var motion=611 if sid=="300067" else 612
	var b=super.ck(ar.toast.contains("缺%d组原演出"%need) and ar.toast.contains("缺动作%d"%motion) and ar.toast.contains("缺原音") and (sid!="300067" or ar.toast.contains("原飞行组未接")),"actual source-specific material omission disclosure "+sid)
	phases[sid]={"source_group_refs":groups,"actual_contacts":got,"time":delay,"last_action":fx.last_action,"toast":ar.toast,"state_counters":label_states}
	return a and b
func done():
	var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	super.ck(phases.has("200020") and phases.has("200007") if sid==2 else phases.has("300067"),"all required actual source spell presentation receipts")
	evidence["presentation"]=phases
	super.done()
