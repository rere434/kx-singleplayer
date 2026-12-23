extends "res://tests/school_assistance_host.gd"
var presentation={};var base_fx=0;var base_snd=0;var old_pet_action="";var qa_seed=""
func action(label:String,id:String,target:String)->bool:
	if id in ["100007","600007"]:
		base_fx=ui.stage.sk_fx.issued_fx;base_snd=ui.stage.sk_fx.issued_sounds;old_pet_action=ui.stage.actors.pet1.action
	return super.action(label,id,target)
func ck(ok:bool,detail:String)->bool:
	var good=super.ck(ok,detail)
	if not good:return false
	if detail!="actual selected enemy command; both real enemies lose HP; player's MP only":return good
	var sid=int(ui.profile.created_role.school_id);var id="100007" if sid==1 else "600007";var ar=ui.stage;var fx=ar.sk_fx;var r=fx.describe(id);var live=ar.actors.hero1;var pet=ui.sim.units.pet1
	var groups=fx.active.filter(func(v):return v.skill_id==id).map(func(v):return v.source_group)
	var source_code=641 if sid==1 else 903;var motion_ok=ar.loaded.hero1 and live.has_source_action(source_code)
	var a=super.ck((live.action=="source:%d"%source_code and live.info().path.ends_with("/%03d.c3"%source_code)) if motion_ok else ar.toast.contains("缺动作%d"%source_code),"actual learned caster's exact native motion or disclosed absence")
	var b=false;var actual_receivers=[]
	if sid==1:
		var q=fx._queue.filter(func(e):return str(e.id)==id and e.ph=="hit")
		var alive=["enemy1","enemy2"].filter(func(t):return ui.sim.units[t].hp>0)
		for y in q:
			var names=y.impact.contacts.map(func(c):return c.id);names.sort();actual_receivers.append(names)
		b=super.ck(q.size()==2 and is_equal_approx(q[0].time,1.8) and is_equal_approx(q[1].time,2.3) and actual_receivers==[["enemy1","enemy2"],alive] and groups==["shhill_scre"] and fx.issued_fx-base_fx==1 and fx.issued_sounds==base_snd and ar.toast.contains("缺3组原演出"),"actual real damage attributed to matching main pet, native screen and two exact contact beats")
	else:
		b=super.ck(groups==["100knife1_conjure"] and fx.issued_fx-base_fx==1 and fx.issued_sounds-base_snd==1 and fx.audio.last_ref.to_lower()=="sound/skill-byzr.wav" and ar.actors.pet1.action==old_pet_action and ar.toast.contains("缺1组原演出"),"actual native shadow graphic and sound without fake pet attack")
	presentation={"id":id,"main_key":pet.source_pet_id,"main_uid":pet.get("assist_uid",""),"main_appearance":pet.source_appearance,"caster_clip":live.info().path,"visible_source_groups":groups,"receivers_by_queued_beat":actual_receivers,"true_sound_calls":fx.issued_sounds-base_snd,"toast":ar.toast}
	# A copy of the actual isolated learned profile, before reward from this
	# fight, for a separate private pixel/animation run. No fabricated skill.
	var out="user://qa-learned-seed.json";var f=FileAccess.open(out,FileAccess.WRITE)
	if f!=null:f.store_buffer(FileAccess.get_file_as_bytes(SLOT));f.close();qa_seed=ProjectSettings.globalize_path(out)
	return a and b
func done():
	super.ck(not presentation.is_empty() and not qa_seed.is_empty(),"actual learned spell and private original render seed receipts")
	evidence["presentation"]=presentation;evidence["render_seed"]=qa_seed
	super.done()
