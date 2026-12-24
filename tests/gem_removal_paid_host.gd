extends "res://tests/socket_host.gd"
const KX_RING="140030"
const STRICT=preload("res://game/socket_smith.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("GEM_REMOVAL_HOST ",JSON.stringify({"checks_pass":passed,"errors":failures,"evidence":measures}));quit(0 if failures.is_empty() else 1)
func same(a,b):return preload("res://quests/bamboo_trial/trial.gd").same_data(a,b)
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME")
	if not ck(home.get_file().begins_with("kx-gem-detach-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"private authorized test copy"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	var before=disk().profile.duplicate(true);var start=State.record(before,KX_RING)
	if not ck(before.gold==9026 and before.wins==35 and start.uid==7 and start.rank==9 and start.socket.holes==2 and start.socket.gem=="8001016" and start.socket.gem2 in ["8001010",""],"legitimate old two-stone ring or already processed paid save"):finish();return
	if not ck(await start_host() and open_bag(),"actual saved game home → original bamboo map → inventory"):finish();return
	var pg=open_socket()
	if not ck(pg!=null and choose(pg,KX_RING) and not pg.second_slot.disabled,"actual backpack socket UI selects already owned UID7"):finish();return
	pg.second_slot.pressed.emit()
	if start.socket.gem2!="":
		var old=FileAccess.get_file_as_bytes(SLOT)
		if not ck(not pg.remove_button.disabled and not pg.system.policy.inlay_fee_mode=="original","actual second stone selectable; default separate price policy"):finish();return
		pg.remove_button.pressed.emit()
		if not ck(pg.token>0 and pg.confirm.visible and pg.confirm.text.contains("不返还") and pg.system.pending.quote.material=="8001010" and pg.system.pending.quote.cost==0 and pg.system.pending.quote.hole==2 and old==FileAccess.get_file_as_bytes(SLOT),"quote explicitly names experience gem, second hole, zero local removal fee; no prepayment"):finish();return
		var stale=pg.token;pg.cancel.pressed.emit();ck(not pg.system.commit(ui.profile,stale,pg.persist_profile).ok and old==FileAccess.get_file_as_bytes(SLOT),"cancel invalidates destructive confirmation, bytes intact")
		pg.remove_button.pressed.emit();pg.confirm.pressed.emit()
		if not ck(pg.status.text.begins_with("已保存") and pg.remove_button.disabled and not pg.confirm.visible,"one confirmed second-slot destruction saved; action cannot be submitted again"):finish();return
	else:ck(pg.remove_button.disabled,"resume at already removed gem, no second destruction")
	var result=State.record(disk().profile,KX_RING).duplicate(true);var expected=start.duplicate(true);expected.socket.gem2=""
	if not ck(same(result,expected) and same(before.inventory,disk().profile.inventory) and same(before.local_paired_jewelry_v1,disk().profile.local_paired_jewelry_v1) and disk().profile.gold==9026,"real UID7 still has two holes, +9, spirit24000 and original agility stone; inventory & twin unchanged"):finish();return
	if not ck(click("返回人物背包"),"return to bag and discard original pending state"):finish();return
	# Only in this disposable home; no actual source or silver is changed.
	var f=FileAccess.open(STRICT.LOCAL,FileAccess.WRITE);if f==null:ck(false,"cannot write test-only rule");finish();return
	f.store_string(JSON.stringify({"inlay_fee_mode":"original"}));f.close()
	pg=open_socket()
	if not ck(pg!=null and choose(pg,KX_RING) and pg.system.policy.inlay_fee_mode=="original","reopened original-fee policy without altering profile"):finish();return
	pg.second_slot.pressed.emit()
	var funds=pg.system.preview(ui.profile,"inlay",KX_RING,"8001010",2)
	var keep=FileAccess.get_file_as_bytes(SLOT)
	ck(not funds.ok and funds.code=="funds" and funds.message.contains("10000") and pg.inlay_button.disabled and FileAccess.get_file_as_bytes(SLOT)==keep,"9026 < native 10000: refuses, no invented currency or loose stone")
	measures={"uid":7,"hole1":result.socket.gem,"hole2":result.socket.gem2,"remaining_open":result.socket.holes,"silver":disk().profile.gold,"wins":disk().profile.wins,"strict_inlay":"funds refused; no payment"}
	finish()
