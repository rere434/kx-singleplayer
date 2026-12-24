extends SceneTree
## Real prior player data and actual source-backed ordinary battle engine, no persistence/UI.
## Test-only existing field stat150% and actual defend actions, not force HP.
const F=preload("res://game/field_encounters.gd")
const B=preload("res://rules/rule_book.gd")
const D=preload("res://game/cargo_loss.gd")
func _initialize():call_deferred("run")
func run():
	var args={}
	for a in OS.get_cmdline_user_args():args[a.get_slice("=",0)]=a.get_slice("=",1)
	var source=args.get("--source","");var slot=args.get("--slot","");var p=JSON.parse_string(FileAccess.get_file_as_string(slot)).profile
	var f=F.new();var ready=f.load_local(source)
	if not ready.ok:printerr(ready.message);quit(2);return
	var rules=JSON.parse_string(FileAccess.get_file_as_string(F.CFG))
	f.configure(rules,{"maps":{"bamboo":{"stat_percent":150}}})
	var b=B.new();b.setup()
	for seed in [71,92,113]:
		var result=f.make_battle(b,p,"bamboo",seed)
		if not result.ok:printerr(result.message);quit(2);return
		var sim=result.sim;var initial=sim.units.duplicate(true);var steps=0
		while sim.result=="" and steps<500:
			var actor=sim.actor
			var a=sim.auto_step() if str(actor).begins_with("enemy") else sim.act("defend",actor)
			if not a.ok:printerr(a);quit(2);return
			steps+=1
		var snap=sim.snapshot()
		print("CARGO_DEATH_ENGINE ",JSON.stringify({"seed":seed,"start_hero_hp":initial.hero1.hp,"enemy_atk":[initial.enemy1.atk,initial.enemy2.atk],"steps":steps,"round":snap.round,"result":snap.result,"true_body_death":D.actual_death(p,snap,int(sim.book.values.max_rounds))}))
		if not D.actual_death(p,snap,int(sim.book.values.max_rounds)):quit(1);return
	quit(0)
