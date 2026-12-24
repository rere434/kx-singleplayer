extends "res://tests/fusion_grass_host.gd"
const Fee=preload("res://game/altar_spirit_grass.gd")
const Shop=preload("res://game/local_spirit_shop.gd")
func equal_six(a:Dictionary,b:Dictionary)->bool:
	if a.size()!=6 or b.size()!=6:return false
	for k in b:
		if not a.has(k) or a[k]!=b[k]:return false
	return true
func done():
	if is_instance_valid(ui):ui.free();ui=null
	print("ALTAR_SPIRIT_HOST ",JSON.stringify({"passed":passed,"failed":failures,"actual":evidence}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800)
	var seed=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verified-slot="):seed=arg.trim_prefix("--verified-slot=")
	var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-altar-spirit-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and FileAccess.file_exists(seed),"only disposable copy of previous legal M55 sixth, not an edited mint"):done();return
	var original_hash=FileAccess.get_sha256(seed)
	var f=FileAccess.open(SLOT,FileAccess.WRITE);f.store_buffer(FileAccess.get_file_as_bytes(seed));f.close()
	# Keep previous interpretation of earned role curve: no edit to level, pets, money or XP.
	write_opt("user://rules.local.json",{"initial_xp_curve":"interpreted_source","source_xp_numerator":1,"source_xp_denominator":10000,"reward_xp":2150})
	if not ck(await start_seed(),"actual previously won adventure opens on real local map"):done();return
	var k="hatched_10";var d="hatched_7";var a=select_pair(k,d)
	if not ck(a!=null and a.chosen==[d] and not click("幻化") and not click("功德幻化 ·30") and not click("赠灵石幻化 ·10"),"true altar selected same species, no grass and no alternative wallets"):done();return
	var b=disk().profile;var fs=FileAccess.get_sha256(SLOT)
	var ori=ui.growth.fusion_preview(ui.profile,k,d,"",true,true)
	if not ck(ori.ok and ori.total_stars==15 and ori.altar_spirit.ordinal==7 and ori.altar_spirit.before==48 and b.pets[k].total_stars==0 and b.pets[k].level==51 and b.pets[d].level==51 and b.wins==10 and b[Immortal.GRASS_KEY].used==1,"real original-star 0, confirmed LOCAL 15, both level51; real sixth had used grass"):done();return
	if not ck(click("灵石幻化 ·10") and a.armed and a.fee_review==ori.altar_spirit and FileAccess.get_sha256(SLOT)==fs and click("取消") and not a.armed and ui.profile==b,"explicit review / cancellation leaves original bytes and balance unchanged"):done();return
	if not ck(click("灵石幻化 ·10") and a.armed,"open second real review"):done();return
	var lock=FileAccess.open(SLOT+".next",FileAccess.WRITE);lock.store_string("QA temp file blocks atomic store");lock.close()
	var rejected=click("确认消耗副宠和10普通灵石")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT+".next"))
	if not ck(rejected and not a.armed and FileAccess.get_sha256(SLOT)==fs and ui.profile==b and disk().profile==b,"failed disk write retains both actual UIDs, spirit and 6/day"):done();return
	if not ck(click("灵石幻化 ·10") and a.armed and click("确认消耗副宠和10普通灵石"),"actual paid confirmation used once"):done();return
	await process_frame
	var after=disk().profile;var wallet=Shop.ledger(after);var hist=Fee.history(after,wallet)
	if not ck(not wallet.is_empty() and wallet.balance==38 and wallet.spent==b[Shop.KEY].spent+10 and wallet.earned==48 and wallet.purchase.kind=="altar_grass_fee" and wallet.count==b[Shop.KEY].count+1,"actual earned spirit wallet -10, canonical receipt, no other issuer"):done();return
	if not ck(hist.get("data",{}).get("entries",[]).size()==1 and hist.data.entries[0].main==b.pets[k].birth6.uid and hist.data.entries[0].aux==[b.pets[d].birth6.uid] and hist.data.entries[0].ordinal==7,"same two actual UIDs and seventh on one transaction"):done();return
	if not ck(after.pets.has(k) and not after.pets.has(d) and after.pets.size()==b.pets.size()-1 and after.pets[k].fusion_daily.used==7 and after.pets[k].level==51 and equal_six(after.pets[k].birth6.current,ori.after) and after.pets[k].fusion_practice==b.pets[k].fusion_practice+10,"same reserve main received normal source-backed result; only chosen reserve consumed"):done();return
	if not ck(b[Immortal.GRASS_KEY]==after[Immortal.GRASS_KEY] and b[Immortal.KEY]==after[Immortal.KEY] and b.inventory==after.inventory and b.gold==after.gold and b.fusion_grass==after.fusion_grass and b.wins==after.wins and b.level==after.level,"no physical grass minted/debited, immortal vessel, item inventory, silver, wins and hero level preserved"):done();return
	for key in b.pets:
		if key not in [k,d] and not ck(b.pets[key]==after.pets[key],"other original UID retained unchanged "+key):done();return
	if not ck(FileAccess.get_sha256(seed)==original_hash,"immutable original seed unchanged"):done();return
	evidence={"local_stars":ori.total_stars,"native_stars":b.pets[k].total_stars,"before":48,"after":38,"ordinal":7,"items":0,"main_level":51,"retained_pets":after.pets.size(),"slot":ProjectSettings.globalize_path(SLOT)};done()
