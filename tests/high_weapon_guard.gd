extends "res://tests/high_armor_guard.gd"
const School=preload("res://game/school_weapon.gd")
const SchoolSrc=preload("res://game/school_weapon_source.gd")
const Sword=preload("res://game/sword_source.gd")
const Iron=preload("res://game/iron_weapon.gd")
const XP=preload("res://game/xp_gem_reward.gd")
func finish():
	print("HIGH_WEAPON_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func school(s,p,op:String,id:String="")->bool:
	if id!="" and not s.select_item(id):return false
	var q=s.quote(p,op);return q.ok and s.commit(p,saved).ok
func attack_model(b,p,svc):
	b.iron_weapon_facts=svc.facts_for(Iron.hand(p)).duplicate(true)
	var sim=Sim.new().setup(b);sim.start(p,444);return sim
func run():
	var home=OS.get_environment("HOME");var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	if not ck(home.get_file().begins_with("kx-high-weapon-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and not FileAccess.file_exists("user://high-armor-fixture.json") and src.is_absolute_path(),"strict isolated high-level weapon fixture"):finish();return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.load_additions(src);b.armor.load_local(src)
	var grade=b.quality_source.weapon_grade
	print("HIGH_WEAPON_COUNTS ",grade.rows.size(),"/",grade.advanced_rows.size(),"/",grade.advanced_edges.size(),"/",grade.advanced_levels.size()," addition ",b.addition_source.weapon_rows.size())
	if not ck(grade.rows.size()==280 and grade.edges.size()==224 and grade.advanced_rows.size()==760 and grade.advanced_edges.size()==608 and grade.advanced_levels.size()==760,"152 high families with five native quality forms, 608 quality and 760 level edges"):finish();return
	for id in grade.advanced_levels:
		var dest=grade.advanced_levels[id];var old=grade.row(id);var target=grade.row(dest)
		ck(int(dest)==int(id)+10 and old.school==target.school and old.class==target.class and old.quality_rank==target.quality_rank and target.required_skill==old.required_skill+1 and target.required_skill>=8 and target.required_skill<=26 and target.level>=71 and target.level<=200,"actual same class, grade and original next proficiency "+dest)
	var f=Forge.new();var s=Socket.new();var repair=Repair.new();var q=Qual.new().setup(b.quality_source);var add=Add.new()
	if not ck(f.load_local(src).ok and f.advanced_routes.size()==1720 and f.weapon_routes.size()==48 and f.weapon_graded_routes.size()==192 and s.setup(src,b.socket_source) and repair.setup(src) and add.setup(src,b.addition_source) and s.facts.weapon_advanced_items.size()==760 and repair.facts.weapon_advanced_items.size()==760 and b.addition_source.weapon_rows.size()==1040,"all original advanced socket/durability; eight addition families, dagger ordinary-only, prior 360 routes retained"):finish();return
	for id in grade.advanced_rows:
		ck(b.addition_source.has(id) and (not id.begins_with("570") or b.addition_source.row(id).bonus.size()==12),"actual original addition cap gate "+id)
	var grow=Growth.new().setup(b);var role=Role.new();role.load_local(src);var p=role.candidate(grow,3,1,"高阶轮验证","adventure").profile
	p.level=130;p.wins=14;p.gold=40000
	var svc=School.new()
	if not ck(svc.load_catalog(src,p,grade) and svc.entries.size()==14 and svc.grade_entries.has("431070") and svc.grade_entries.has("431124") and not svc.entries.has("431070"),"two genuine low class shelves, high candidates not retail"):finish();return
	ck(svc.select_item("431070") and not svc.check(p,"buy").ok,"cannot buy high white even though source candidate exists")
	if not ck(school(svc,p,"buy","431000") and school(svc,p,"wear","431000"),"actual ordinary starter wheel and valid right hand"):finish();return
	for rank in range(2,8):
		if not ck(school(svc,p,"train") and School.skill(p,"431",svc.policy)==rank and School.skill(p,"440",svc.policy)==1,"separate paid proficiency rank "+str(rank)):finish();return
	var id="431060";var graded="431061";var next="431071"
	if not ck(school(svc,p,"buy",id) and school(svc,p,"wear",id) and Iron.hand(p)==id and svc.facts_for(id).visual=="","actual Lv61 wheel: no fabricated model"):finish();return
	# Genuine physical two holes, damage and XP gems; no reuse of another weapon's effects.
	if not ck(action(s,p,"buy_blood3") and action(s,p,"open_blood3") and action(s,p,"open_weapon",id) and action(s,p,"buy_gem","","8001004") and action(s,p,"inlay",id,"8001004") and action(s,p,"buy_blood10") and action(s,p,"open_blood10") and action(s,p,"open_weapon2",id) and action(s,p,"buy_gem","","8001012") and action(s,p,"inlay",id,"8001012",2),"real purchases weapon blood-stone first/second hole, direct damage +250 and XP10%"):finish();return
	if not ck(smith(add,p,"buy") and smith(add,p,"open") and smith(add,p,"add",id) and State.record(p,id).rank==1,"real purchased +1 addition on this unique physical item"):finish();return
	var mark=State.record(p,id).duplicate(true)
	if not ck(smith(q,p,"buy") and smith(q,p,"mend",id) and Iron.hand(p)==graded and State.record(p,graded)==mark,"quality1 retains this exact item and sole receipt"):finish();return
	var first=attack_model(b,p,svc);var initial=first.units.hero1.duplicate(true)
	if not ck(forge(f,p,Forge.STONE) and not f.preview(p,graded).ok and School.skill(p,"431",svc.policy)==7,"real original rank8 gate even with bought strengthened stone"):finish();return
	var old=p.duplicate(true);var learn=svc.quote(p,"train")
	ck(learn.ok and not svc.commit(p,func(_p):return {"ok":false}).ok and p==old,"failed high proficiency transaction atomic")
	if not ck(school(svc,p,"train") and School.skill(p,"431",svc.policy)==8 and School.skill(p,"440",svc.policy)==1,"real higher native row 8 / separate other class unchanged"):finish();return
	var off=f.quote(p,graded);old=p.duplicate(true)
	ck(off.ok and not f.commit(p,off.token,func(_p):return {"ok":false}).ok and p==old,"failed higher weapon write preserves exactly stone and receipt")
	if not ck(forge(f,p,graded) and Iron.hand(p)==next and State.record(p,next)==mark and p[School.RECEIPTS].get(next)==1 and not p[School.RECEIPTS].has(graded) and f.stone_stock(p)==0,"actual original Lv61→71 paid stone, exact UID, two holes, +1 and receipt"):finish();return
	var after=attack_model(b,p,svc)
	ck(after.units.hero1.atk>initial.atk and after.units.hero1.socket_weapon_damage==250 and XP.capture(p,b,true).raw_percent==10 and after.units.hero2.atk==first.units.hero2.atk,"real higher attack, actual owner damage/XP gem and companion unchanged")
	if not ck(smith(q,p,"buy") and smith(q,p,"mend",next) and Iron.hand(p)=="431072" and State.record(p,"431072")==mark,"high weapon quality2 transaction preserves this unique physical item"):finish();return
	next="431072"
	for rank in range(9,14):
		var dest=str(int(next)+10)
		if not ck(school(svc,p,"train") and School.skill(p,"431",svc.policy)==rank and forge(f,p,Forge.STONE) and forge(f,p,next) and Iron.hand(p)==dest and State.record(p,dest)==mark and p[School.RECEIPTS].get(dest)==1 and not p[School.RECEIPTS].has(next),"actual native higher rank and same grade receipt "+dest):finish();return
		next=dest
	ck(next=="431122" and f.target(next)=="431132" and not svc.training_offer(p).ok and School.skill(p,"431",svc.policy)==13,"historical Lv121 rank13 checkpoint; next Lv131 requires higher character")
	var cold=Disk.read_json("user://high-armor-fixture.json").value;var reload=School.new()
	if not ck(reload.load_catalog(src,cold,grade) and reload.equipped_state(cold,true).ok and Iron.hand(cold)==next and reload.facts_for(next).visual=="" and not reload.check(cold,"buy").ok and JSON.parse_string(JSON.stringify(State.record(cold,next)))==JSON.parse_string(JSON.stringify(mark)),"actual cold reload of high grade receipt, no fake visual or retail"):finish();return
	var final=attack_model(b,cold,reload).units.hero1
	ck(final.atk>after.units.hero1.atk and final.socket_weapon_damage==250 and XP.capture(cold,b,true).raw_percent==10,"cold true attack, direct extra damage and XP")
	var missing=Sword.review(src,1,"420070",Sword.catalog(src),grade)
	ck(not missing.ok and grade.advanced_rows.has("420070"),"known high sword numeric candidate does not bypass missing original mesh/explicit look on sample")
	print("HIGH_WEAPON_RESULT ",JSON.stringify({"fixture_level":130,"fixture_wins":14,"initial_attack":initial.atk,"first_high_attack":after.units.hero1.atk,"final_attack":final.atk,"id":next,"uid":State.record(cold,next).uid,"rank":School.skill(cold,"431",reload.policy),"other_rank":School.skill(cold,"440",reload.policy),"gold":cold.gold,"sword_missing":missing.message}))
	finish()
