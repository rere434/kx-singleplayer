extends SceneTree
## A disposable pre-qualified hero exercises the actual BattleHUD button and arena target signal.
## Learning costs/progression tests are separate; do not assume a fresh character meets Lv5.
const SLOT="user://slot-01.json"
var ok:Dictionary={}
func ck(name_:String,value:bool)->bool:
	ok[name_]=value
	if not value:printerr("FAIL ",name_)
	return value
func _initialize():call_deferred("run")
func done(ui=null):
	if is_instance_valid(ui):ui.free()
	print("PENGLAI_FX_HOST ",JSON.stringify({"ok":not false in ok.values(),"checks":ok}));quit(1 if false in ok.values() else 0)
func run():
	var dir=OS.get_environment("KX_SUPPORT_TEST_HOME")
	if not ck("refuses to touch normal player",dir.is_absolute_path() and dir.get_file().begins_with("kx-native-support-") and ProjectSettings.globalize_path(SLOT).begins_with(dir+"/") and not FileAccess.file_exists(SLOT)):done();return
	root.size=Vector2i(1280,760)
	var ui=load("res://app/main.tscn").instantiate();root.add_child(ui)
	var deadline=Time.get_ticks_msec()+60000
	while (ui.scan_result.is_empty() or ui.scanning!=null) and Time.get_ticks_msec()<deadline:await process_frame
	if not ck("real host + external skill rule validation",ui.scan_result.get("ok",false) and ui.book!=null and ui.book.school_training.ready()):done(ui);return
	# An expressly synthetic eligible old-save fixture. The actual source checks and
	# learning transaction are then used. UI learning is independently exercised by school tests.
	var prof=ui.growth.new_profile();prof.level=5;prof.gold=100
	ui.profile=prof
	var model=ui.book.school_training
	for id in ["200022","200005"]:
		var q=model.quote(prof,id)
		if not ck(id+" actual learned via model",q.ok and model.commit(prof,int(q.get("token",-1)),func(candidate):return ui.Disk.write_json("user://support-qa-fixture.json",candidate)).ok):done(ui);return
	ui.enter_world();ui.enter_battle()
	if not ck("ordinary encounter, no sparring or training",ui.screen=="battle" and not ui.training and ui.sparring_backup.is_empty()):done(ui);return
	var hud=ui.stage.get_node("BattleHUD");var f=ui.stage.sk_fx;f.audio.watch_retirement()
	for id in ["200022","200005"]:
		ui.sim.start(prof,83)
		for i in 20:
			if ui.sim.actor=="hero1":break
			ui.sim.act("defend",ui.sim.actor)
		for dest in ["hero1","hero2","pet1"]:ui.sim.units[dest].hp=maxi(1,int(ui.sim.units[dest].max_hp/2))
		# Stop auto scheduling: these are still the real buttons, actor resolver, targeting and event handler.
		ui.automated=false;ui.auto_t.stop();hud.cast_lock=false;ui.refresh_battle()
		hud.skills_btn.pressed.emit();var btn:Button
		for node in hud.menu.get_children():
			if node is Button and node.get_meta("skill_id","")==id:btn=node
		if not ck(id+" ordinary menu contains enabled original icon",btn!=null and not btn.disabled and btn.icon!=null):done(ui);return
		var old_mp=int(ui.sim.units.hero1.mp);var health={};for dest in ["hero1","hero2","pet1"]:health[dest]=ui.sim.units[dest].hp
		btn.pressed.emit()
		if not ck(id+" click arms normal ally target",hud.chosen==id and hud.modes=="aim" and "hero2" in ui.sim.targets(id)):done(ui);return
		ui.stage.target_picked.emit("hero2")
		ck(id+" committed once under real input",int(ui.sim.units.hero1.mp)==old_mp-(2 if id=="200022" else 3) and ui.sim.actor!="hero1" and ui.sim.last_message.contains("先天愈伤术" if id=="200022" else "神兵护法"))
		f._process(1.81)
		for tw in get_processed_tweens():tw.custom_step(1.81)
		ck(id+" combat shows missing originals honestly",ui.stage.toast.contains("缺3组") and ui.stage.toast.contains("缺原音") and ui.stage.toast.contains("缺动作612"))
		if id=="200022":
			var changed=0
			for dest in health:
				if int(ui.sim.units[dest].hp)>int(health[dest]):changed+=1
			ck("three wounded allies gained HP",changed==3)
		else:
			var active=ui.sim.units.values().filter(func(u):return int(u.get("penglai_guardians",0))>0)
			ck("exactly two guarded and named correctly",active.size()==2 and ui.stage.tips.filter(func(p):return p.text=="伤害 +10% · 2回合").size()==2)
	var refs=f.audio.retirement_probes();refs.append_array(f.audio._streams.values().map(func(v):return weakref(v)))
	ui.free();var until=Time.get_ticks_msec()+3000
	while refs.any(func(w):return w.get_ref()!=null) and Time.get_ticks_msec()<until:await process_frame
	ck("test retired its battle sound",not refs.any(func(w):return w.get_ref()!=null));done()
