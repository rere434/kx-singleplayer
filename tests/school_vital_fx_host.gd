extends "res://tests/school_vital_layers_host.gd"
const V=preload("res://fx/secondary_school.gd")
var source_cues={}
var scene_details={}
var seen_tips={}
var expected_tips={}
var test_sid=0
func action(label:String,id:String,target:String)->bool:
	if V.CAP_STATUS.has(id):
		var fx=ui.stage.sk_fx
		if source_cues.is_empty():
			fx.action_cue.connect(func(s,ph,_code):
				if V.CAP_STATUS.has(s) and ph=="hit":source_cues[s]=int(source_cues.get(s,0))+1)
		var picks=["pet1","hero2"] if test_sid==2 else ["enemy2","enemy1"]
		var current=V.SUPPORT_STATS[id].trim_prefix("max_")
		var stat=V.SUPPORT_STATS[id]
		var pct=6*V.CAP_SIGN[id];var labels={}
		for u in picks:
			var before=ui.sim.units[u];var after=int(before[stat])+roundi(float(before[stat])*.06)*V.CAP_SIGN[id]
			labels[u]=V.support_label({"skill":id,"kind":V.SUPPORT_KINDS[id],"stat":stat,"percent":pct,"amount":2,"refreshed":true,"base_max":int(before[stat]),"absolute_max":0,"skill_delta":after-int(before[stat]),"before_max":int(before[stat]),"after_max":after,"before_current":int(before[current]),"after_current":mini(int(before[current]),after)})
		expected_tips[id]=labels
		var ok=super.action(label,id,target)
		if not ok:return false
		var stage=ui.stage;var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit");var hits=q[0].impact.contacts.map(func(x):return x.id) if q.size()==1 else []
		hits.sort();var wanted=picks.duplicate();wanted.sort()
		var delay=1.8 if test_sid==2 else 1.
		var code=612 if test_sid==2 else 611
		var actor=stage.actors.hero1
		var group=stage.control_refs.get(id,{}).get("name","")
		scene_details[id]={"targets":hits,"source_beat":delay,"group":group,"toast":stage.toast}
		return ok and super.ck(q.size()==1 and int(q[0].level)==1 and is_equal_approx(q[0].time,delay) and hits==wanted and (actor.action=="source:%d"%code if actor.has_source_action(code) else stage.toast.contains("缺动作%d"%code)) and stage.toast.contains("缺3组原演出") and stage.toast.contains("缺原音") and stage.toast.contains("缺原持续状态组") and group==V.CAP_STATUS[id][1],"actual native one-beat contact/own actor and strict source absence "+id)
	return super.action(label,id,target)
func observe_tips():
	if not is_instance_valid(ui) or not is_instance_valid(ui.stage):return
	for id in expected_tips:
		for tip in ui.stage.tips:
			if expected_tips[id].get(tip.id,"")==tip.text:
				if not seen_tips.has(id):seen_tips[id]={}
				seen_tips[id][tip.id]=tip.text
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail.begins_with("actual cap and no free resource/damage "):
		var q=detail.trim_prefix("actual cap and no free resource/damage ").split("/")
		var label={"200000":"命↑2","200001":"法↑2","300000":"命↓2","300001":"法↓2"}[q[0]]
		return super.ck(label in V.support_status(ui.sim.units[q[1]]),"actual native capacity state label for "+q[1])
	if detail=="unawarded scenario no formal save mutation":
		var good_hits=source_cues.size()==2 and source_cues.values().all(func(x):return int(x)==1)
		return super.ck(good_hits and seen_tips==expected_tips,"actual two true native onset events, distinct real capacity/current labels on both target actors")
	return good
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):test_sid=int(a.trim_prefix("--school="))
	if not ck(test_sid in [2,3] and h.get_file().begins_with("kx-school-vital-layers-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"private copy of legally trained isolated test slot"):done();return
	var save=disk().profile;var ids=Limit.COURSE_IDS[test_sid]
	if not ck(save.level==103 and save.wins==2 and save.gold==(15 if test_sid==2 else 21) and save.created_role.school_id==test_sid and ids.all(func(id):return save.get("penglai_lessons" if test_sid==2 else "martial_lessons",{}).get("known",{}).has(id)) and (test_sid==2 or Limit.settings().shura_curse_mode=="guide_ordinary"),"actual previous earned four-course chain and explicit historical negative mode if used"):done();return
	if not ck(await start_host(),"actual cold-loaded original assets and legitimate role"):done();return
	process_frame.connect(observe_tips)
	await verify_cap_battle(save,test_sid)
func done():
	evidence["native_presentation"]=scene_details;evidence["native_onset_cues"]=source_cues;evidence["actual_capacity_text"]=seen_tips
	super.done()
