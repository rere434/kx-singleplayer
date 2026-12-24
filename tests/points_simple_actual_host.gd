extends "res://tests/journey_ui.gd"
## A genuine prior earned profile from the P0 test; no account values filled or previous skill purchase repeated.
const Hero=preload("res://app/hero_points_page.gd")
const YuPage=preload("res://app/yuanying_page.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const Dev=preload("res://game/yuanying_growth.gd")
const Compare=preload("res://quests/bamboo_trial/trial.gd")
var proof={}
func finish()->void:
	if is_instance_valid(ui):ui.free();ui=null
	print("POINTS_SIMPLE_ACTUAL_HOST ",JSON.stringify({"checks":passed,"failed":failures,"proof":proof,"home":OS.get_environment("HOME")}))
	quit(0 if failures.is_empty() else 1)
func find_page(script):
	for n in ui.body.find_children("*","Control",true,false):
		if n is Control and n.get_script()==script:return n
	return null
func select(pg,id:String)->bool:
	pg.slots.charm.pressed.emit()
	if not pg.gear_choice.visible:return false
	for i in pg.gear_picker.item_count:
		if pg.gear_picker.get_item_metadata(i)==id:
			pg.gear_picker.select(i);pg.gear_picker.item_selected.emit(i)
			return pg.gear_offer.get("ok",false) and not pg.gear_choice.get_ok_button().disabled
	return false
func run()->void:
	root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-points-simple-host-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and FileAccess.file_exists(SLOT),"isolated actual previously paid slot"):finish();return
	var old=disk().profile;var yd=Yuan.status(old)
	if not ck(yd.ok and yd.exists and Dev.view(yd.data).remaining>=3 and int(old.inventory.get("110010",0))>0 and int(old.penglai_lessons.known.get("200640",0))==2 and old.wins==7,"preserved prior real battle, source, two grades, Yuan and physical plain item"):finish();return
	proof.old_sha=FileAccess.get_sha256(SLOT)
	if not ck(await start_host() and click("幻兽与装备") and click("装备与战利品") and click("人物配点"),"actual exploration and real original points page"):finish();return
	var pg=find_page(Hero)
	if not ck(pg!=null and pg.live.ok and pg.live.enabled and not pg.reset.disabled and pg.live.reserve==0,"real auto-allotted earned points, free reset is actually available"):finish();return
	var raw=FileAccess.get_file_as_bytes(SLOT)
	pg.reset.pressed.emit()
	if not ck(pg.op=="reset" and pg.quoted.view.reserve>0 and pg.advance.text.contains("每日一次") and FileAccess.get_file_as_bytes(SLOT)==raw,"explicit daily free redistribution shown but not spent"):finish();return
	pg.advance.pressed.emit()
	var reset_profile=disk().profile
	if not ck(pg.live.mode=="manual" and pg.live.reset_today and pg.live.reserve>0,"one explicit reset saved genuine previously allotted points"):finish();return
	var free_=int(pg.live.reserve);raw=FileAccess.get_file_as_bytes(SLOT)
	pg.buttons_fill[0].pressed.emit()
	if not ck(pg._sum_delta()==free_ and pg.quoted.view.reserve==0 and FileAccess.get_file_as_bytes(SLOT)==raw,"all-add actual read-only draft"):finish();return
	pg.undo.pressed.emit()
	if not ck(pg._sum_delta()==0 and pg.live.reserve==free_ and FileAccess.get_file_as_bytes(SLOT)==raw and pg.preset_grid.get_child_count()>0,"draft undo and original plans available"):finish();return
	var recipe=pg.model.plans_for(pg.school_id)[0]
	var exact=pg.model.preview(ui.profile,"preset",{"scheme":int(recipe.id)})
	pg.preset_grid.get_child(0).pressed.emit()
	if not ck(exact.ok and Compare.same_data(pg.quoted.next_profile,exact.next_profile) and pg.quoted.view.reserve==0 and FileAccess.get_file_as_bytes(SLOT)==raw,"actual recommendation read-only and exact same split"):finish();return
	pg.advance.pressed.emit()
	var allocated=disk().profile
	if not ck(pg.live.reserve==0 and Compare.same_data(allocated,exact.next_profile),"single actual explicit assignment, original same point result"):finish();return
	proof.person={"earned":free_,"plan":recipe.id,"before":reset_profile.hero_training.alloc,"after":allocated.hero_training.alloc}
	if not ck(click("返回人物装备") and click("元婴") and ui.screen=="yuanying","same actual Yuan window"):finish();return
	var yp=find_page(YuPage)
	if not ck(yp!=null and yp.fills.size()==5 and yp.native_skin,"actual original Yuan and bulk draft controls"):finish();return
	raw=FileAccess.get_file_as_bytes(SLOT);var avail=Dev.view(Yuan.status(allocated).data).remaining
	yp.fills[0].pressed.emit()
	if not ck(Dev.sum(yp.points)==avail and FileAccess.get_file_as_bytes(SLOT)==raw,"bulk Yuan draft no premature write"):finish();return
	yp.clear_draft.pressed.emit()
	for i in [0,1,2]:yp.increments[i].pressed.emit()
	var q=yp.point_offer.duplicate(true)
	if not ck(q.ok and Dev.sum(yp.points)==3 and yp.pay_points.text.contains("3点") and FileAccess.get_file_as_bytes(SLOT)==raw and not yp.confirm.visible,"only exact three actual earned points shown, clear irrevocable note"):finish();return
	var lock=ProjectSettings.globalize_path(SLOT)+".writing"
	if not ck(DirAccess.make_dir_absolute(lock)==OK,"actual isolated write contention"):finish();return
	yp.pay_points.pressed.emit();DirAccess.remove_absolute(lock)
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and Compare.same_data(ui.profile,allocated),"failed write point/attribute unchanged"):finish();return
	yp.pay_points.pressed.emit()
	var after_yuan=disk().profile
	if not ck(Compare.same_data(Yuan.status(after_yuan).data[Dev.KEY],q.after) and not yp.confirm.visible and yp.pay_points.disabled,"one actual button confirms three earned independent points"):finish();return
	proof.yuan={"before":avail,"after":Dev.view(Yuan.status(after_yuan).data).remaining,"allocated":q.request}
	if not ck(select(yp,"110010") and yp.gear_choice.ok_button_text=="确认转移","actual ordinary accessory selected with direct transfer quote"):finish();return
	raw=FileAccess.get_file_as_bytes(SLOT);yp.gear_choice.get_cancel_button().pressed.emit()
	if not ck(FileAccess.get_file_as_bytes(SLOT)==raw and select(yp,"110010"),"real cancel leaves exact inventory"):finish();return
	yp.gear_choice.get_ok_button().pressed.emit()
	var worn=disk().profile
	if not ck(int(worn.inventory["110010"])==int(after_yuan.inventory["110010"])-1 and Yuan.status(worn).data[Dev.KEY].slots.charm=="110010" and not yp.confirm.visible,"single real plain accessory transfer to independent slot"):finish();return
	if not ck(select(yp,""),"actual previously worn plain item return option"):finish();return
	yp.gear_choice.get_ok_button().pressed.emit()
	var returned=disk().profile
	if not ck(Compare.same_data(returned,after_yuan) and not yp.confirm.visible,"exact plain item count, return uses one modal, no unrelated mutation"):finish();return
	proof.accessory={"id":"110010","before":after_yuan.inventory["110010"],"worn":worn.inventory["110010"],"returned":returned.inventory["110010"]}
	raw=FileAccess.get_file_as_bytes(SLOT)
	yp.find_child("OpenFormalAscension",true,false).pressed.emit()
	if not ck(ui.screen=="formal_ascension" and FileAccess.get_file_as_bytes(SLOT)==raw and ui.sparring_backup.is_empty(),"direct real qualification page, no automatic trial or spend"):finish();return
	var final=disk().profile;proof.final_sha=FileAccess.get_sha256(SLOT)
	if not ck(click("返回资源台") and await reload_host() and Compare.same_data(disk().profile,final) and FileAccess.get_sha256(SLOT)==proof.final_sha,"actual separate cold reload, exact final balances and allocations"):finish();return
	old.erase("hero_training");old.erase(Yuan.KEY);final.erase("hero_training");final.erase(Yuan.KEY)
	ck(Compare.same_data(old,final),"unchanged previous skill receipts, wallet, inventory, pet, levels and all other progress");finish()
