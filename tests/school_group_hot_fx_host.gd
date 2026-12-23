extends "res://tests/school_group_hot_cold.gd"
const Visual=preload("res://fx/secondary_school.gd")
var scene_details={}
var orig_hit_count=0
var tick_missing_count=0
func action(label:String,id:String,target:String)->bool:
	if id=="200083":
		var fx=ui.stage.sk_fx
		fx.action_cue.connect(func(s,ph,_code):
			if s=="200083" and ph=="hit":orig_hit_count+=1)
		fx.asset_missing.connect(func(s,field,key,_why):
			if s=="200083" and field=="strEventEffect" and key=="magic_200024":tick_missing_count+=1)
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail=="actual original group skill chosen":
		var stage=ui.stage;var fx=stage.sk_fx;var q=fx._queue.filter(func(x):return str(x.id)=="200083" and x.ph=="hit")
		var contacts=q[0].impact.contacts.map(func(x):return x.id) if q.size()==1 else []
		contacts.sort()
		var actor=stage.actors.hero1
		good=super.ck(q.size()==1 and int(q[0].level)==1 and is_equal_approx(q[0].time,1.8) and contacts==["hero2","pet1"] and (actor.action=="source:612" if actor.has_source_action(612) else stage.toast.contains("缺动作612")) and stage.toast.contains("缺2组原演出") and stage.toast.contains("缺原音"),"real learned two exact source recipients and one native onset beat, original gaps explicitly shown")
		good=super.ck(stage.dew_event_ref.name=="magic_200024" and stage.control_refs["200083"].name=="buff_624" and stage.toast.contains("缺原甘露周期组"),"independent original dew status and event references are exact, no substituted recovery visual") and good
		scene_details={"actual_source_contacts":contacts,"original_onset_s":1.8,"state_group":stage.control_refs["200083"].name,"tick_group":stage.dew_event_ref.name,"toast":stage.toast}
		return good
	if detail.begins_with("actual separate group state on "):
		var key=detail.trim_prefix("actual separate group state on ");var u=ui.sim.units[key]
		return super.ck("露%d"%int(Support.state(u,"200083").turns) in Visual.support_status(u),"actual current remaining native-dew label on "+key)
	if detail=="unawarded scene no formal save mutation":
		return super.ck(orig_hit_count==1 and tick_missing_count==4,"four real healing ticks independently request only the exact missing original event group; original cast hit exactly once")
	return true
func done():
	evidence["native_presentation"]=scene_details;evidence["true_raw_onset_cues"]=orig_hit_count;evidence["actual_missing_original_tick_refs"]=tick_missing_count
	super.done()
