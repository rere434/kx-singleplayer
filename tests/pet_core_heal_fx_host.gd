extends "res://tests/pet_core_heal_host.gd"
var actual_target="";var sounds_before=-1;var presentation={}
func step_target(id:String):
	if ui.stage.get_node("BattleHUD").chosen=="6197192":actual_target=id;sounds_before=ui.stage.sk_fx.issued_sounds
	super.step_target(id)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail!="actual ally healed once and exactly 400MP":return good
	var ar=ui.stage;var fx=ar.sk_fx;var live=ar.actors.pet2;var r=fx.describe("6197192");var q=fx._queue.filter(func(e):return str(e.id)=="6197192" and e.ph=="hit")
	var a=super.ck(actual_target!="" and q.size()==1 and q[0].level==1 and is_equal_approx(q[0].time,1.8) and q[0].impact.contacts.map(func(c):return c.id)==[actual_target],"actual learned inner healing: one real selected friend exact source timing")
	var b=super.ck(live.action=="source:901" and live.info().path.ends_with("monster/101/901.c3") and live.info().frames==51 and ar.toast.contains("缺1组原演出") and not ar.toast.contains("缺原音") and fx.issued_sounds==sounds_before,"actual captured Firecloud own real 901, source silent and missing group transparent")
	presentation={"source":live.info().path,"frames":live.info().frames,"actual_target":actual_target,"groups":r.groups.map(func(g):return g.name),"cue":fx.last_action,"toast":ar.toast,"sounds":fx.issued_sounds-sounds_before}
	return a and b
func finish():
	if first_journey:return
	super.ck(not presentation.is_empty(),"actual captured and cultivated source FX receipt")
	receipts["presentation"]=presentation
	super.finish()
