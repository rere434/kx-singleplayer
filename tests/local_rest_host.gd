extends "res://tests/adventure_first_pet.gd"
const R=preload("res://game/local_rest.gd")
const Breeder=preload("res://game/breeder_policy.gd")
func finish():
	if is_instance_valid(ui):ui.free()
	print("REST_HOST "+JSON.stringify({"passed":passed,"errors":failures,"actual":measures}));quit(0 if failures.is_empty() else 1)
func open_rest():
	if not ui.world_view.get_node("ExplorationHUD").drawer.visible:click("地图")
	var h=ui.world_view.get_node("ExplorationHUD")
	h.rest_button.pressed.emit();await process_frame
	return h.rest_host
func except_rest(p:Dictionary)->Dictionary:
	var c=p.duplicate(true);c.erase(R.KEY)
	if c.get("journey",{}).get("accepted",false)==false:c.erase("journey")
	return c
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,760)
	var h=OS.get_environment("HOME").simplify_path()
	if not ck(h.get_file().begins_with("kx-rest-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and not FileAccess.file_exists(SLOT),"isolated formal slot"):finish();return
	if not ck(await new_adventure(),"new real formal avatar in original world"):finish();return
	var before=disk().profile;var oldloc=ui.world_view.state().cell
	var k=await open_rest()
	if not ck(k!=null and k.opened and not k.begin_btn.disabled and k.textures.size()==8 and k.textures.all(func(t):return t!=null and t.get_size()==Vector2(64,64)) and k.model.beds.size()==6 and k.model.settings.rest_seconds==30 and k.model.settings.buff_seconds==300 and k.model.settings.bonus_pct==100,"8 real native sleep DDS, six bed references, production30s/300s/double; "+k.model.reason):finish();return
	ck(k.model.beds.all(func(f):return k.model.reader.locate(f)==""),"do not misrepresent missing original beds")
	ck(not disk().profile.has(R.KEY),"opening only does not write")
	k.begin_btn.pressed.emit();await process_frame
	if not ck(k.mode=="resting" and not ui.world_view.is_processing() and disk().profile[R.KEY].state=="pending" and not k.model.finish(disk().profile,R.now()).ok,"durable pending, early finish rejected and map paused"):finish();return
	var initial=disk().profile[R.KEY].nonce
	await create_timer(1.2).timeout;k.close();await process_frame
	if not ck(ui.world_view.is_processing() and disk().profile[R.KEY].active_until==0 and except_rest(disk().profile)==except_rest(before) and await reload_host(),"interrupt grants nothing, cold reload pending"):finish();return
	k=await open_rest();k.begin_btn.pressed.emit();await process_frame
	if not ck(k.mode=="resting" and disk().profile[R.KEY].nonce!=initial and k.model.elapsed()<3000,"cold pending starts fresh full timer and new receipt"):finish();return
	var started=k.model.started
	while k.mode=="resting" and Time.get_ticks_msec()-started<36000:await process_frame
	var p=disk().profile;var receipt=p[R.KEY]
	if not ck(not k.opened and receipt.state=="finished" and receipt.active_until-receipt.completed_at==300 and receipt.next_allowed-receipt.completed_at==7200 and Time.get_ticks_msec()-started>=30000 and k.chip.visible,"real 30s and actual durable 5min bonus/cooldown: "+str(receipt)):finish();return
	measures.rest_seconds=float(Time.get_ticks_msec()-started)/1000.;measures.window=receipt.active_until-receipt.completed_at
	ck(except_rest(p)==except_rest(before) and ui.world_view.state().cell==oldloc and ui.world_view.is_processing(),"no coins, items, pets, XP or movement from rest itself")
	ck(not k.model.finish(p,R.now()).ok and not k.model.reserve(p,R.now()).ok,"replay and refresh denied")
	if not ck(await reload_host(),"cold load active buff"):finish();return
	k=await open_rest()
	if not ck(k.begin_btn.disabled and k.chip.visible and disk().profile[R.KEY]==receipt,"cooldown retained on cold load and native buff chip visible"):finish();return
	k.close();await process_frame
	var base=int(ui.book.values.reward_xp);var xp_cap=int(ui.book.values.level_xp);var src=ui.source
	ck(ui.growth.initials.root_path==src,"ordinary reward reads exact bound source root")
	if not ck(click("进入斗法") and await auto_win(),"real ordinary battle after rest"):finish();return
	var won=disk().profile;var snap=ui.sim.snapshot()
	if not ck(int(won.wins)==1 and int(won.gold)==72 and (int(won.level)-int(before.level))*xp_cap+int(won.xp)-int(before.xp)==base*2 and ui.log_text.contains("精神焕发人物额外"),"actual saved hero gets twice ordinary XP and unchanged silver: "+ui.log_text):finish();return
	var control=p.duplicate(true);control.erase(R.KEY)
	var normal=ui.growth.claim_reward(control,snap,true)
	ck(normal.ok and normal.xp==base and normal.rest_bonus_xp==0 and Trial.same_data(control.pets,won.pets) and Trial.same_data(control.inventory,won.inventory) and control.gold==won.gold,"pets, items, gold exactly unboosted comparison from same true victory")
	measures.base=base;measures.hero_xp=base*2;measures.pet_award=normal.pet_xp_awarded;measures.silver=won.gold
	var old=won.duplicate(true);ui.refresh_battle();ck(disk().profile==old,"repaint cannot duplicate bonus")
	var probe=p.duplicate(true)
	var free=ui.growth.claim_reward(probe,snap,false)
	ck(free.ok and free.xp==base and free.rest_bonus_xp==0 and probe[R.KEY]==p[R.KEY],"nonordinary victory no rest XP")
	var breeder=p.duplicate(true)
	if ck(Breeder.change(breeder,true,func(_x):return {"ok":true}).ok,"actual formal breeder state acquired"):
		var div=ui.growth.claim_reward(breeder,snap,true)
		ck(div.ok and div.xp==0 and div.breeder_xp==base and div.rest_bonus_xp==0,"exclusive breeder share no multiplication")
	var probe2=p.duplicate(true)
	ck(R.stage_bonus(probe2,src,true,base,false,true)==0 and R.stage_bonus(probe2,src,true,base,true,false)==0,"default Yuan share and exclusive training do not multiply")
	var converted=p.duplicate(true);converted[R.KEY].yuan_share=true
	ck(R.stage_bonus(converted,src,true,23,false,true)==23,"opt-in only supplied actual hero share, not Yuan pool")
	var expired=p.duplicate(true);expired[R.KEY].completed_at-=301;expired[R.KEY].started_at-=301;expired[R.KEY].active_until-=301;expired[R.KEY].last-=301;expired[R.KEY].next_allowed-=301
	ck(R.stage_bonus(expired,src,true,base,false,false)==0,"expired boost excluded")
	var rollback=p.duplicate(true);rollback[R.KEY].last=R.now()+5
	ck(R.stage_bonus(rollback,src,true,base,false,false)==0,"clock rollback below last observed blocks boost")
	var corrupt=p.duplicate(true);corrupt[R.KEY].bonus_pct=999
	ck(R.stage_bonus(corrupt,src,true,base,false,false)==0,"malformed receipt fails closed, ordinary reward unaffected")
	var bad=FileAccess.open(R.LOCAL,FileAccess.WRITE);bad.store_string('{"rest_seconds":0}');bad.close()
	ck(R.stage_bonus(p.duplicate(true),src,true,base,false,false)==0,"bad local configuration disables only rest multiplier")
	finish()
