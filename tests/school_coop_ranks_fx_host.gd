extends "res://tests/school_coop_ranks_host.gd"
var source_summary={}
var pre_fx=0
var pre_snd=0
var hp_before={}
var old_pet_action=""
func action(label:String,id:String,target:String)->bool:
	if id in ["100007","600007","600003"]:
		pre_fx=ui.stage.sk_fx.issued_fx;pre_snd=ui.stage.sk_fx.issued_sounds;old_pet_action=str(ui.stage.actors.pet1.action)
		hp_before={}
		for k in ["enemy1","enemy2","enemy3"]:hp_before[k]=int(ui.sim.units[k].hp)
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail=="true source level XII two-target impact and exact mana":
		var stage=ui.stage;var fx=stage.sk_fx;var id="100007" if int(ui.profile.created_role.school_id)==1 else "600007";var actual=[]
		for k in hp_before:
			if ui.sim.units[k].hp<hp_before[k]:actual.append(k)
		actual.sort()
		if id=="100007":
			var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit")
			var prior=actual.duplicate()
			var later=actual.filter(func(k):return ui.sim.units[k].hp>0)
			later.sort()
			var incoming=[]
			for x in q:
				var ids=x.impact.contacts.map(func(c):return c.id);ids.sort();incoming.append(ids)
			var actor=stage.actors.hero1
			good=super.ck(q.size()==2 and q.all(func(x):return int(x.level)==12) and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,2.3) and incoming==[prior,later] and (actor.action=="source:641" if actor.has_source_action(641) else stage.toast.contains("缺动作641")) and stage.toast.contains("12阶") and stage.toast.contains("缺3组原演出"),"genuine learned rank XII actual target receipts and exact native two-beat source") and good
			good=super.ck(fx.issued_fx==pre_fx+1 and fx.active.filter(func(x):return x.skill_id==id).map(func(x):return x.source_group)==["shhill_scre"] and fx.issued_sounds==pre_snd,"actual learned XII original screen source and no borrowed audio") and good
			source_summary[id]={"actual_targets":actual,"rank_queue":q.map(func(x):return [x.level,x.time]),"own_primary_source":ui.sim.units.pet1.source_appearance,"actual_groups":fx.active.filter(func(x):return x.skill_id==id).map(func(x):return x.source_group),"original_toast":stage.toast}
		else:
			var actor=stage.actors.hero1;var shown=fx.active.filter(func(x):return x.skill_id==id)
			good=super.ck(shown.size()==1 and shown[0].source_group=="100knife1_conjure" and fx.issued_fx==pre_fx+1 and fx.issued_sounds==pre_snd+1 and fx.audio.last_ref.to_lower()=="sound/skill-byzr.wav" and actor.action=="source:903" and stage.actors.pet1.action==old_pet_action and stage.toast.contains("12阶") and stage.toast.contains("缺1组原演出"),"genuine rank XII actual original shadow graphic and WAV; no invented hit source/pet action") and good
			source_summary[id]={"actual_targets":actual,"own_body":actor.info().path,"actual_group":shown[0].source_group if shown.size()==1 else "","actual_audio":fx.audio.last_ref,"original_toast":stage.toast}
		return good
	if detail=="actual XII damage restores 15% real loss, not fixed I percentage":
		var stage=ui.stage;var fx=stage.sk_fx;var actor=stage.actors.hero1;var shown=fx.active.filter(func(x):return x.skill_id=="600003")
		good=super.ck(shown.size()==1 and shown[0].source_group=="bloodknife" and shown[0].pos==stage._chest("enemy3") and fx.issued_fx==pre_fx+1 and fx.issued_sounds==pre_snd+1 and fx.audio.last_ref.to_lower()=="sound/skill-xixue.wav" and actor.action=="source:401" and stage.toast.contains("12阶"),"genuine learned XII bloodknife graphic one real selected target, true original WAV, no self attack") and good
		source_summary["600003"]={"actual_group":shown[0].source_group if shown.size()==1 else "","own_body":actor.info().path,"actual_audio":fx.audio.last_ref,"original_toast":stage.toast}
		return good
	return true
func done():
	evidence["presentation"]=source_summary
	super.done()
