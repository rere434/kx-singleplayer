extends "res://tests/school_park_contract_guard.gd"
## Original NPC IDs, candidate callbacks, and genuine prior character on
## AUTHORED checker floor only. No real player-save or native-model claims.
var panel
func done():
	print("SCHOOL_PARK_UI_ONE_STEP ",JSON.stringify({"checks":checks,"errors":errors,"candidate_writer_calls":writes,"durable_player_writes":0,"authored_terrain":true,"authored_model_witness":false,"native_model_missing":true,"phase":State.state(p).get("tutorial",{}).get("phase")}))
	if is_instance_valid(world):world.free()
	quit(0 if errors.is_empty() else 1)
func run():
	var a={};for arg in OS.get_cmdline_user_args():a[arg.get_slice("=",0)]=arg.get_slice("=",1)
	if not OS.get_environment("HOME").get_file().begins_with("kx-park-proof-") or not a.has("--fixture") or not a.has("--role"):quit(3);return
	origin_hash=FileAccess.get_sha256(a["--role"]);p=JSON.parse_string(FileAccess.get_file_as_string(a["--role"])).profile
	var old=p.duplicate(true)
	model=S.new()
	if not ck(model.prepare(a["--fixture"],"",1) and not model.media.ready,"actual source on authored floor; absence of native model stays explicit"):done();return
	world=W.new();world.size=Vector2(900,570);world.set_avatar_enabled(false);root.add_child(world);world.set_travel_gate(func(_i):return true)
	if not ck(R.school(p)==1 and R.n(p.level,30,70) and here_domain("3000"),"genuine eligible character, authored school terrain"):done();return
	var app=UIApp.new();world.add_child(app);app.profile=p;app.source=model.root;app.world_view=world;app.school_park_source=model
	var journal=UIJournal.new();app.add_child(journal);journal.world=world;journal.depot_writer=writer
	panel=preload("res://quests/school_park/panel.gd").new();journal.add_child(panel);panel.setup(journal,app)
	var mentor=S.point(1,"mentor");var point=Vector2i(mentor.cell[0],mentor.cell[1])
	ck(panel.verified_marker(mentor.map,mentor.id,point) and not panel.verified_marker("1000",mentor.id,point) and not panel.verified_marker(mentor.map,mentor.id,point+Vector2i.ONE),"only actual current exact original marker; false domain/coordinates reject")
	world.source_quest_requested.connect(func(dom,id,pos):f_ok=panel.from_here(dom,id,pos))
	panel.open()
	ck(panel.action.disabled and writes==0 and panel.overview_route_button==panel.nav,"uncontacted task cannot be taken; overview chooses current task")
	panel.overview_walk()
	ck(not panel.win.visible and steps() and writes==0 and not f_ok,"route walks real source grid; never auto F or transaction")
	world.request_source_quest()
	if not ck(f_ok and panel.win.visible and not panel.action.disabled,"actual original task F contact against exact witness"):done();return
	allow=false;panel.action.pressed.emit()
	ck(writes==1 and not panel.confirm.visible and Compare.same_data(p,old),"one default click with failed candidate keeps prior data")
	allow=true;panel.action.pressed.emit()
	ck(writes==2 and int(State.state(p).tutorial.phase)==1 and not panel.confirm.visible and panel.action.disabled,"one default click accepts once, no repeated confirmation")
	var after=p.duplicate(true);panel.action.pressed.emit()
	ck(writes==2 and Compare.same_data(p,after),"queued duplicate cannot repeat acceptance")
	panel.go_task();steps();f_ok=false;world.request_source_quest()
	if not ck(f_ok and not panel.action.disabled,"next actual original guard F"):done();return
	var f=FileAccess.open("user://interaction_policy.local.json",FileAccess.WRITE);f.store_string('{"confirm_ordinary":true}');f.close()
	panel.action.pressed.emit()
	ck(panel.confirm.visible and writes==2 and Compare.same_data(p,after),"optional review retains one explicit confirmation")
	panel.confirm.canceled.emit();panel.confirm.hide()
	ck(writes==2 and Compare.same_data(p,after),"cancel original settlement unchanged")
	panel.action.pressed.emit();panel.confirm.confirmed.emit();panel.confirm.hide()
	ck(writes==3 and int(State.state(p).tutorial.phase)==2 and State.state(p).tutorial.paid.has("3791"),"one approved source settlement; original ongoing receipt once")
	ck(not panel.verified_marker(mentor.map,mentor.id,point),"already accepted mentor not promoted back into current route")
	ck(FileAccess.get_sha256(a["--role"])==origin_hash,"genuine source character unchanged")
	panel.free();app.free();done()
