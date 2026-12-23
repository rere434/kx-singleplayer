extends "res://tests/school_accuracy_host.gd"
const V=preload("res://fx/secondary_school.gd")
var school_id=0
var cast_counts={}
var hit_cues={}
var source_refs={}
var actual_miss_receipts={}
var known_expected={}
var seen_result_text={}
func action(label:String,id:String,target:String)->bool:
	if not V.ATTR_SIGN.has(id):return super.action(label,id,target)
	var stage=ui.stage;var fx=stage.sk_fx
	if not fx.has_meta("native_attribute_test"):
		fx.set_meta("native_attribute_test",true)
		fx.action_cue.connect(func(s,ph,_code):
			if V.ATTR_SIGN.has(s) and ph=="hit":hit_cues[s]=int(hit_cues.get(s,0))+1)
	var recipients=["pet1","hero2"] if school_id==2 else ["enemy2","enemy1"]
	var speed={};var stat=V.SUPPORT_STATS[id]
	for k in recipients:speed[k]=int(ui.sim.units[k].spd)
	var old_sounds=fx.issued_sounds;var old_fx=fx.issued_fx
	if not super.action(label,id,target):return false
	cast_counts[id]=int(cast_counts.get(id,0))+1
	var delay=1.8 if school_id==2 else 1.
	var q=fx._queue.filter(func(x):return str(x.id)==id and x.ph=="hit")
	var targets=q[0].impact.contacts.map(func(x):return x.id) if q.size()==1 else [];targets.sort();recipients.sort()
	var actor=stage.actors.hero1;var code=612 if school_id==2 else 611
	var raw=fx.describe(id,1);var group=stage._exact_status_ref(id,1).get("name","")
	var native=super.ck(q.size()==1 and q[0].level==1 and is_equal_approx(q[0].time,delay) and targets==recipients and stage.toast.contains("缺3组原演出") and stage.toast.contains("缺原持续状态组") and group==V.GRADED_STATUS[id][0] and stage._exact_status_ref(id,1,true).is_empty() and (actor.action=="source:%d"%code if actor.has_source_action(code) else stage.toast.contains("缺动作%d"%code)) and fx.issued_fx==old_fx,"actual signed attribute original one beat / true targets and honest source gaps "+id)
	native=super.ck(fx.issued_sounds-old_sounds==(1 if id=="300011" else 0) and stage.toast.contains("缺原音")!=(id=="300011"),"actual exact native sound only for skill with original file "+id) and native
	var labels={}
	for uid in recipients:
		var unit=ui.sim.units[uid];var st=Accuracy.state(unit,id)
		if st.is_empty():native=false;continue
		var sign_="+" if int(st.percent)>0 else "−"
		if stat=="spd_pct":labels[uid]="敏捷 %s%d%% · %d→%d · 下轮生效 · %d回合"%[sign_,absi(int(st.percent)),speed[uid],int(unit.spd),int(st.turns)]
		else:
			var chance=float(st.percent)*float(st.scale)
			labels[uid]="%s %s%d · %s判定%s%s百分点 · %d回合"%[V.ATTR_NAMES[stat],sign_,absi(int(st.percent)),"物理" if st.hit_scope=="physical" else "直接","+" if chance>=0. else "−",String.num(absf(chance),2),int(st.turns)]
	if not known_expected.has(id):known_expected[id]=labels
	source_refs[id]={"targets":targets,"beat":delay,"group":group,"toast":stage.toast,"actual_original_audio":fx.issued_sounds-old_sounds}
	return native
func observe():
	if not is_instance_valid(ui) or not is_instance_valid(ui.stage):return
	for id in known_expected:
		for tip in ui.stage.tips:
			if known_expected[id].get(tip.id,"")==tip.text:
				if not seen_result_text.has(id):seen_result_text[id]={}
				seen_result_text[id][tip.id]=tip.text
func actual_miss(s,id:String,who:String)->Dictionary:
	var result=await super.actual_miss(s,id,who);var tries=1;var total_attempts=int(result.attempts);var evades:Array=result.evades
	# More genuine legal attempts, never modify RNG, HP, or save. With a 20%
	# chance, five strikes without an evade is perfectly valid.
	while evades.is_empty() and tries<6 and s.result=="":
		if int(s.units[who].hp)<=0:break
		if not await drive_to("hero1"):break
		var row=s._skill(id)
		if int(s.units.hero1.mp)<int(row.cost):break
		var chosen="pet1" if school_id==2 else "enemy2"
		if not action(str(row.name)+"　·　"+str(row.cost)+" 法力",id,chosen):break
		tries+=1;result=await super.actual_miss(s,id,who);total_attempts+=int(result.attempts);evades.append_array(result.evades)
	if not evades.is_empty():
		ui.auto_t.stop();await create_timer(.35).timeout;ui.auto_t.stop()
		var e=evades[0];var expected=V.attribute_evade_label(e)
		var receipts=ui.stage.tips.filter(func(t):return t.id==e.target and t.text==expected)
		super.ck(V.attribute_evade(e) and not expected.is_empty() and receipts.size()==1 and e.skill=="school_accuracy","true RNG success has exactly one actual attribute evasion text, not extra spell or simulated draw "+id)
		actual_miss_receipts[id]={"attempts":total_attempts,"real_success_after_casts":tries,"event":e,"actual_text":expected,"label_count":receipts.size()}
	else:super.ck(false,"actual legal attempts did not yet yield a real evasion (not claimed): "+id)
	return {"attempts":total_attempts,"evades":evades}
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail.begins_with("correct living actual target/status "):
		var p=detail.trim_prefix("correct living actual target/status ").split("/")
		return super.ck(V.support_status(ui.sim.units[p[1]]).size()>0,"actual remaining signed state visible on native body "+p[1])
	if detail=="no award battle leaves actual slot unchanged":
		return super.ck(hit_cues==cast_counts and seen_result_text==known_expected and source_refs.size()==3 and actual_miss_receipts.size()==1,"all three true states shown, one original hit for every actual cast, exactly one observed real evade and no fake result")
	return good
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):school_id=int(a.trim_prefix("--school="))
	if not ck(school_id in [2,3] and h.get_file().begins_with("kx-school-accuracy-host-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and FileAccess.file_exists(SLOT),"copy of genuinely earned test slot alone"):done();return
	var p=disk().profile;var known=p.get("penglai_lessons" if school_id==2 else "martial_lessons",{}).get("known",{})
	if not ck(p.created_role.school_id==school_id and p.wins==(3 if school_id==2 else 2) and AttributeSkills.COURSE_IDS[school_id].all(func(id):return int(known.get(id,0))==1),"true earlier paid legitimate three I-grade courses under default rules"):done();return
	if not ck(await start_host(),"actual cold normal source and learned original profile"):done();return
	process_frame.connect(observe)
	await verify_accuracy(p,school_id)
func done():
	evidence["actual_native_beat_counts"]=hit_cues;evidence["actual_cast_counts"]=cast_counts;evidence["native_source_refs"]=source_refs;evidence["actual_attribute_popups"]=seen_result_text;evidence["genuine_evasion_receipts"]=actual_miss_receipts
	super.done()
