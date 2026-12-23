extends "res://tests/trio_branch_host.gd"
## Reuse the actual character + natural ordinary battle + lawful learn + cold restart path,
## and inspect the production stage immediately after the genuine committed spell.
var fx_receipt={}
var saw_fx:=false
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if detail!="real action consumes original MP" or not good:return good
	var sid=0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
	var id:String=Branch.IDS[sid];var ar=ui.stage;var fx=ar.sk_fx;var r=fx.describe(id,1)
	var pending=fx._queue.filter(func(e):return str(e.id)==id and e.ph=="hit")
	var wanted=["enemy2","enemy1"] if sid==3 else ["enemy2"]
	var source_groups=r.groups.map(func(e):return e.name)
	var expected=1 if sid in [3,4] else 4 # Moon's first visual beat is immediate; 4 remain in queue.
	var toast_ok=ar.toast.begins_with(Branch.DATA[id].name) and ar.toast.contains("缺%d组原演出"%source_groups.size()) and ar.toast.contains("缺原音")
	var hits_ok=pending.size()==expected and pending.all(func(e):return e.has("impact") and e.impact.contacts.map(func(c):return c.id)==wanted)
	var no_replacement=fx.active.filter(func(e):return e.skill_id==id).is_empty() and fx.missing_audio_refs(id).size()==1 and fx.last_action.begins_with(id+":")
	var actual=super.ck(toast_ok,"live spell uses its own missing-source notice")
	actual=super.ck(hits_ok,"live committed spell feeds exact source pending beats and own selected contacts") and actual
	actual=super.ck(no_replacement,"live sample has no substitute effect, exact own metadata dispatched") and actual
	if sid==3:
		var sleeping=ar.source_state.units.filter(func(u):return u.side=="enemy" and int(u.get("shura_sleep",0))==2)
		actual=super.ck(sleeping.size()==2,"arena actual snapshot retains two sleeping enemies for status text") and actual
	fx_receipt={"id":id,"missing_groups":source_groups,"missing_audio":fx.missing_audio_refs(id),"pending_hit_beats":pending.size(),"actual_contacts":pending.map(func(e):return e.impact.contacts.map(func(c):return c.id)),"source_cue":fx.last_action,"toast":ar.toast}
	saw_fx=true
	return good and actual
func done():
	super.ck(saw_fx,"production arena new spell presentation actually observed")
	evidence["live_fx"]=fx_receipt
	super.done()
