extends "res://tests/field_encounter_host.gd"
const Audit=preload("res://game/wild_evidence.gd")
func proof():
	var lim=Time.get_ticks_msec()+10000
	while ui.sim.actor.begins_with("enemy") and ui.sim.result=="" and Time.get_ticks_msec()<lim:
		ui.auto_t.timeout.emit();await process_frame
	while ui.stage.get_node("BattleHUD").cast_lock and Time.get_ticks_msec()<lim:await process_frame
	if not click("辅助") or not click("本场敌情 · 来源"):return ""
	var h=ui.stage.get_node("BattleHUD")
	var text=h.foe_proof.content.text if h.foe_proof.visible else ""
	if not h.foe_proof.get_ok_button().is_visible_in_tree():return ""
	h.foe_proof.get_ok_button().pressed.emit();await process_frame
	if h.foe_proof.visible or not click("取消") or h.modes!="order":return ""
	return text
func run():
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-wild-audit-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and not FileAccess.file_exists(SLOT),"isolated temporary blank account"):done();return
	if not ck(await start_host(),"normal asset-backed game"):done();return
	var q=Audit.new();ck(q.load_local(ui.source),"read source")
	var s=q.summary();evidence.census=s
	ck(s.monster_keys==6327 and s.seven_columns==6327 and s.linked_species==672 and s.species_rows==900 and s.magic_to_monster_rows==0,"source cardinality")
	ck(s.named_sections.size()==1 and s.named_sections[0].TypeID=="3120" and s.named_sections[0].MaxLife=="65535" and not q.monster.has("3120"),"single unrelated gang-beast section not joined to wild foes")
	var expected={"300800":[11,"0"],"412600":[2,"0"],"100110":[10,"6101360"],"401800":[11,"6101360"],"211300":[6,"6101342"],"200110":[8,"6101374"],"300110":[41,"0"],"422900":[20,"0"]}
	for id in expected:
		var x=q.describe(id);ck(x.ok and x.monster_count==expected[id][0] and x.linked_skill==expected[id][1] and x.wild_stats==null and x.wild_ai==null and x.rank==null,"eight source joins minus false wild data "+id)
	ck(q.describe("211300").skill.name=="力斩千钧" and q.describe("211300").skill.mp==900 and q.describe("200110").skill.mp==500,"lore & TSV cost link: monkey+daoist")
	ck(q.describe("841100").skill.is_empty() and q.describe("420100").skill.is_empty() and not q.describe("123456789").ok,"same-appearance variants do not borrow skills; unknown row refuses")
	var pre=ui.profile.duplicate(true)
	if not ck(world_pick("hou-pk01") and click("进入斗法") and ui.sim.units.enemy1.skills.is_empty() and ui.sim.units.enemy2.skills.is_empty(),"monkey and daoist actual configured roster: no invented skill"):done();return
	var prior=ui.sim.snapshot();var text=await proof()
	if not ck(text.contains("力斩千钧") and text.contains("化骨伤筋") and text.contains("本场没配置") and text.contains("本机战斗快照"),"actual assisting HUD tells species records, active spells and stats apart"):done();return
	ck(ui.sim.snapshot()==prior and ui.profile==pre,"read-only, no turn, cost or progress")
	if not ck(await win() and click("返回地图") and ui.profile.gold==72 and ui.profile.wins==1,"a real battle unmodified and pays exactly once"):done();return
	if not ck(world_pick("southgate") and click("进入斗法") and ui.sim.units.enemy1.skills==["6101360"] and ui.sim.units.enemy1.max_mp==1040,"original-monster skill ID in active demo configuration; offline MP snapshot"):done();return
	text=await proof()
	ck(text.contains("绝命撕咬") and text.contains("一级耗蓝 900") and text.contains("本场配置了这招") and not text.contains("化骨伤筋"),"same panel reflects actual current enemies, not previous map")
	ck(click("返回地图") and ui.profile.gold==72 and ui.profile.wins==1,"leave second at no extra reward")
	evidence.sample="ordinary comparison: monkey/daoist no skills; sea lion/chief 6101360";done()
