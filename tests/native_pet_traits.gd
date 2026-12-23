extends "res://tests/journey_ui.gd"
const Birth=preload("res://game/role_creation.gd")
const Nat=preload("res://game/native_pet_traits.gd")
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Growth=preload("res://game/progression.gd")
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("NATIVE_TRAITS ",JSON.stringify({"checks":passed+failures.size(),"errors":failures,"results":stations}));quit(0 if failures.is_empty() else 1)
func get_form(n,method):
	if n.has_method(method):return n
	for ch in n.get_children():
		var x=get_form(ch,method);if x!=null:return x
	return null
func first_hit(book,profile,seed_value):
	var sim=Sim.new().setup(book);sim.start(profile,seed_value)
	for i in 20:
		if sim.actor=="pet1":break
		sim.act("defend",sim.actor)
	if sim.actor!="pet1":return {"ok":false}
	var h1=sim.units.enemy1.hp;var h2=sim.units.enemy2.hp
	var res=sim.act("attack","enemy1");var markers=res.events.filter(func(x):return x.kind=="native_splash")
	return {"ok":res.ok,"main":h1-sim.units.enemy1.hp,"neighbor":h2-sim.units.enemy2.hp,"markers":markers.size(),"source_id":markers[0].skill if not markers.is_empty() else "","sim":sim}
# Loading native traits also loads the independently verified original monster catalog.
# Its two source tags are used by the source-backed monkey's stun and the journal; the
# unnamed, untrained legacy party must still behave exactly as its no-source control.
# Ignore NOTHING else, and require the exact known tags (not a generic field filter).
func legacy_units_equal(a:Dictionary,b:Dictionary)->bool:
	var expected={"enemy1":"300800","enemy2":"412600"}
	if a.size()!=6 or b.size()!=6:return false
	var normalized=b.duplicate(true)
	for id in a:
		if not normalized.has(id) or a[id].has("original_monster_target"):return false
		var u=normalized[id]
		if expected.has(id):
			if u.get("side")!="enemy" or u.get("source_type")!=expected[id] or u.get("original_monster_target")!=true:return false
			u.erase("original_monster_target")
		elif u.has("original_monster_target"):return false
	return a==normalized
func legacy_state_equal(a,b)->bool:
	return legacy_units_equal(a.units,b.units) and a.actor==b.actor and a.order==b.order and a.pos==b.pos and a.round_no==b.round_no and a.result==b.result and a.last_message==b.last_message and a.rng.state==b.rng.state and a._pet_rows.is_empty() and b._pet_rows.is_empty() and a._school_rows.is_empty() and b._school_rows.is_empty() and a.relief==null and b.relief==null and a.local_boss_armor_pct==0 and b.local_boss_armor_pct==0
func legacy_play(a,b,p:Dictionary,seed_value:int)->Dictionary:
	var untouched=p.duplicate(true)
	a.start(p,seed_value);b.start(p,seed_value)
	var report={"ok":false,"seed":seed_value,"steps":0,"cast":{},"round":0,"result":""}
	while report.steps<400:
		if not legacy_state_equal(a,b) or p!=untouched or FileAccess.file_exists(SLOT):return report
		if a.result!="":
			report.round=a.round_no;report.result=a.result
			# A genuine default encounter, not a pair of inert/equally broken simulators.
			report.ok=a.result=="win" and report.steps>0 and report.cast.has("100008") and report.cast.has("6102319") and report.cast.has("6100003") and report.cast.has("6101360") and report.cast.has("6101364")
			report.final_hp_mp={}
			for id in a.units:report.final_hp_mp[id]=[a.units[id].hp,a.units[id].mp]
			return report
		if a.actions()!=b.actions():return report
		for row in a.actions():
			if a.targets(row.id)!=b.targets(row.id):return report
		var ra=a.auto_step();var rb=b.auto_step()
		if not ra.ok or ra!=rb:return report
		report.steps+=1
		for e in ra.events:
			if e.kind=="cast":report.cast[e.skill]=int(report.cast.get(e.skill,0))+1
	return report
