extends "res://tests/school_healing_ranks_host.gd"
const ID="6100003"
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("MANUAL_SPELL_HISTORY_FIELD ",JSON.stringify({"passed":passed,"failed":failures,"evidence":evidence,"slot":ProjectSettings.globalize_path(SLOT)}));quit(0 if failures.is_empty() else 1)
func gate(h)->bool:
	var until=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<until:
		ui.auto_t.stop()
		if not h.cast_lock and not ui.battle_presentation_blocked():return true
		await process_frame
	return false
func button_in(menu,key:String):
	for b in menu.find_children("*","Button",true,false):
		if str(b.get_meta(key,""))==ID:return b
	return null
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-spell-history-play-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated genuine existing slot"):done();return
	var p=disk().profile
	if not ck(p.created_role.name=="双轮" and p.wins==3 and p.gold==30 and await start_host(),"real three-win ordinary role; no skill/MP injection"):done();return
	ui.enter_battle();var s=ui.sim;var h=ui.stage.get_node("BattleHUD");var m=h.spell_history
	if not ck(ui.screen=="battle" and not ui.training and await drive_to("hero2") and await gate(h),"actual companion input in regular field"):done();return
	var u=s.units.hero2;var mp=u.mp;h.open_mode("magic");var b=button_in(h.menu,"skill_id");var r=m.action(s,ID)
	if not ck(is_instance_valid(b) and not b.disabled and r.name=="彗星乱舞" and int(r.cost)==150 and mp>=r.cost*2 and button_in(h.menu,"recent_spell_id")==null,"genuine paid ability, MP and no fabricated history at field entry"):done();return
	b.pressed.emit();if not ck(h.modes=="aim" and h.chosen==ID and h.menu.get_node_or_null("RepeatOnLastRealTarget")==null and mp==u.mp,"first choice explicitly requires a target; no charge"):done();return
	ui.on_arena_target("hero1")
	if not ck(s.actor=="hero2" and u.mp==mp and m.entries(s).is_empty(),"an invalid ally fails to record a spell or spend MP"):done();return
	var ids=s.targets(ID);var target=""
	for id in ids:
		if target=="" or s.units[id].hp>s.units[target].hp:target=id
	if not ck(target in ["enemy1","enemy2"],"actual highest-HP native foe selected to withstand two genuine casts"):done();return
	var v=s.units[target];var start_hp=int(v.hp);var rid=s.battle_id
	ui.on_arena_target(target);ui.auto_t.stop()
	var first=s.last_message;var after1=int(v.hp);var first_mp=int(u.mp);var entries=m.records.get("hero2",[])
	if not ck(s.actor!="hero2" and first_mp==mp-150 and entries.size()==1 and entries[0].id==ID and entries[0].target==target and is_same(entries[0].to,v) and v.hp>0,"first confirmed original cast records one actual spell, same living enemy, one cost"):evidence={"actor":s.actor,"mp":[mp,u.mp],"hp":[start_hp,v.hp],"size":entries.size(),"event":first};done();return
	if not ck(await drive_to("hero2") and await gate(h),"actual following character turn"):done();return
	var mp2=int(u.mp);var before2=int(v.hp);h.open_mode("magic");var recent=button_in(h.menu,"recent_spell_id")
	if not ck(is_instance_valid(recent) and not recent.disabled and recent.tooltip_text.contains("彗星乱舞"),"actual committed spell has a recent control with help"):done();return
	var icon=recent.icon!=null;recent.pressed.emit();var confirm=h.menu.get_node_or_null("RepeatOnLastRealTarget")
	if not ck(h.modes=="aim" and h.chosen==ID and s.actor=="hero2" and u.mp==mp2 and v.hp==before2 and is_instance_valid(confirm) and not confirm.disabled and confirm.text.contains(str(v.name)),"recent press only arms spell, named exact previous enemy awaits confirmation"):evidence={"mode":h.modes,"target":target,"plan":m.offer(s,ID),"actor":s.actor,"mp":[mp2,u.mp]};done();return
	var serial=int(entries[0].serial);confirm.pressed.emit();ui.auto_t.stop();var second=s.last_message;var after2=int(v.hp);var second_mp=int(u.mp)
	if not ck((s.actor!="hero2" or s.result!="") and second_mp==mp2-150 and m.records.hero2[0].serial!=serial and m.records.hero2[0].target==target and is_same(m.records.hero2[0].to,v),"explicit repeat commits once through normal combat onto original real recipient"):evidence={"actor":s.actor,"mp":[mp2,u.mp],"hp":[before2,v.hp],"message":second,"records":m.records.hero2.size()};done();return
	m.confirm(h,ID,serial)
	if not ck(u.mp==second_mp and v.hp==after2,"stale confirmation cannot act twice"):done();return
	var until=Time.get_ticks_msec()+180000;var steps=0
	while s.result=="" and Time.get_ticks_msec()<until and steps<300:
		if not await wait_act():break
		var e=s.auto_step();if not e.ok:break
		ui.handle_turn(e);ui.auto_t.stop();steps+=1
	var q=disk().profile
	if not ck(s.result=="win" and q.wins==p.wins+1 and q.claimed.count(rid)==1 and q.gold>p.gold and not q.has("manual_spell_history") and m.entries(s).is_empty(),"normal unique settlement, no farmed gains or saved battle-target history"):done();return
	evidence={"ticket":rid,"spell":ID,"name":r.name,"target":target,"target_name":v.name,"mp":[mp,first_mp,mp2,second_mp],"hp":[start_hp,after1,before2,after2],"first":first,"second":second,"native_icon":icon,"wins":[p.wins,q.wins],"gold":[p.gold,q.gold]};done()
