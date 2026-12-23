extends "res://tests/adventure_first_pet.gd"
const Herbs=preload("res://game/herb_forage.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("HERB_GUARD ",JSON.stringify({"passed":passed,"errors":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-herb-fixture-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(h+"/") and not FileAccess.file_exists(SLOT),"private synthetic route, new slot"):finish();return
	root.size=Vector2i(1280,760)
	if not ck(await new_adventure() and choose_map("5topure05-01"),"real cave but fixture-added route, not historical evidence"):finish();return
	var f=Herbs.new()
	var before=FileAccess.get_file_as_bytes(SLOT)
	if not ck(f.begin_harvest(ui.source,ui.supplement,ui.world_view,ui.profile,"4130001") and f.native_site and f.site.domain=="10089" and f.site.cell==Vector2i(49,46) and f.spot=="native/10089/49,46","injected herb route recognized by exact physical domain and point"):finish();return
	var end=Time.get_ticks_msec()+40000
	while f.phase not in ["ready","failed"] and Time.get_ticks_msec()<end:f.step();await process_frame
	if not ck(f.phase=="failed" and f.why.contains("真实模型") and f.ids.is_empty() and before==FileAccess.get_file_as_bytes(SLOT),"missing actual 509 refuses native route; no substitute or loot"):finish();return
	if not ck(choose_map("bamboo"),"other physical map"):finish();return
	var x=FileAccess.open(Herbs.HARVEST,FileAccess.WRITE);x.store_string('{"allow_practice":false}');x.close()
	var g=Herbs.new()
	if not ck(not g.begin_harvest(ui.source,ui.supplement,ui.world_view,ui.profile,"4130001") and g.why.contains("补足已关闭"),"no practice when disabled"):finish();return
	x=FileAccess.open(Herbs.HARVEST,FileAccess.WRITE);x.store_string('{"fee":0}');x.close()
	if not ck(Herbs.config().is_empty(),"reject free reward rule"):finish();return
	x=FileAccess.open(Herbs.HARVEST,FileAccess.WRITE);x.store_string('{}');x.close()
	f.gather_rules=Herbs.config();var s=ui.profile.duplicate(true);s.gold=20
	var now=int(Time.get_unix_time_from_system())
	s[Herbs.KEY]={"version":1,"sites":{f.spot:now},"recent":[now],"last_receipt":"test"}
	if not ck(f.check_harvest(s,now).message.contains("恢复") and f.check_harvest(s,now+181).ok,"cooldown not permanent; later harvest is valid"):finish();return
	if not ck(not f.check_harvest(s,now-1).ok,"clock rollback refuses instead of refilling daily limit"):finish();return
	for i in 11:s[Herbs.KEY].recent.append(now)
	if not ck(not f.check_harvest(s,now+181).ok and f.check_harvest(s,now+86401).ok,"rolling quota expires after a real day"):finish();return
	finish()
