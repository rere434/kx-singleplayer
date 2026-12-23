extends "res://tests/school_penglai_shadow_host.gd"
var native_evidence={}
var before_fx:=0
var before_snd:=0
var pet_action:=""
func action(label:String,id:String,target:String)->bool:
	if id in ["200640","500052"]:
		before_fx=ui.stage.sk_fx.issued_fx;before_snd=ui.stage.sk_fx.issued_sounds;pet_action=str(ui.stage.actors.pet1.action)
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail=="actual UI selected real two foes, source costs":
		var id="200640" if int(ui.profile.created_role.school_id)==2 else "500052"
		var stage=ui.stage;var fx=stage.sk_fx;var q=fx._queue.filter(func(v):return str(v.id)==id and v.ph=="hit")
		var output=[]
		for x in q:
			var ids=x.impact.contacts.map(func(c):return c.id);ids.sort();output.append({"time":x.time,"targets":ids})
		if id=="200640":
			var actor=stage.actors.hero1;var supported=actor.has_source_action(612)
			good=super.ck(q.size()==1 and is_equal_approx(q[0].time,1.8) and output[0].targets==["enemy1","enemy2"] and (actor.action=="source:612" if supported else stage.toast.contains("缺动作612")),"actual learned star flame exact legal source and one native beat") and good
			good=super.ck(stage.toast.contains("缺3组原演出") and stage.toast.contains("缺原音") and fx.issued_fx==before_fx and fx.issued_sounds==before_snd,"flame no borrowed art or audio") and good
		else:
			var pet=ui.sim.units.pet1;var actor=stage.actors.hero1;var supported=actor.has_source_action(610)
			good=super.ck(q.size()==3 and is_equal_approx(q[0].time,2.) and is_equal_approx(q[1].time,3.8) and is_equal_approx(q[2].time,5.6) and output.all(func(x):return x.targets==["enemy1","enemy2"]),"real learned moon shadow three original visual beats only, actual two damage recipients") and good
			good=super.ck((actor.action=="source:610" if supported else stage.toast.contains("缺动作610")) and not stage.toast.contains("主将原个体、星级或外观不匹配") and stage.toast.contains("缺6组原演出") and stage.toast.contains("原飞行组未接") and fx.issued_fx==before_fx and fx.issued_sounds==before_snd,"legitimate original main source; missing groups and flight disclosed, no invented audio") and good
			good=super.ck(stage.actors.pet1.action==pet_action and (stage.toast.contains("缺主将自身动作401") if not stage.loaded.pet1 else stage.toast.contains("主将自身攻击动作")),"own source main cue only, portrait fallback or delayed native clip") and good
		native_evidence={"skill":id,"native_actor":stage.actors.hero1.info().path,"own_primary_source":ui.sim.units.pet1.source_appearance,"source_hit_queue":output,"toast":stage.toast}
		return good
	return true
func done():
	evidence["native_presentation"]=native_evidence
	super.done()
