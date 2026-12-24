extends "res://tests/god_power_host.gd"
## True earned cold profile, current real normal battle; no seeded RNG, stats or skills.
const Plan=preload("res://fx/secondary_school.gd")
const A=preload("res://game/school_accuracy_skills.gd")
const States=preload("res://game/school_accuracy.gd")
const Truth={"200009":"magic609_2","200010":"magic610_2","200011":"magic611_2","300009":"magic509_2","300010":"magic510_2","300011":"magic511_2"}
var proof={}
var sid=0
var tier=0
func finish():
	if is_instance_valid(ui):ui.free()
	print("ATTRIBUTE_RANK_REAL_MEDIA ",JSON.stringify({"school":sid,"rank":tier,"passed":passed,"errors":failures,"proof":proof}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--school="):sid=int(a.trim_prefix("--school="))
		if a.begins_with("--verify-rank="):tier=int(a.trim_prefix("--verify-rank="))
	if not ck(sid in [2,3] and tier in [1,12] and h.get_file().begins_with("kx-attribute-native-rank-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"isolated actual already-learned profile"):finish();return
	if not ck(await start_host(),"real cold start"):finish();return
	var p=ui.profile;var initial_wins=int(p.wins);var known=p.get("penglai_lessons" if sid==2 else "martial_lessons",{}).get("known",{})
	var ids=A.COURSE_IDS[sid]
	if not ck(p.created_role.school_id==sid and int(p.wins)>0 and ids.all(func(x):return int(known.get(x,0))==tier),"all three genuinely learned at requested tier"):finish();return
	if not ck(click("进入斗法") and await yuan_turn(),"normal real battle, owner turn"):finish();return
	for id in ids:
		if not await play_one(id):finish();return
	if not ck(await real_finish() and click("返回地图") and ui.profile.wins>initial_wins,"genuine ordinary win and return"):finish();return
	proof.final_wins=ui.profile.wins;finish()
func play_one(id:String)->bool:
	if not ck(await yuan_turn(),"real owner turn "+id):return false
	var s=ui.sim;var stage=ui.stage;var fx=stage.sk_fx;var owner=s.units.hero1
	var sk=s._skill(id);var legal=s.targets(id);var route=fx.describe(id,tier);var plus=sid==2;var act=612 if plus else 611;var expected_delay=1.8 if plus else 1.
	if not ck(SKILL_MATCH(id,sk,route) and not legal.is_empty(),"exact learned cache/route and legal living receiver "+id):return false
	var selected=str(legal.back());var cost=int(sk.cost);var before=int(owner.mp);var sounds0=int(fx.issued_sounds);var fx0=int(fx.issued_fx)
	var expected_motion=stage.actors.hero1.has_source_action(act)
	var before_hp={}
	for v in s.units.values():before_hp[v.id]=int(v.hp)
	var original_slot=FileAccess.get_file_as_bytes(SLOT)
	var r=await actual_cmd(id,selected);ui.auto_t.stop()
	if not ck(r.get("ok",false) and before-int(owner.mp)==cost,"one actual paid action "+id):return false
	var cast_rows=r.events.filter(func(e):return e.kind=="cast" and e.get("skill")==id)
	if not ck(cast_rows.size()==1,"one true cast receipt "+id):return false
	var c=cast_rows[0];var chosen=c.get("attribute_targets",[])
	if not ck(c.rank==tier and c.source_route==route and c.get("source_id")=="hero1" and c.get("source_body")==owner.source_appearance and c.get("target")==selected and c.get("target_body")==s.units[selected].source_appearance and chosen is Array and chosen.size()==mini(legal.size(),int(sk.targets)) and c.target_count==chosen.size() and selected in chosen and chosen.all(func(x):return x in legal),"rank, cost, exact source body and selected actual per-rank targets "+id):return false
	var applied=[];var resisted=[];var labels={}
	for e in r.events:
		if e.get("skill")!=id or e.get("kind") not in ["buff","debuff","resist"]:continue
		if not ck(e.target in chosen and e.get("attempt_rank")==tier and e.get("source_id")=="hero1" and e.get("source_body")==owner.source_appearance and e.get("target_body")==s.units[e.target].source_appearance and e.rank==tier,"actual attempt and original identity "+id):return false
		if e.kind=="resist":
			resisted.append(e.target);continue
		if not ck(e.refreshed and e.kind==("buff" if plus else "debuff") and Plan.support_result(id,e) and States.state(s.units[e.target],id).get("rank")==tier and States.state(s.units[e.target],id).get("source_body")==owner.source_appearance and States.state(s.units[e.target],id).get("target_body")==s.units[e.target].source_appearance and States.state(s.units[e.target],id).get("percent")==e.percent,"actual fresh rank/state effect "+id):return false
		applied.append(e.target);labels[e.target]=Plan.support_label(e)
	if not ck(applied.size()+resisted.size()==chosen.size() and not applied.is_empty() and (applied+resisted).all(func(x):return (applied+resisted).count(x)==1),"one actual state or resistance for each selected seat "+id):return false
	var q=fx._queue.filter(func(v):return str(v.id)==id and v.ph=="hit")
	var factor=float(stage.last_presentation.get("scale",1.))
	var raw_time=float(q[0].time)/maxf(factor,.001) if q.size()==1 else -1.
	var looks=q[0].get("impact",{}).get("contacts",[]).map(func(v):return v.id) if q.size()==1 else []
	looks.sort();applied.sort()
	if not ck(q.size()==1 and int(q[0].level)==tier and is_equal_approx(raw_time,expected_delay) and looks==applied,"single original hit phase only on true fresh same-rank recipients "+id):return false
	if not ck(stage._exact_status_ref(id,tier).get("name")==Truth[id] and stage._exact_status_ref(id,tier,true).is_empty(),"exact independent persistent source and genuinely NULL periodic row "+id):return false
	var has_audio=fx.audio.source_length(route.sounds.attack)>0
	if not ck(fx.issued_fx==fx0 and fx.issued_sounds==sounds0+int(has_audio) and has_audio==(id=="300011") and (not has_audio or fx.audio.last_ref.to_lower()==route.sounds.attack) and stage.toast.contains("缺3组原演出") and (has_audio or stage.toast.contains("缺原音")) and (stage.actors.hero1.action=="source:"+str(act) if expected_motion else stage.toast.contains("缺动作"+str(act))),"actual own motion if present, exact original sound or explicit absence, no borrowed groups "+id):return false
	var displayed={};var until=Time.get_ticks_msec()+14000
	while Time.get_ticks_msec()<until:
		for tip in stage.tips:
			if labels.has(tip.id) and tip.text==labels[tip.id]:displayed[tip.id]=true
		if not stage.presentation_blocked() and displayed.size()==applied.size():break
		await process_frame
	if not ck(displayed.size()==applied.size() and applied.all(func(x):return displayed.has(x)) and s.units.values().all(func(v):return int(v.hp)==before_hp[v.id]) and fx.issued_fx==fx0 and fx.issued_sounds==sounds0+int(has_audio) and FileAccess.get_file_as_bytes(SLOT)==original_slot,"actual status popup, no repeated HP loss, no mid-battle save or borrowed media "+id):return false
	proof[id]={"rank":tier,"cost":cost,"source_action":act,"owner_motion_present":expected_motion,"raw_contact_seconds":raw_time,"selected":chosen,"applied":applied,"resisted":resisted,"state_group":Truth[id],"sound":route.sounds.attack,"sound_requests":int(has_audio)}
	return true
func SKILL_MATCH(id:String,sk:Dictionary,route:Dictionary)->bool:
	return not route.is_empty() and sk.get("rank")==tier and sk.get("route_proof")==route and id in ui.sim.units.hero1.skills
