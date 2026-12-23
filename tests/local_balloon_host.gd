extends "res://tests/adventure_first_pet.gd"
const B=preload("res://game/local_balloon.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("BALLOON_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func pop_hit(k,b:Dictionary):
	var m=InputEventMouseButton.new();m.button_index=MOUSE_BUTTON_LEFT;m.pressed=true;m.position=b.p;k.field._gui_input(m)
func pick(k,matching:bool)->Dictionary:
	for b in k.field.drawn:
		if not k.model.popped.has(b.id) and (b.kind==k.model.target)==matching and Rect2(Vector2(35,45),B.FIELD-Vector2(70,80)).has_point(b.p):return b
	return {}
func open_game():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	if not click("打气球小游戏"):return null
	await process_frame
	return ui.world_view.get_node_or_null("ExplorationHUD/LocalBalloonHost")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-balloon-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated real new slot"):finish();return
	if not ck(await new_adventure(),"fresh named adventure avatar on actual map"):finish();return
	var before=disk().profile;var oldloc=ui.world_view.state().cell
	var k=await open_game()
	if not ck(k!=null and k.opened and not k.start_btn.disabled and k.field.original_count==4 and k.model.raw.GameName=="打气球" and k.model.raw.MaxScore=="30" and k.model.raw.Width=="800" and not k.model.flash_present,"actual original game table 800x600 + four locally loaded native icons, missing original Flash"):finish();return
	for sz in [Vector2i(1280,760),Vector2i(900,570)]:
		root.size=sz
		for i in 8:await process_frame
		if not ck(Rect2(Vector2.ZERO,Vector2(sz)).encloses(k.canvas.get_global_rect()),"logical original-sized game fits "+str(sz)):finish();return
	root.size=Vector2i(1280,760);await process_frame
	if not ck(not disk().profile.has(B.KEY),"opening only is read-only"):finish();return
	var chosen=k.model.preview_target;k.start_btn.pressed.emit();await process_frame
	if not ck(k.mode=="playing" and k.model.target==chosen and disk().profile[B.KEY].state=="started" and disk().profile[B.KEY].xp==0,"formal start consumes exactly one daily receipt before play"):finish();return
	if not ck(not k.model.availability(disk().profile,int(Time.get_unix_time_from_system())).ok and not k.model.settle(disk().profile,int(Time.get_unix_time_from_system()),int(ui.book.values.level_xp)).ok,"early grant and second daily reservation rejected"):finish();return
	for i in 5:await process_frame
	var a=pick(k,true);var b=pick(k,false)
	if not ck(not a.is_empty() and not b.is_empty(),"actual visible correct and wrong motifs spawned in distinct lanes"):finish();return
	pop_hit(k,a)
	if not ck(k.model.score()==10 and k.model.correct==1 and k.model.combo==1 and k.audio.last_ref=="sound/Object_Click.wav","actual field mouse hit +10 / combo / orig general click sample"):finish();return
	pop_hit(k,b)
	if not ck(k.model.score()==2 and k.model.wrong==1 and k.model.combo==0,"actual wrong pattern -8 and breaks combo"):finish();return
	# Replay same coordinates while source is unchanged: can't pop same balloon twice.
	if k.model.popped.has(a.id) and not k.model.live.any(func(z):return z.id==a.id):ck(true,"popped source ID retired")
	else:ck(false,"popped source ID still live")
	# Emulate a delayed event: the frame remains the same even after the logical center has moved
	# farther than one hit radius. Hit detection still finds the exact shown ball.
	var snapshot=k.model.display_snapshot(k.model.elapsed());var delayed={}
	for bb in snapshot:
		if bb.kind==k.model.target and Rect2(35,45,730,430).has_point(bb.p):delayed=bb;break
	var started=k.model.started
	if not ck(not delayed.is_empty(),"snapshot fixture has visible correct ball"):finish();return
	await create_timer(.55).timeout
	var old=k.model.correct
	ck(k.model.hit_display(delayed.p,snapshot)==1 and k.model.correct==old+1,"low-FPS delayed input resolves last drawn coordinate despite real movement")
	while k.mode=="playing" and Time.get_ticks_msec()-started<35000:
		var hit=pick(k,true)
		if not hit.is_empty():pop_hit(k,hit)
		await process_frame
	if not ck(k.mode=="result" and Time.get_ticks_msec()-started>=30000 and k.model.best>=20 and k.ended.ok,"real 30-second round and 20+ consecutive physical hits finish"):finish();return
	var p=disk().profile;var receipt=p[B.KEY]
	if not ck(receipt.state=="finished" and receipt.correct==k.model.correct and receipt.wrong==k.model.wrong and receipt.best==k.model.best and receipt.xp==k.model.award().xp and receipt.xp>0,"actual local reward and exact gameplay statistics persist"):finish();return
	var step=int(ui.book.values.level_xp)
	if not ck((int(p.level)-int(before.level))*step+int(p.xp)-int(before.xp)==int(receipt.xp) and p.gold==before.gold and p.wins==before.wins and p.pets==before.pets and ui.world_view.state().cell==oldloc,"only character XP changes and actual position/pets remain"):finish();return
	ck(not k.model.settle(p,int(Time.get_unix_time_from_system()),step).ok,"finish cannot be replayed")
	var raw=FileAccess.get_file_as_bytes(SLOT)
	measures={"score":k.model.score(),"correct":receipt.correct,"wrong":receipt.wrong,"best":receipt.best,"xp":receipt.xp,"seconds":float(Time.get_ticks_msec()-started)/1000.}
	k.result_close.pressed.emit()
	ck(ui.world_view.is_processing(),"normal world resumes after modal")
	if not ck(await reload_host(),"cold reload stored formal result"):finish();return
	k=await open_game()
	if not ck(k.start_btn.disabled and not k.practice_btn.disabled and not k.model.ledger(disk().profile).is_empty() and disk().profile[B.KEY]==receipt,"today persisted; separate no-reward practice remains"):finish();return
	k.practice_btn.pressed.emit();await process_frame
	if not ck(k.mode=="playing" and k.model.practice,"practice actually starts from cold slot"):finish();return
	var b2=pick(k,true)
	if not b2.is_empty():pop_hit(k,b2)
	k.close();await process_frame
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and disk().profile[B.KEY]==receipt,"practice doesn't write slot even on abort"):finish();return
	# Source-based ledger guard synthetic time only: no mutation of the actual save.
	var start=int(receipt.last);var copied=disk().profile.duplicate(true)
	var midnight=(int(receipt.day)+1)*86400-B.DAY_ZONE*3600
	var probe=k.model.reserve(copied,maxi(midnight,start+1))
	if not ck(probe.ok and probe.profile[B.KEY].state=="started" and not k.model.reserve(copied,start-1).ok and not k.model.reserve(probe.profile,maxi(midnight,start+1)).ok,"next-day availability / clock rollback / interrupted receipt guard"):finish();return
	copied[B.KEY].best=999
	ck(k.model.ledger(copied).is_empty(),"malformed saved receipt fails closed")
	var f=FileAccess.open(B.LOCAL,FileAccess.WRITE);f.store_string('{"xp_cap":-1}');f.close()
	ck(not k.model.fresh() and not B.new().prepare(ui.source),"bad local config fails closed")
	finish()
