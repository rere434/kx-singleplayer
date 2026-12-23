extends RefCounted
## Session-only unredeemed spiritual energy; only explicit successful same-slot writes
## become persistent immortal currency. No offline time or background/suspend catch-up.
const Model=preload("res://game/immortal_vessel.gd")
var identity=[]
var model
var last_tick=-1
var elapsed_ms=0
var next_check=0
var prior_active=false
var ready=false
func clear():
	elapsed_ms=0;prior_active=false;last_tick=Time.get_ticks_msec()
func ensure(root:String)->bool:
	model=Model.cached(root);ready=model!=null;return ready
func allowed(app)->bool:
	if app.training or app.block_save or app.xp_source_mismatch or not app.scan_result.get("ok",false):return false
	if app.screen=="world" and is_instance_valid(app.world_view):
		var s=app.world_view.state();return s.external and not s.tour
	if app.screen=="battle":
		return app.sparring_backup.is_empty() and app.hunt_session.is_empty() and app.local_boss_session.is_empty() and app.bamboo_trial_session.is_empty() and not app.field_previous.is_empty() and not app.field_previous.get("custom",false) and not app.field_previous.get("drill",false) and not app.journey.summary().battle_bound
	return false
func tick(app):
	var now=Time.get_ticks_msec();var mark=[app.source,app.SLOT,Model.Rest.owner(app.profile)]
	if mark!=identity:
		identity=mark;clear();ready=false;next_check=0
	var delta=now-last_tick;last_tick=now
	if mark[2]=="" or app.screen=="home" or app.screen=="invalid_slot":
		clear();return
	if not Model.n(app.profile.get("level"),35,250):prior_active=false;return
	if now>=next_check:
		next_check=now+2000;ensure(app.source)
	var focus=ready and (not model.settings.focus_only or DisplayServer.get_name()=="headless" or DisplayServer.window_is_focused())
	var active=ready and focus and allowed(app) and model.eligible(app.profile) and not model.ledger(app.profile,Model.Rest.now()).is_empty()
	if active and prior_active and delta>0 and delta<=1000:elapsed_ms=mini(elapsed_ms+delta,int(model.settings.pending_cap)*int(model.settings.seconds_per_point)*1000)
	prior_active=active
func pending()->int:return int(elapsed_ms/(1000*int(model.settings.seconds_per_point))) if ready and model!=null else 0
func remainder()->int:return int(elapsed_ms/1000)%int(model.settings.seconds_per_point) if ready and model!=null else 0
func claim(app)->Dictionary:
	if not ready or model==null or app.screen!="world" or not is_instance_valid(app.world_view) or not allowed(app) or not app._wild_slot_current() or identity!=[app.source,app.SLOT,Model.Rest.owner(app.profile)]:return Model.no("正式人物场景已变。")
	var amount=pending()
	if amount<1:return Model.no("尚未积满实际时间。")
	var r=model.exchange(app.profile,Model.Rest.now(),amount)
	if not r.ok:return r
	app.capture_world()
	var s=app._commit_mode_candidate(r.profile,"world",app.source)
	if not s.get("ok",false):return Model.no("真实存档失败，仙气未扣、仙元未发。")
	app.profile.clear();app.profile.merge(r.profile,true);elapsed_ms-=amount*int(model.settings.seconds_per_point)*1000
	return r
