extends "res://tests/high_armor_guard.gd"
const Gear=preload("res://game/accessory_catalog.gd")
const Proof=preload("res://game/quality_source.gd")
const Jeweler=preload("res://game/jewelry_shop.gd")
const XP=preload("res://game/xp_gem_reward.gd")
func finish():
	print("HIGH_ACCESSORY_GUARD ",JSON.stringify({"checks":n,"errors":errors}));quit(0 if errors.is_empty() else 1)
func run():
	var home=OS.get_environment("HOME");var src=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
	if not ck(home.get_file().begins_with("kx-high-accessory-guard-") and ProjectSettings.globalize_path("user://").begins_with(home+"/") and not FileAccess.file_exists("user://high-armor-fixture.json") and src.is_absolute_path(),"isolated high accessory fixture"):finish();return
	var b=Book.new();b.setup();b.load_accessories(src);b.load_quality(src);b.load_sockets(src);b.load_durability(src);b.load_additions(src);b.armor.load_local(src)
	var facts=b.quality_source
	print("HIGH_ACCESSORY_COUNTS ",facts.items.size(),"/",facts.advanced_items.size(),"/",facts.advanced_edges.size(),"/",facts.advanced_levels.size()," stone ",facts.level_stone)
	if not ck(facts.items.size()==85 and facts.edges.size()==68 and facts.advanced_items.size()==360 and facts.advanced_edges.size()==288 and facts.advanced_levels.size()==360 and facts.level_stone.get("id")==Forge.STONE and b.catalog.items.size()==facts.all_accessories().size() and facts.converted.has("141034") and facts.converted.has("151024"),"17 original +72 actual high families, 360 rows and 288 quality / 360 level edges"):finish();return
	for id in facts.advanced_levels:
		var dest=facts.advanced_levels[id];var a=facts.entry(id);var d=facts.entry(dest)
		ck(int(dest)==int(id)+10 and int(d.usRequiredLevel)>=70 and int(d.usRequiredLevel)<=200 and int(d.usRequiredLevel)>int(a.usRequiredLevel) and a.slot==d.slot and a.quality_rank==d.quality_rank and Gear.slot_for(dest)==d.slot,"true original same grade accessory "+id)
	var f=Forge.new();var q=Qual.new().setup(facts);var sock=Socket.new();var r=Repair.new()
	if not ck(f.load_local(src).ok and f.advanced_routes.size()==1720 and f.graded_routes.size()==44 and sock.setup(src,b.socket_source) and r.setup(src) and b.addition_source.advanced_rows.size()==360 and sock.facts.advanced_accessory_items.size()==360 and r.facts.advanced_accessory_items.size()==360,"actual bound accessory addition / socket / wear proof, M43A routes retained"):finish();return
	var grow=Growth.new().setup(b);var role=Role.new();role.load_local(src);var p=role.candidate(grow,1,0,"高饰品验证","adventure").profile
	p.level=130;p.gold=20000;p.inventory={"121031":2,"140030":1,"110030":1,"150030":1}
	var id="121031";var next="121041";var a=State.initial();a.next=2;a.pieces[id]={"uid":1,"rank":2,"points":30,"wear":50,"socket":{"holes":2,"spirit":24000,"gem":"8001012","gem2":"8001021"}};p[State.KEY]=a
	for item in ["121031","140030","110030","150030"]:ck(Gear.change(p,Gear.slot_for(item),item),"physical fixture initial slot "+item)
	var mark=State.record(p,id).duplicate(true);var old=p.duplicate(true);var before=Sim.new().setup(b);before.start(p,123);var stats=before.units.hero1.duplicate(true)
	ck(f.preview(p,id).code=="stone" and f.preview(p,"141030").code=="route" and p==old,"no free high forge, cannot infer excluded counterpart")
	ck(forge(f,p,Forge.STONE),"actual one stone procurement")
	var limited=p.duplicate(true);limited.level=74;ck(f.preview(limited,id).code=="level","actual wrist Lv75 gate")
	var offer=f.quote(p,id);old=p.duplicate(true)
	ck(offer.ok and not f.commit(p,offer.token,func(_p):return {"ok":false}).ok and p==old,"atomic failure retains stronger stone and independent record")
	if not ck(forge(f,p,id) and Gear.worn(p,"wrist")==next and p.inventory[id]==1 and State.record(p,next)==mark and State.record(p,id).is_empty() and f.stone_stock(p)==0 and p.gold==old.gold,"true initial high edge retained same marked item and spare"):finish();return
	var first=Sim.new().setup(b);first.start(p,123)
	ck(first.units.hero1.atk>stats.atk and first.units.hero1.max_mp==stats.max_mp and first.units.hero2.atk==before.units.hero2.atk and XP.capture(p,b,true).raw_percent==10,"actual attack gain, unchanged mana and hero-owned experience stone")
	ck(smith(q,p,"buy") and smith(q,p,"mend",next) and Gear.worn(p,"wrist")=="121042" and State.record(p,"121042")==mark,"true quality2 same high item, UID/rank/points/holes/wear unchanged")
	next="121042"
	for i in range(3):
		var dest=str(int(next)+10)
		if not ck(forge(f,p,Forge.STONE) and forge(f,p,next) and Gear.worn(p,"wrist")==dest and State.record(p,dest)==mark,"same marked higher level and same quality "+dest):finish();return
		next=dest
	ck(next=="121072" and f.target(next)=="121082" and facts.entry(next).usRequiredLevel=="125","historical Lv125 wrist remains a valid checkpoint, new higher source exists")
	for raw in ["140030","110030","150030"]:
		var dest=str(int(raw)+10);ck(forge(f,p,Forge.STONE) and forge(f,p,raw) and Gear.worn(p,Gear.slot_for(raw))==dest,"actual higher original additional slot "+dest)
	var shop=Jeweler.new();var sale=Sell.new()
	ck(shop.load_local(src).ok and shop.ids.size()==17 and not shop.items.has(next) and sale.setup(src,shop).ok and not sale.preview(p,next,1).ok,"ordinary 17-only shop and no fake high resale")
	var cold=Disk.read_json("user://high-armor-fixture.json").value
	var stable=JSON.parse_string(JSON.stringify(State.record(cold,next)))==JSON.parse_string(JSON.stringify(mark))
	var sim=Sim.new().setup(b);sim.start(cold,123);var u=sim.units.hero1
	var bare=cold.duplicate(true);bare[State.KEY].pieces[next].erase("socket");var ungem=Sim.new().setup(b);ungem.start(bare,123)
	ck(stable and Gear.worn(cold,"wrist")==next and f.stone_stock(cold)==0 and u.max_mp==ungem.units.hero1.max_mp+500 and XP.capture(cold,b,true).raw_percent==10 and u.atk>first.units.hero1.atk,"cold actual higher attack, exact mana +500, XP10%, worn physical receipt")
	ck(not sock.facts.compatible(next,"8001013") and not sock.facts.compatible(next,"8001004") and sock.facts.compatible("110040","8001009"),"preserve original life/damage/reduction slot restrictions")
	print("HIGH_ACCESSORY_RESULT ",JSON.stringify({"fixture_level":130,"initial_atk":stats.atk,"first_high_atk":first.units.hero1.atk,"final_atk":u.atk,"uid":State.record(cold,next).uid,"wrist":next,"gold":cold.gold}))
	finish()