func run()->void:
	root.size=Vector2i(1280,760)
	var d=OS.get_environment("KX_TRAIT_TMP");if not ck(d.is_absolute_path() and d.get_file().begins_with("kx-traits-") and ProjectSettings.globalize_path(SLOT).begins_with(d+"/") and not FileAccess.file_exists(SLOT),"isolated fresh save"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var b=Book.new();var control=Book.new();b.setup();control.setup()
	var start=Time.get_ticks_msec();var result=b.load_native_traits(external);var took=Time.get_ticks_msec()-start
	if not ck(result.ok and b.native_traits.stats.species==6 and b.native_traits.stats.ordinary_steps==72,"six distinct species x12 normal star rows: "+str(result)):finish();return
	var index=b.native_traits
	ck(index.stats.confirmed_core_steps==89 and index.stats.core_conflicts==1 and index.conflicts["402700"][10].table.has("619720201") and not index.conflicts["402700"][10].tips.has("619720201"),"89 core rows match 2 tables; 1 source conflict preserved")
	var create=Birth.new();create.load_local(external);var gp=Growth.new().setup(b)
	var sources={}
	for k in 6:
		var id=Birth.TYPE_BY_SCHOOL[k+1];var v=index.view(id,0);var mid=index.view(id,6);sources[id]=create.candidate(gp,k+1,0,"初见").profile
		ck(v.gate==0 and v.next==5 and not v.current.is_empty() and mid.gate==5 and mid.next==10 and index.view(id,92).next==-1 and index.view(id,151).is_empty(),"star navigation "+id)
		for row in v.current:
			for sk in row.skills:
				if not ck(sk.code==sk.id+str(sk.level).pad_zeros(2) and sk.name!="","skill source linked in normal row"):finish();return
	var ss=sources["402700"].duplicate(true);var clone=ss.duplicate(true);var s0=Sim.new().setup(control);var s1=Sim.new().setup(b)
	s0.start(ss,7);s1.start(ss,7)
	ck(s1.units.pet1.max_hp==roundi(1.05*s0.units.pet1.max_hp) and s1.units.pet1.hp==s1.units.pet1.max_hp and s1.units.pet1.atk==s0.units.pet1.atk and ss==clone,"snow ape HP+5% as battle-only bonus; melee classifier unsupported")
	var hp=[s0.units.pet1.max_hp,s1.units.pet1.max_hp]
	index.apply_start(s1.units.pet1,ss.pets.starter);ck(s1.units.pet1.max_hp==hp[1],"no stacking when initial passive is applied twice")
	var orig=index.spells["619908301"].desc;index.spells["619908301"].desc="未知含义";s1.start(ss,7);ck(s1.units.pet1.max_hp==s0.units.pet1.max_hp and not s1.units.pet1.has("native_hp_percent"),"source description mismatch fails closed rather than enabling hardcoded stat");index.spells["619908301"].desc=orig
	ss.pets.starter.deployed=false;s1.start(ss,7);ck(not s1.units.values().any(func(u):return u.has("native_hp_percent")),"no reserve native pet passive")
	var old=gp.new_profile();var untouched=old.duplicate(true)
	s0.start(old,3);s1.start(old,3)
	ck(not old.has("created_role") and not FileAccess.file_exists(SLOT) and control.pet_arts.monster_types.is_empty() and b.pet_arts.monster_types.has("300800") and b.pet_arts.monster_types.has("412600") and legacy_state_equal(s0,s1),"legacy party identical except the two exact, verified enemy-source tags")
	# Show that the comparison still rejects unrelated changes, absence or false tags.
	var altered=s1.units.duplicate(true);altered.hero1.hp-=1
	var hp_rejected=not legacy_units_equal(s0.units,altered)
	altered=s1.units.duplicate(true);altered.pet1.skills.append("6101374")
	var skill_rejected=not legacy_units_equal(s0.units,altered)
	altered=s1.units.duplicate(true);altered.enemy1.original_monster_target=false
	var false_rejected=not legacy_units_equal(s0.units,altered)
	altered=s1.units.duplicate(true);altered.enemy2.erase("original_monster_target")
	var missing_rejected=not legacy_units_equal(s0.units,altered)
	altered=s1.units.duplicate(true);altered.pet1.original_monster_target=true
	ck(hp_rejected and skill_rejected and false_rejected and missing_rejected and not legacy_units_equal(s0.units,altered),"legacy equivalence rejects stat/skill changes and any wrong or missing source tag")
	for sd in [3,17,31]:
		var check=legacy_play(s0,s1,old,sd)
		ck(check.ok and old==untouched and not FileAccess.file_exists(SLOT),"full legacy battle: actions, targets, spell events, order, HP/MP/status, RNG, outcome and no save mutation (seed "+str(sd)+")")
		stations.append({"legacy_no_source_vs_source":check})
	for id in ["402600","301800"]:
		var p=sources[id];var good=0;var bad=0;var hits=0;var misses=0
		for i in range(1,65):
			var a=first_hit(b,p,i);var z=first_hit(control,p,i)
			if a.ok and z.ok and a.main==z.main and z.neighbor==0 and a.markers<=1:good+=1
			else:bad+=1
			if a.markers==1 and a.neighbor>0 and a.source_id==("6103024" if id=="402600" else "6102024"):hits+=1
			elif a.markers==0 and a.neighbor==0:misses+=1
		ck(good==64 and bad==0 and hits>0 and misses>0 and hits+misses==64,"same-seed and same normal target: true seeded hit AND genuine miss "+id)
		stations.append({"type":id,"trials":64,"procs":hits,"no_proc":misses,"control_neighbor_damage":0})
	var p=sources["402600"];var x=s1.start(p,1);var before_rng=s1.rng.state;var lost=s1.units.enemy2.hp;s1.units.enemy2.hp=0;var es=[];index.after_basic(s1,es,s1.units.pet1,s1.units.enemy1,100)
	ck(es.is_empty() and s1.rng.state==before_rng and s1.units.enemy2.hp==0,"no proc/rng on a nonexistent live neighbor")
	s1.units.enemy2.hp=lost
	var cfg=JSON.parse_string(FileAccess.get_file_as_string(Nat.POLICY));for inv in [null,{"chance":100},{"splash_damage_percent":150.5},{"splash_damage_percent":-1},{"splash_damage_percent":"50"},{"splash_damage_percent":true},{"splash_damage_percent":201}]:ck(not Nat.rules(cfg,inv).ok,"invalid override refused "+str(inv))
	var f=FileAccess.open(Nat.OVERRIDE,FileAccess.WRITE);f.store_string('{"splash_damage_percent":0}');f.close();var m=Book.new();m.setup();ck(m.load_native_traits(external).ok and m.native_traits.policy.splash_damage_percent==0,"actual disk override")
	var off=first_hit(m,p,1);ck(off.neighbor==0 and off.markers==0,"explicit zero adjustment disables splash only")
	f=FileAccess.open(Nat.OVERRIDE,FileAccess.WRITE);f.store_string('{"splash_damage_percent":100}');f.close()
	ck(m.load_native_traits(external).ok and m.native_traits.policy.splash_damage_percent==100,"100% source reload reads on-disk local tuning")
	var procs_match=0;var scaled=0
	for sd in range(1,33):
		var half=first_hit(b,p,sd);var full=first_hit(m,p,sd)
		if half.ok and full.ok and half.markers==full.markers and half.main==full.main:procs_match+=1
		if full.markers==1 and absi(int(full.neighbor)-2*int(half.neighbor))<=1:scaled+=1
	ck(procs_match==32 and scaled>0,"at 100% same primary hit/proc but twice neighbor damage vs local 50% within rounding")
	stations.append({"local_100pct_seed_checks":32,"proc_and_damage_scale_qualified":scaled})
	f=FileAccess.open(Nat.OVERRIDE,FileAccess.WRITE);f.store_string('{"splash_damage_percent":50}');f.close()
	ui=load("res://app/main.tscn").instantiate();root.add_child(ui);var until=Time.get_ticks_msec()+60000
	while ui.scan_result.is_empty() and Time.get_ticks_msec()<until:await process_frame
	if not ck(ui.scan_result.get("ok",false) and click("创建人物 · 选择原生幻兽"),"actual new-account entry"):finish();return
	var form=get_form(ui.body,"_select_school")
	if not ck(form!=null and click("蓬莱"),"select source species on original creation page"):finish();return
	form.name_input.text="竹露";form.name_input.text_changed.emit("竹露")
	if not ck(click("体验养宠") and click("核对创建信息") and click("确认新建并保存"),"save native pet via real controls"):finish();return
	await process_frame;await process_frame
	ui.capture_page(2);var page=get_form(ui.body,"build_roster");page.pick_seat(0)
	if not ck(page.native_card.is_visible_in_tree() and page.native_card.natural.text.contains("40%") and page.native_card.natural.text.contains("0 星") and page.native_card.natural.text.contains("气体蔓延"),"deployed-pet card active 0 stars: "+page.native_card.natural.text):finish();return
	if not ck(click("查看特性、技能与内丹的区别") and page.native_card.details.is_visible_in_tree() and page.native_card.details.text.contains("下一档 · 普通 5 星") and page.native_card.details.text.contains("29500"),"open source detail current/next/core: "+page.native_card.details.text.left(300)):finish();return
	if not ck(click("返回探索") and click("进入斗法") and ui.sim.units.pet1.native_splash_id=="6103024","ordinary battle from saved UI, source passive present"):finish();return
	if not ck(click("自动 / 手动"),"enter actual auto battle via HUD"):finish();return
	var ticks=0;var procs=0
	while ui.sim.result=="" and ticks<360:
		ui.auto_t.timeout.emit();ticks+=1
		if ui.sim.last_message.contains("伤及无辜"):procs+=1
		await process_frame
	if not ck(ui.sim.result=="win" and disk().profile.pets.starter.xp>0 and disk().profile.pets.starter.attrs.hp==870,"ordinary win rewards identity and does not persist transient buff"):finish();return
	stations.append({"ordinary_acts":ticks,"ui_passive_reports":procs})
	if not ck(await reload_host() and click("进入斗法") and ui.sim.units.pet1.native_splash_id=="6103024" and ui.sim.units.pet1.source_type=="402600","real reload preserves identity and rebuilds effects from source without duplicating"):finish();return
	ck(index.load_local("").ok==false and index.rows.is_empty() and index.view("402600",0).is_empty(),"invalid source switch clears earlier cache and grants nothing")
	stations.append({"ordinary":72,"core_agree":89,"core_conflict":1,"initial_load_ms":took,"ape_hp_control_to_real":hp});finish()
