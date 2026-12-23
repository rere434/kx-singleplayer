extends "res://tests/wangyue_ranks_host.gd"
## Real host encounters with genuinely learned levels; no marker atlases.
var receipts={}
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail in ["actual grade IV selected three-enemy HP in live arena","actual grade XII single real target at exact 110MP"]:
		var high=detail.contains("XII");var sid="501003" if high else "501001";var rank=12 if high else 4
		var ar=ui.stage;var fx=ar.sk_fx;var q=fx._queue.filter(func(e):return str(e.id)==sid and e.ph=="hit")
		var wants=["enemy3"] if high else ["enemy1","enemy2","enemy3"]
		var r=fx.describe(sid,rank)
		var suffix="5" if high else "3"
		var refs=["magic_wjcx_arrow_"+suffix,"beat_shot"] if high else ["magic_501001_"+suffix,"magic_lhj_hit_"+suffix]
		var contacts=[];var times=[]
		for e in q:
			var actual=e.impact.contacts.map(func(c):return c.id);actual.sort();contacts.append(actual);times.append(e.time)
		var total=int(r.actions.uHitCount)
		var first=float(int(r.actions.uTimeDelayBeforeStart)+int(r.actions.uIntoneDelay)+int(r.actions.uAtkDelay))*.001
		var gap=float(r.actions.uHitInterval)*.001;var immediate=1 if first==0.0 else 0
		# Defeated targets are legitimately removed after the first true contact.
		# The high-grade hit can defeat its target immediately; never render ghost impacts.
		var survivors=wants.filter(func(id):return ui.sim.units[id].hp>0)
		var valid=true
		for i in q.size():
			var beat=i+immediate;var expect=wants if beat==0 else survivors
			valid=valid and contacts[i]==expect and is_equal_approx(times[i],first+beat*gap)
		var a=super.ck(total==(5 if high else 3) and q.size()+immediate==total and q.size()>0 and q.all(func(e):return e.level==rank) and valid,"actual battle grade %d exact queued contacts and beat schedule"%rank)
		var b=super.ck(r.groups.map(func(x):return x.name)==refs and ar.toast.contains("%d阶"%rank) and ar.toast.contains("缺2组原演出") and ar.toast.contains("缺原音"),"actual battle grade %d source evidence and omissions"%rank)
		receipts[sid]={"grade":rank,"groups":refs,"beats":total,"queue_times":times,"queued_contacts":contacts,"post_hit_survivors":survivors,"immediate_phases":immediate,"toast":ar.toast,"last_cue":fx.last_action}
		return a and b
	return good
func done():
	super.ck(receipts.has("501001") and receipts.has("501003"),"both actual high grades have live route receipts")
	evidence["presentation"]=receipts
	super.done()
