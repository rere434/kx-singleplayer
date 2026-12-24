extends "res://tests/story_contract_ui.gd"
## Cross-system regression. No direct profile writes, XP grants, battle result assignments, or teleports.
## Real controls are invoked by their signals, not physical mouse; movement/auto timeout accelerated.
const MEDS=["1100000","1100001","1100006","1100007"]
var logbook:Array=[]
func finish()->void:
	if is_instance_valid(ui):ui.free()
	print("EARNED_HERO_ROUTE ",JSON.stringify({"passed":passed,"failed":failures,"receipts":logbook,"scope":"Linux Godot controls and save lifecycle; navigation clock and auto timer advanced without real-time waiting; not pixel/audio/Windows QA"}))
	quit(0 if failures.is_empty() else 1)
func press(b)->bool:
	if b==null or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit();return true
func find_script(n:Node,s:String):
	if n.get_script()!=null and str(n.get_script().resource_path).ends_with(s):return n
	for ch in n.get_children():
		var found=find_script(ch,s)
		if found:return found
	return null
func gear_entry()->bool:
	return click("幻兽与装备") and click("装备与战利品") and ui.screen=="equipment"
func five(u:Dictionary)->Array:return [int(u.max_hp),int(u.max_mp),int(u.atk),int(u.def),int(u.spd)]
func roster_base(id:String)->Array:
	for r in ui.book.encounter.units:
		if r.id==id:return [int(r.hp),maxi(1,roundi(float(r.mp)*float(ui.book.values.mana_pool_scale))),int(r.atk),int(r.def),int(r.spd)]
	return []
func ints(a:Array)->Array:
	var clean=[]
	for x in a:clean.append(int(x))
	return clean
func sum5(a:Array,b:Array)->Array:
	var v=[]
	for i in 5:v.append(int(a[i])+int(b[i]))
	return v
func stacked(base:Array,growth:Array,with_gear:bool)->Array:
	var v=sum5(base,growth)
	if with_gear:
		# Independent oracle from the two actual equipped rows. Never reuse live battle's Gear.apply_stats.
		var ids=["111010","121000"]
		for i in 3:
			var pct=0;var fix=0
			for id in ids:
				var rec:Dictionary=ui.book.catalog.items[id]
				pct+=int(rec.get("unAttrPercentAdd_"+str(i),0));fix+=int(rec.get("unAttrValueAdd_"+str(i),0))
			v[i]=v[i]+roundi(float(v[i])*pct*.01)+fix
	return v
