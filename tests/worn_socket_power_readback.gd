extends SceneTree
## Never opens a save for writing. Rebuilds the verified equipment catalogs and just the
## battle START state from an existing user-supplied save; no commands or reward.
const Book=preload("res://rules/rule_book.gd")
const Sim=preload("res://game/battle_sim.gd")
const Ledger=preload("res://game/equipment_socket_power.gd")
const Power=preload("res://game/local_battle_power.gd")
const School=preload("res://game/school_weapon.gd")
const Iron=preload("res://game/iron_weapon.gd")
const Disk=preload("res://app/persistence.gd")
func _initialize():call_deferred("run")
func stop(s):printerr("WORN_POWER_READBACK ",s);quit(1)
func run():
	var base="";var slot="";var expect=-1;var expected_grade=-1;var expect_broken=[]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):base=a.trim_prefix("--asset-root=")
		if a.begins_with("--earned-slot="):slot=a.trim_prefix("--earned-slot=")
		if a.begins_with("--expect-total="):expect=int(a.trim_prefix("--expect-total="))
		if a.begins_with("--expect-broken="):expect_broken=Array(a.trim_prefix("--expect-broken=").split(",",false))
		if a.begins_with("--expect-grade="):expected_grade=int(a.trim_prefix("--expect-grade="))
	if not base.is_absolute_path() or not slot.is_absolute_path() or not FileAccess.file_exists(slot):stop("needs original resource root and existing absolute slot");return
	var sha=FileAccess.get_sha256(slot);var packet=Disk.read_json(slot);var save=Disk.unpack_slot(packet.get("value",{}))
	if not save.ok:stop("invalid save");return
	var p=save.profile;var original=p.duplicate(true);var b=Book.new();b.setup()
	b.load_accessories(base);b.load_quality(base);b.load_additions(base);b.load_sockets(base);b.load_durability(base);b.armor.load_local(base,b.quality_source.armor_grade)
	if School.eligible(p):
		var hand=School.new();hand.load_catalog(base,p,b.socket_source.weapon_source.grade_source)
		if hand.equipped_state(p).ok:b.iron_weapon_facts=hand.facts_for(School.hand(p)).duplicate(true)
	elif Iron.eligible(p):
		var hand=Iron.new();hand.load_catalog(base,Iron.candidate_look(p),b.socket_source.weapon_source.grade_source,p)
		if hand.equipped_state(p).ok:b.iron_weapon_facts=hand.facts_for(Iron.hand(p)).duplicate(true)
	var receipt=Ledger.capture(p,b);var sim=Sim.new().setup(b);sim.start(p,42);var hero=sim.units.get("hero1",{});var recorded=hero.get(Power.KEY,{}).get("socket_components",{})
	var score=hero.get(Power.KEY,{});var quality=score.get("quality_components",{})
	if expected_grade>=0:
		var cfg=preload("res://game/school_counter_passives.gd").settings()
		var expected_equipment=expected_grade
		for row in score.get("parts",[]):
			var exact=quality.get("slots",{}).get(row.slot,{})
			if exact.get("status")=="broken" or int(row.get("quality_points",0))!=int(exact.get("points",0)):stop("broken or mismatched part: "+str(row));return
			expected_equipment+=floori(float(row.level)/float(cfg.gear_level_divisor))+int(row.addition)*int(cfg.addition_points)+int(row.raw_power)
		if int(score.get("equipment",-1))!=expected_equipment:stop("quality counted twice or mixed up with another contribution");return
		var second=cfg.duplicate(true);second.quality_points=49 if int(cfg.quality_points)!=49 else 48
		var alternate=Power.read(p,b,sim.units,second,receipt)
		if int(alternate.get("equipment",-1))!=expected_equipment:stop("old quality estimate leaked into native score");return
		if int(score.total)!=int(score.equipment)+int(score.gems)+int(score.level)+int(score.pets)+int(score.offices):stop("final score components do not reconcile");return
		for dest in sim.units.keys():
			if dest!="hero1" and sim.units[dest].has(Power.KEY):stop("gear score leaked to another battler");return
		var broken=quality.get("broken",[]).duplicate();broken.sort();expect_broken.sort()
		if broken!=expect_broken:stop("unexpected broken set: "+str(broken));return
	if expected_grade>=0 and quality.get("total",-1)!=expected_grade:stop("unexpected verified quality: "+JSON.stringify(quality));return
	if not receipt.get("ok",false) or recorded!=receipt or hero.get("socket_recorded_power")!=receipt.total or (expect>=0 and receipt.total!=expect) or p!=original or sha!=FileAccess.get_sha256(slot):stop("receipt, expected amount or read-only save did not match: "+JSON.stringify(receipt));return
	print("WORN_POWER_READBACK ",JSON.stringify({"wins":p.wins,"silver":p.gold,"recorded_power":hero.socket_recorded_power,"uid_components":recorded,"quality_components":quality,"equipment":score.get("equipment",-1),"battle_power":score.get("total",-1),"hero_atk":hero.atk,"unchanged":true}));quit(0)
