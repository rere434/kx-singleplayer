extends RefCounted
## Run-scoped monotonic accumulation, persist only complete minutes in genuine map.
const Model=preload("res://game/online_practice.gd")
var model=Model.new()
var identity=[]
var last_tick:int=-1
var elapsed_ms:int=0
var next_check:int=0
var last_active=false
var write_after=0
var source_ready=false
func ensure(root:String)->bool:
	if model.source!=root or not model.fresh():
		source_ready=model.prepare(root)
	else:source_ready=true
	return source_ready
func allowed(app)->bool:
	if app.training or app.block_save or app.xp_source_mismatch or not app.scan_result.get("ok",false):return false
	if app.screen=="world" and is_instance_valid(app.world_view):
		var s=app.world_view.state()
		return s.external and not s.tour and s.map!=model.training_map and s.known_travel_domain!="602"
	if app.screen=="battle":
		return app.sparring_backup.is_empty() and app.hunt_session.is_empty() and app.local_boss_session.is_empty() and app.bamboo_trial_session.is_empty() and not app.field_previous.is_empty() and not app.field_previous.get("custom",false) and not app.field_previous.get("drill",false) and not app.journey.summary().battle_bound and app.battle_map_id!=model.training_map
	return false
func tick(app)->void:
	var now=Time.get_ticks_msec()
	var mark=[app.source,app.SLOT,Model.Rest.owner(app.profile),str(app.profile.get(Model.KEY,{}).get("uid",""))] if app.profile.get(Model.KEY,{}) is Dictionary else []
	if mark!=identity:
		identity=mark;elapsed_ms=0;last_tick=now;last_active=false;source_ready=false;next_check=0
	var interval=now-last_tick;last_tick=now
	if identity.is_empty() or identity[-1]=="" or identity[2]=="":
		last_active=false;return
	if now>=next_check:
		next_check=now+2000;ensure(app.source)
	var q=model.inspect(app.profile,Model.Rest.now()) if source_ready else {"ok":false}
	var focused=not model.cfg.get("focus_only",true) or DisplayServer.get_name()=="headless" or DisplayServer.window_is_focused()
	var active=source_ready and q.ok and q.active and q.points<int(model.cfg.point_cap) and focused and allowed(app)
	# Sleep, debugger suspension, unsupported screen and first resumed frame do not add time.
	if active and last_active and interval>0 and interval<=1000:
		elapsed_ms=mini(elapsed_ms+interval,int(model.cfg.minute_seconds)*1000*10)
	last_active=active
	if not active:
		if q.ok and int(q.get("points",0))>=int(model.cfg.get("point_cap",100)):elapsed_ms=0
		return
	if now<write_after or app.screen!="world" or not is_instance_valid(app.world_view) or elapsed_ms<int(model.cfg.minute_seconds)*1000 or app.world_view.is_jumping() or not app._wild_slot_current():return
	var r=model.credit_minute(app.profile,Model.Rest.now())
	if not r.ok:return
	app.capture_world()
	var saved=app._commit_mode_candidate(r.profile,"world",app.source)
	if not saved.get("ok",false):
		# Wait for the user to return to a writable slot; no duplicate issue.
		last_active=false;write_after=now+1000;return
	app.profile.clear();app.profile.merge(r.profile,true);elapsed_ms-=int(model.cfg.minute_seconds)*1000
	if int(app.profile[Model.KEY].points)>=int(model.cfg.point_cap):elapsed_ms=0
func reset()->void:identity=[];elapsed_ms=0;last_tick=-1;last_active=false;next_check=0;source_ready=false