func run()->void:
	root.size=Vector2i(1280,800)
	var iso=OS.get_environment("HOME").simplify_path()
	if not ck(iso.is_absolute_path() and iso.get_file().begins_with("kx-earned-ui-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(iso+"/") and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists("user://connection.json"),"refuse pre-existing/unisolated save"):finish();return
	if not ck(preload("res://tests/vendor_review_fixture.gd").enable(),"explicit ordinary-review compatibility preference"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	if not ck(external.is_absolute_path() and await start_host(),"genuine main scene start from new chosen resource directory"):finish();return
	if not ck(ui.profile.level==13 and ui.profile.xp==0 and ui.profile.gold==0 and ui.profile.wins==0 and not ui.profile.has("hero_training") and ui.profile.inventory.is_empty(),"clean L13 no gold or kit or training"):finish();return
	if not ui.map_picker.is_visible_in_tree():click("地图")
	if not ck(pick_map("5topure05-01") and ui.world_view.state().tile_present==240,"free-roam map selector → fully loaded original local cave"):finish();return
	if ui.world_view.get_node("ExplorationHUD").drawer.visible:click("×")
	for i in 6:
		var w=ui.world_view
		var j=source_btn(w);var page=j.story_page if j!=null else null
		if not ck(j!=null and page!=null and j.story.status(ui.profile).stage==i and not page.nav.disabled and page.act.disabled,"stage "+str(i)+" initially route-only"):finish();return
		if not ck(press(page.nav) and not page.visible,"click route "+str(i)):finish();return
		var count=0
		while w.state().steps_left>0 and count<1600:w._process(.05);count+=1
		var want=["4176","4175","4175","4177","4177","4176"][i]
		if not ck(w.can_talk_source_quest() and w.state().poi_npc_id==want and w.state().cell==w.state().poi_cell,"reached exact NPC after real path "+str(i)):finish();return
		var ev=InputEventKey.new();ev.keycode=KEY_F;ev.pressed=true;w._unhandled_key_input(ev)
		if not ck(page.visible and press(page.act) and int(disk().profile.source_story_contract.stage)==i+1,"F→confirm source quest transfer and read disk "+str(i)):finish();return
		var entry=j.story.status(ui.profile)
		logbook.append({"step":"cave "+str(i+1),"npc":want,"cell":w.state().cell,"movement_ticks":count,"claims":entry.receipts.size(),"level":ui.profile.level,"xp":ui.profile.xp,"gold":ui.profile.gold})
		page.hide()
	if not ck(ui.profile.level==16 and ui.profile.xp==78 and ui.profile.gold==0 and ui.profile.wins==0 and ui.profile.source_story_contract.receipts.size()==3,"earned 378 XP and no silver by three genuine cave settlements"):finish();return
	if not ck(gear_entry() and click("人物配点"),"world → equipment → actual points menu"):finish();return
	var pt=find_script(ui.body,"hero_points_page.gd")
	if not ck(pt!=null and not pt.advance.disabled and not pt.live.enabled,"unenrolled real point account"):finish();return
	var school_index=pt.school.get_item_index(2)
	if not ck(school_index>=0 and pt.school.get_item_text(school_index)=="蓬莱","verified source school ID/name"):finish();return
	pt.school.select(school_index);pt.school.item_selected.emit(school_index);pt.modes.select(1);pt.modes.item_selected.emit(1)
	if not ck(press(pt.advance) and pt.quoted.view.reserve==6 and not disk().profile.has("hero_training") and press(pt.advance) and pt.live.mode=="manual","confirm manual Penglai without retroactive baseline inflation"):finish();return
	if not ck(press(pt.buttons_plus[0]) and press(pt.buttons_plus[0]) and press(pt.advance) and pt.quoted.view.reserve==4 and disk().profile.hero_training.reserve==6 and press(pt.advance),"life+2 only after confirm"):finish();return
	if not ck(ints(disk().profile.hero_training.alloc)==[2,0,0,0,0] and disk().profile.hero_training.reserve==4,"points actually saved in playable profile"):finish();return
	logbook.append({"step":"earned then allocated","level":pt.live.level,"reserve":pt.live.reserve,"alloc":pt.live.alloc,"bonus":pt.live.bonus})
	if not ck(click("返回人物装备") and click("返回探索") and await reload_host(),"cold re-open persisted map and training"):finish();return
	if not ck(ui.world_view.state().map=="5topure05-01" and ints(ui.profile.hero_training.alloc)==[2,0,0,0,0] and int(ui.profile.xp)==78,"exact cave save restored, three receipts intact"):finish();return
	if not ck(click("进入斗法") and ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty(),"normal battle, not original-less training or practice"):finish();return
	var base=roster_base("hero1");var b2=roster_base("hero2");var first_bonus=ui.book.hero_training.bonus(ui.profile)
	if not ck(five(ui.sim.units.hero1)==stacked(base,first_bonus,false) and five(ui.sim.units.hero2)==b2,"nudged real hero one only; both full MP pools correct"):finish();return
	if not ck(click("自动 / 手动") and ui.automated,"start ordinary auto"):finish();return
	var rounds=0;var id=ui.sim.battle_id
	while ui.sim.result=="" and rounds<600:
		ui.auto_t.timeout.emit();rounds+=1;await process_frame
	if not ck(ui.sim.result=="win" and rounds>0 and ui.profile.wins==1 and ui.profile.gold==72 and id in ui.profile.claimed,"first ordinary win supplies the actual shopping silver"):finish();return
	var med=ui.stage.get_node("BattleHUD/BattleMedicine")
	if not ck(press(med.post) and med.window.visible and press(med.kit_btn) and med.kit_btn.disabled and disk().profile.singleplayer_medicine.kit,"first-win inventory actual once-only button"):finish();return
	ck(ui.slot_revision==FileAccess.get_sha256(SLOT),"medicine kit updates same host revision for following merchant purchase")
	for item in MEDS:
		if not ck(int(disk().profile.inventory.get(item,0))==1,"exact medicine kit "+item):finish();return
	logbook.append({"step":"first normal battle","auto_timeouts":rounds,"battle":id,"gold":ui.profile.gold,"wins":ui.profile.wins,"level":ui.profile.level,"xp":ui.profile.xp,"medicines":MEDS})
	med.window.hide()
	if not ck(click("返回地图") and gear_entry() and click("饰品铺 · 单机试营业") and ui.screen=="market","earn-first shop path"):finish();return
	var shop=null
	for node in ui.body.find_children("*","VBoxContainer",true,false):
		if "chosen" in node and "shelf_buttons" in node:shop=node;break
	if not ck(shop!=null and shop.chosen=="111010","open real first charm selection"):finish();return
	if not ck(click("购买此件 ×1") and ui.profile.gold==72,"preview fire charm no payment"):print("EARNED_SHOP ",shop.status.text," chosen=",shop.chosen);finish();return
	if not ck(click("确认购买") and ui.profile.gold==13,"confirm fire charm purchase for 59"):print("EARNED_SHOP ",shop.status.text," gold=",ui.profile.gold);finish();return
	if not ck(click("佩戴") and disk().profile.equipped=="111010","wear purchased fire charm and persist"):print("EARNED_SHOP ",shop.status.text," selected=",shop.chosen," saved=",disk().profile.get("equipped",""));finish();return
	var wrist=ui.body.find_child("Shelf10",true,false)
	if not ck(press(wrist) and click("购买此件 ×1") and click("确认购买") and ui.profile.gold==0 and click("佩戴") and disk().profile.equipment_slots.wrist=="121000","buy and wear wrist for final 13, does not unequip charm"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host(),"full restart after equipping"):finish();return
	if not ck(ui.profile.level==17 and ui.profile.xp==23 and ui.profile.gold==0 and ui.profile.wins==1 and ui.profile.source_story_contract.receipts.size()==3 and ui.profile.equipped=="111010" and ui.profile.equipment_slots.wrist=="121000","separate scenes survived restart, no extra backpay"):finish();return
	if not ck(click("进入斗法") and ui.sim.battle_id!=id and ui.sim.result=="","new ordinary fight after cross-feature save"):finish();return
	var later_bonus=ui.book.hero_training.bonus(ui.profile);var expected=stacked(base,later_bonus,true);var wrong=sum5(stacked(base,[0,0,0,0,0],true),later_bonus);var actual=five(ui.sim.units.hero1)
	if not ck(actual==expected and expected!=wrong and actual!=wrong and five(ui.sim.units.hero2)==b2,"trained stats then equipment percentages rounded once then flat modifiers; second hero unchanged"):finish();return
	var st=ui.book.hero_training.status(ui.profile)
	if not ck(st.reserve==6 and st.alloc==[2,0,0,0,0] and later_bonus!=first_bonus,"new level accrual +2 after real combat win, held in manual reserve"):finish();return
	logbook.append({"step":"worn normal reentry","base":base,"first_l16_growth":first_bonus,"later_l17_growth":later_bonus,"expected_before_gear_then_round":expected,"alternative_gear_before_growth":wrong,"observed":actual,"numeric_order_distinguishable":expected!=wrong,"unaffected_second_hero":b2,"reserve_now":st.reserve,"gold":ui.profile.gold})
	if not ck(click("返回地图") and await reload_host() and ui.profile.wins==1 and ui.profile.claimed.size()==1 and ui.profile.singleplayer_medicine.kit and int(ui.profile.inventory["1100000"])==1,"abandon second battle then re-open: no extra reward, medicine count remains one"):finish();return
	finish()
