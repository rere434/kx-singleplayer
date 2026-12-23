extends "res://tests/school_healing_ranks_host.gd"
const V=preload("res://fx/secondary_school.gd")
var contacts_by_root={}
var native_cues={}
var missing_ticks={}
var source_audio={}
var prior_actor
func action(label:String,id:String,target:String)->bool:
	if not id in V.RECOVERY_GRADED:return super.action(label,id,target)
	var stage=ui.stage;var fx=stage.sk_fx
	if not fx.has_meta("test_native_hook"):
		fx.set_meta("test_native_hook",true)
		fx.action_cue.connect(func(s,ph,_code):
			if s in V.RECOVERY_GRADED and ph=="hit":native_cues[s]=int(native_cues.get(s,0))+1)
		fx.asset_missing.connect(func(s,field,key,_why):
			if s in ["200024","200083"] and field=="strEventEffect" and key=="magic_200024":missing_ticks[s]=int(missing_ticks.get(s,0))+1)
	var tier=5 if id=="200083" else 12;var recipients=["hero2"] if id in ["200020","200024","200032"] else ["hero1","hero2","pet1"]
	var old_sounds=fx.issued_sounds
	if id=="200032":
		prior_actor=stage.actors.hero2;var hud=stage.get_node("BattleHUD")
		if not click("法术") or not click(label) or hud.chosen!=id or stage._target_at(stage._foot(target))!=target:return false
		var mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=stage._foot(target);stage._gui_input(mouse)
	elif not super.action(label,id,target):return false
	var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit");var targets=q[0].impact.contacts.map(func(x):return x.id) if q.size()==1 else [];targets.sort();recipients.sort()
	var raw=fx.describe(id,tier);var missing=raw.groups.map(func(x):return x.name).all(func(k):return not fx.groups.get(k,{}).has("src"))
	var actor=stage.actors.hero1
	var art_count=2 if id!="200007" else 3
	var ok=super.ck(q.size()==1 and int(q[0].level)==tier and is_equal_approx(q[0].time,1.8) and targets==recipients and missing and stage.toast.contains("%d阶"%tier) and stage.toast.contains("缺%d组原演出"%art_count) and (actor.action=="source:612" if actor.has_source_action(612) else stage.toast.contains("缺动作612")),"actual high-rank exact original cast, recipients, timing and honest media gaps "+id)
	var issued=fx.issued_sounds-old_sounds;source_audio[id]=issued
	ok=super.ck(issued==(1 if id=="200032" else 0) and stage.toast.contains("缺原音")==(id!="200032"),"actual original audio only for verified original revive "+id) and ok
	if id in V.GRADED_STATUS:
		var state_ref=stage._exact_status_ref(id,tier)
		var tick_ref=stage._exact_status_ref(id,tier,true)
		ok=super.ck(state_ref.get("name")==V.GRADED_STATUS[id][0] and (tick_ref.is_empty() if id=="200007" else tick_ref.get("name")=="magic_200024") and stage.toast.contains("缺原持续状态组"),"actual exact independent original grade status and periodic source "+id) and ok
	contacts_by_root[id]={"grade":tier,"targets":targets,"groups":raw.groups.map(func(x):return x.name),"delay":1.8,"toast":stage.toast}
	if id=="200032":
		ok=super.ck(stage.actors.hero2==prior_actor and not stage.flags.hero2.has("ko") and stage.actors.hero2.action=="idle","actual grade-XII revive click restores same original live actor and cancels obsolete KO") and ok
	return ok
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail=="all four no-award actual fights leave formal bytes unchanged":
		return super.ck(native_cues.size()==5 and native_cues.values().all(func(n):return int(n)==1) and missing_ticks=={"200024":5,"200083":9},"actual individual five native casts/one beat each and fourteen true grade-bound periodic requests; no invented recast")
	return good
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-school-healing-ranks-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"private copy of true legitimate trained test slot"):done();return
	var save=disk().profile;var known=save.get("penglai_lessons",{}).get("known",{})
	if not ck(save.level==193 and save.wins==4 and V.RECOVERY_GRADED.all(func(id):return int(known.get(id,0))==(5 if id=="200083" else 12)),"actual four wins and all five grade chains learned under strict default"):done();return
	if not ck(await start_host(),"actual cold original source and learned character"):done();return
	await verify_healing(save)
func done():
	evidence["native_original_presentation"]=contacts_by_root;evidence["native_one_beat"]=native_cues;evidence["actual_missing_original_tick_group"]=missing_ticks;evidence["intended_original_audio_issued"]=source_audio
	super.done()
