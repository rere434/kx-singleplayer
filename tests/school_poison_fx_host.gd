extends "res://tests/school_poison_host.gd"
const Visual=preload("res://fx/secondary_school.gd")
var hits={}
var periodic_group_calls=0
var source_details={}
var captured=false
func action(label:String,id:String,target:String)->bool:
	if id in Venom.POISON_IDS and not captured:
		captured=true;var fx=ui.stage.sk_fx
		fx.action_cue.connect(func(s,ph,_code):
			if s in Venom.POISON_IDS and ph=="hit":hits[s]=int(hits.get(s,0))+1)
		fx.asset_missing.connect(func(s,field,_key,_reason):
			if s in Venom.POISON_IDS and field=="strEventEffect":periodic_group_calls+=1)
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail in ["real selected group cost and main 0star one target","true blood-poison initial max HP and unchanged other foe"]:
		var id=Venom.GROUP if detail.begins_with("real selected") else Venom.BLOOD
		var stage=ui.stage;var fx=stage.sk_fx;var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit")
		var rows=[]
		for x in q:rows.append({"time":x.time,"contacts":x.impact.contacts.map(func(c):return c.id)})
		var target="enemy2" if id==Venom.GROUP else "enemy1"
		if id==Venom.GROUP:
			good=super.ck(q.size()==2 and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,3.3) and rows.all(func(x):return x.contacts==[target]) and stage.toast.contains("缺4组原演出") and (stage.toast.contains("缺主将自身动作401") if not stage.loaded.pet1 else stage.toast.contains("主将自身攻击动作")),"real learned group actual main identity, correct one receiver and two exact original beats") and good
		else:
			good=super.ck(q.size()==1 and is_equal_approx(q[0].time,1.) and rows[0].contacts==[target] and stage.toast.contains("缺2组原演出") and stage.toast.contains("缺原音"),"real blood poison original single beat on actual selected target and native audio absence") and good
		good=super.ck(stage.toast.contains("原周期事件组空") and stage.toast.contains("缺原持续状态组") and stage.control_refs[id].name==("eud_skill_sy_2" if id==Venom.GROUP else "buff_542") and Visual.lasting_states(ui.sim.units[target]).has(id),"actual state count retained only exact original status group and original NULL independent event") and good
		source_details[id]={"source_queue":rows,"actual_native_body":ui.sim.units[target].source_appearance,"source_status_group":stage.control_refs[id].name,"original_toast":stage.toast}
		return good
	if detail=="unsettled encounter no saved reward or mutation":
		return super.ck(hits=={Venom.GROUP:2,Venom.BLOOD:1} and periodic_group_calls==0,"all six genuine victim periodic ticks never invoke original first spell or nonexistent event group") and good
	return true
func done():
	evidence["presentation"]=source_details;evidence["actual_initial_hit_cues"]=hits;evidence["periodic_missing_event_calls"]=periodic_group_calls
	super.done()
