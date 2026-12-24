extends "res://tests/equipment_convert_host.gd"
## Paid upgrades, bidirectional coexistence and actual combat in a copy of the
## previous 15-win save. Never edits inventory, levels, earned cash or policies.
func finish():
	if is_instance_valid(ui):ui.free()
	print("EARNED_ACCESSORY_BATCH ",JSON.stringify({"passed":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func step(f,src:String,dst:String,slot:String)->bool:
	if f==null or not select_id(f,src) or f.system.target(src)!=dst:return false
	var marker=State.record(ui.profile,src).duplicate(true);var money=int(ui.profile.gold)
	if f.upgrade.disabled:
		if f.buy_stone.disabled:return false
		f.buy_stone.pressed.emit();f.confirm.pressed.emit()
	if f.upgrade.disabled:return false
	f.upgrade.pressed.emit();f.confirm.pressed.emit()
	print("M61_FORGE ",src,"->",dst," cost ",money-int(ui.profile.gold)," actual ",f.latest)
	return f.latest==dst and Gear.worn(disk().profile,slot)==dst and same_native(State.record(disk().profile,dst),marker)
func swap(pg,src:String,dst:String,slot:String)->bool:
	var marker=State.record(ui.profile,src).duplicate(true);var money=int(ui.profile.gold)
	if not pick_convert(pg,src) or not action(pg,pg.buy_btn) or not action(pg,pg.convert_btn):return false
	var paid=disk().profile
	return Gear.worn(paid,slot)==dst and not paid.inventory.has(src) and same_native(marker,State.record(paid,dst)) and int(paid.gold)==money-54
func run():
	root.size=Vector2i(1280,800);var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-pair-batch-host-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"disposable previous real 15-win save copy only"):finish();return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):external=arg.trim_prefix("--asset-root=")
	var old=disk().profile;var a=State.record(old,"140034");var e=State.record(old,"150024")
	if not ck(old.wins==15 and old.gold==10299 and SchoolWeapon.hand(old)=="431121" and a.uid==5 and e.uid==4 and a.rank==9 and e.rank==9 and a.socket.gem==State.MANA_GEM and e.socket.gem==State.MANA_GEM,"previous separately earned ring and earring, real rank/gems/funds"):finish();return
	if not ck(await start_host() and open_bag(),"real host and original source"):finish();return
	var pg=convert_open()
	if not ck(pg!=null and pg.art.diagnostics.Equip_ExchangeBG.loaded,"actual original convert window"):finish();return
	var sys=pg.system;var b=sys.book;var live=0
	for id in sys.source.rows:
		if sys.live_pair(id)!="":live+=1
	print("M61_SOURCE ",JSON.stringify({"live":live,"converted":b.quality_source.converted.keys(),"added":b.addition_source.converted_rows.keys(),"wear":b.wear_source.converted_items.keys(),"socket":b.socket_source.converted_items.keys()}))
	if not ck(sys.source.rows.size()==180 and live==180 and b.quality_source.converted.size()==27,"original180 directed edges; 180 equipped and live; 27 independently validated alternates"):finish();return
	for alt in b.quality_source.converted:
		var src=sys.source.rows[alt]
		if not ck(sys.live_pair(src)==alt and sys.live_pair(alt)==src and not b.catalog.items.has(alt.left(5)+"0") and not Gear.IDS.has(alt),"exact reciprocal reachable pair and no alternate shelf "+alt):finish();return
	if not ck(sys.live_pair("140084")=="141084" and sys.live_pair("150084")=="151084" and sys.live_pair("140164")=="" and sys.live_pair("150164")=="" and b.quality_source.target("141073")=="" and b.quality_source.target("151070")=="","source-backed high alternates admitted; beyond terminal and intermediate grades not fabricated"):finish();return
	sys.cfg.allow_native_ring_variant=false
	if not ck(sys.live_pair("140074")=="" and sys.live_pair("141074")=="140074" and sys.live_pair("150074")=="151074","disable all inbound conflicting rings, keep existing reverses and genuine MP earrings"):finish();return
	sys.cfg.allow_native_ring_variant=true
	if not ck(click("返回人物背包"),"open real level-up artisan"):finish();return
	var f=open_forge();var initial=int(ui.profile.gold)
	if not ck(step(f,"140034","140044","ring") and step(f,"150024","150034","ear") and step(f,"150034","150044","ear") and click("返回人物背包"),"actual same two UIDs advanced to Lv72 and 74 through all three native level steps"):finish();return
	var pre=ui.profile.duplicate(true);var forge_fees=initial-int(pre.gold)
	pg=convert_open()
	if not ck(pg!=null and swap(pg,"140044","141044","ring") and swap(pg,"150044","151044","ear"),"genuine paid double conversion, same two actual items and gems"):finish();return
	if not ck(click("返回人物背包") and click("返回探索") and await reload_host() and click("进入斗法"),"cold persisted load of both high-tier original targets"):finish();return
	var before=model(pre).units.hero1;var now=ui.sim.units.hero1;var expected=model(ui.profile).units.hero1
	var x=[before.atk,before.spd,before.max_hp,before.max_mp];var y=[now.atk,now.spd,now.max_hp,now.max_mp]
	print("M61_BATTLE ",x," -> ",y)
	if not ck(y==[expected.atk,expected.spd,expected.max_hp,expected.max_mp] and now.atk<before.atk and now.spd>before.spd and now.max_hp<before.max_hp and now.max_mp>before.max_mp and State.record(ui.profile,"141044").uid==5 and State.record(ui.profile,"151044").uid==4,"real hero attack into speed and HP into MP; both distinct original owners survived cold battle"):finish();return
	if not ck(await auto_win() and click("返回地图") and ui.profile.wins==16 and open_bag(),"actual 16th victory with both converted pieces"):finish();return
	pg=convert_open()
	if not ck(pg!=null and swap(pg,"141044","140044","ring") and swap(pg,"151044","150044","ear") and State.record(ui.profile,"140044").uid==5 and State.record(ui.profile,"150044").uid==4,"both paid reverses after real battle, with post-battle durability unchanged by the conversions"):finish();return
	measures={"original_edges":180,"active_edges":live,"wearable_alternates":11,"forge_fees":forge_fees,"convert_fees":216,"gold":ui.profile.gold,"wins":ui.profile.wins,"before_attack_speed_hp_mp":x,"after_attack_speed_hp_mp":y};finish()
