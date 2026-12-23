extends SceneTree
# -- external-asset-root [optional_prefix_for_png] --fx-cache=external-dir
const Arena=preload("res://app/arena.gd")
const Sim=preload("res://game/battle_sim.gd")
const Prog=preload("res://game/progression.gd")
const Rules=preload("res://rules/rule_book.gd")
const IDS={"hero1":"player_0001","hero2":"player_0003","pet1":"monster_101","pet2":"monster_146","enemy1":"monster_469","enemy2":"monster_470"}
func _initialize():call_deferred("_run")
func _run()->void:
	var args=OS.get_cmdline_user_args()
	var a=Arena.new();root.add_child(a);a.size=Vector2(960,620)
	var config=Rules.new();config.setup();var p=Prog.new().setup(config).new_profile();var sim=Sim.new().setup(config);var snap=sim.start(p)
	a.setup(args[0] if args.size()>0 else "",IDS,snap);a.highlight_target("enemy1")
	var d=a.diagnostics()
	if args.size()>0 and (d.geometry.size()!=2 or false in d.avatars.values() or not d.bgm):print(d);quit(1);return
	var objects=[]
	for u in a.actors.values():objects.append(u.get_instance_id())
	await create_timer(.2).timeout
	if DisplayServer.get_name()!="headless" and args.size()>1 and not args[1].begins_with("--"):
		await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(args[1]+"_idle.png")
	for i in 6:
		if sim.actor=="hero1":break
		var t=sim.act("defend",sim.actor);a.play_events(t.events);a.update_state(sim.snapshot())
	var r=sim.act("760023","enemy1");a.play_events(r.events);a.update_state(sim.snapshot())
	await create_timer(.23).timeout
	if DisplayServer.get_name()!="headless" and args.size()>1 and not args[1].begins_with("--"):
		await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(args[1]+"_cast.png")
	var same=true
	for u in a.actors.values():same=same and objects.has(u.get_instance_id())
	d=a.diagnostics();d.same_nodes=same;d.skill=r.ok
	print("ARENA_TEST ",JSON.stringify(d))
	quit(0 if same and r.ok and (not d.fx_ready or d.fx_shown>=2 and d.sounds>=1) else 1)
