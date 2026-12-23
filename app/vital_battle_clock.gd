extends Node
## Real-time expiry updates an idle manual battle's actual displayed bars.
## No action, turn, reward, animation scheduling or audio is called here.
var host
var arena
var hud
var sim
var elapsed=0.0
func attach(h,a,display)->void:
	host=h;arena=a;hud=display;sim=h.sim;name="VitalBattleClock"
func _process(dt:float)->void:
	elapsed+=dt
	if elapsed<0.25:return
	elapsed=0.0
	if not is_instance_valid(host) or not is_instance_valid(arena) or not is_instance_valid(hud) or host.screen!="battle" or host.stage!=arena or host.sim!=sim:
		queue_free();return
	if sim.result!="" or not sim.expire_vitals():return
	var state=sim.snapshot();var actions=sim.actions()
	arena.update_state(state)
	hud.snap=state;hud.actions=actions;hud.paint_mode()
	for i in host.action_list.item_count:
		var id=str(host.action_list.get_item_metadata(i))
		for row in actions:
			if row.id==id:host.action_list.set_item_disabled(i,not row.enabled);break
	if not hud.cast_lock:
		# Preserve all unrelated commands. A spell newly unaffordable after
		# temporary MP expiry should no longer look usable in an open list.
		if hud.modes in ["magic","list"]:hud.open_mode(hud.modes)
		elif hud.modes=="aim":
			for a in actions:
				if a.id==hud.chosen and not a.enabled:hud.cancel_command();break
	if is_instance_valid(hud.medicine) and is_instance_valid(hud.medicine.window) and hud.medicine.window.visible:hud.medicine.render()
