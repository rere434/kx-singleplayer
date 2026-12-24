extends Node
## Owns only the local consumable overlay, never whole-game save orchestration.
const Med=preload("res://game/battle_medicine.gd")
const Grocery=preload("res://game/grocery_medicine.gd")
const Resist=preload("res://game/sleep_draughts.gd")
var logic=Med.new()
var grocery=Grocery.new()
var grocery_ready=false
var resistance=Resist.new()
var resistance_ready=false
func provider(id:String):
	if Resist.family(id)!="":return resistance
	return grocery if Grocery.Catalog.POTIONS.has(id) else logic
var host
var hud
var attached_root=""
var has_source=false
var window:AcceptDialog
var rows:OptionButton
var living_candidates:OptionButton
var grave_candidates:OptionButton
var pet_targets:OptionButton
var items_view:Label
var detail:Label
var summary:Label
var use_btn:Button
var kit_btn:Button
var post:Button
var key=""
var write_override:Callable # Optional test failure injection. Production uses the host revision-guarded write.
func setup(h,ui)->void:
	host=h;hud=ui;attached_root=host.source
	post=Button.new();post.name="FirstWinMedicineKit";post.text="查看首胜药囊";post.visible=false
	post.tooltip_text="普通斗法首胜后可手动领取一次；单机奖励来源。";hud.ftr.add_child(post);post.pressed.connect(open)
	window=AcceptDialog.new();window.title="战斗道具 · 本机药囊";window.transient=true;window.exclusive=true;window.visible=false
	hud.add_child(window);window.get_ok_button().text="关闭／取消";window.min_size=Vector2i(350,305)
	var v=VBoxContainer.new();window.add_child(v);v.add_theme_constant_override("separation",8)
	items_view=Label.new();items_view.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(items_view)
	rows=OptionButton.new();rows.name="MedicineChoices";v.add_child(rows);rows.item_selected.connect(func(_i):render())
	pet_targets=OptionButton.new();pet_targets.name="SleepDraughtTargets";v.add_child(pet_targets);pet_targets.visible=false;pet_targets.item_selected.connect(func(_i):render())
	living_candidates=OptionButton.new();living_candidates.name="ActualLivingAllies";v.add_child(living_candidates);living_candidates.visible=false;living_candidates.item_selected.connect(func(i):
		if i>0 and grave_candidates.item_count:grave_candidates.select(0)
		render())
	grave_candidates=OptionButton.new();grave_candidates.name="RealFallenCharacters";v.add_child(grave_candidates);grave_candidates.visible=false;grave_candidates.item_selected.connect(func(i):
		if i>0 and living_candidates.item_count:living_candidates.select(0)
		render())
	detail=Label.new();detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(detail)
	use_btn=Button.new();use_btn.name="UseMedicine";use_btn.text="确认：本回合自用一件";v.add_child(use_btn);use_btn.pressed.connect(use)
	kit_btn=Button.new();kit_btn.name="ClaimMedicineKit";kit_btn.text="领取单机首胜药囊";v.add_child(kit_btn);kit_btn.pressed.connect(claim)
	summary=Label.new();summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;v.add_child(summary)
func authorized()->bool:
	return is_instance_valid(host) and is_instance_valid(hud) and host.screen=="battle" and not host.training and host.sparring_backup.is_empty() and host.hunt_session.is_empty() and not host.block_save and host.stage==hud.get_parent() and host.sim!=null and host.source==attached_root and attached_root!="" and host.scan_result.get("ok",false)
func _active()->bool:return authorized() and host.sim.result=="" and not host.automated and not host.battle_presentation_blocked() and not hud.cast_lock
func sync()->void:
	if is_instance_valid(post):
		var ledger=host.profile.get(Med.KEY,{}) if authorized() else {}
		post.visible=authorized() and host.sim.result=="win" and ledger is Dictionary and not ledger.get("kit",false)
	if is_instance_valid(window) and window.visible and (not authorized() or key!=logic.turn_key(host.sim)):
		window.hide()
func open()->void:
	if not authorized():return
	if not has_source:has_source=logic.load_source(attached_root)
	if not grocery_ready and host.profile.get("inventory",{}) is Dictionary:
		for id in Grocery.Catalog.POTIONS:
			if host.profile.inventory.get(id,0)>0:grocery_ready=grocery.load_source(attached_root);break
	if not resistance_ready and host.profile.get("inventory",{}) is Dictionary:
		for id in Resist.ids():
			if resistance.n(host.profile.inventory.get(id,0),1,999999):resistance_ready=resistance.load_source(attached_root);break
	key=logic.turn_key(host.sim)
	living_candidates.clear();living_candidates.add_item("当前人物 · 自用");living_candidates.set_item_metadata(0,host.sim.actor);living_candidates.select(0)
	for ally in grocery.living.arm(grocery,host.profile,host.sim):
		living_candidates.add_item("同伴："+str(ally.name));living_candidates.set_item_metadata(living_candidates.item_count-1,grocery.living.PFX+str(ally.slot))
	grave_candidates.clear();grave_candidates.add_item("当前人物 · 自用");grave_candidates.set_item_metadata(0,host.sim.actor);grave_candidates.select(0)
	for sid in ["hero1","hero2"]:
		var v=Grocery.Graves.subject(host.sim,"grave:"+sid)
		if not v.is_empty():
			grave_candidates.add_item("墓中："+str(v.name));grave_candidates.set_item_metadata(grave_candidates.item_count-1,"grave:"+sid)
	pet_targets.clear()
	if resistance_ready:
		for target in resistance.target_slots(host.profile,host.sim):
			pet_targets.add_item("%s · %s"%[target.name,"出征一" if target.slot=="pet1" else "出征二"]);pet_targets.set_item_metadata(pet_targets.item_count-1,target.slot)
		if pet_targets.item_count:pet_targets.select(0)
	summary.text="普通斗法首胜仍仅领四种基础丹；进阶丹需炼制，杂货药需购买。"
	if not has_source and not grocery_ready and not resistance_ready:summary.text="没有可核对的战斗药原表。"
	rows.clear()
	for service in [logic,grocery,resistance]:
		if not service.available(attached_root,true):continue
		for id in service.items:
			if (service!=logic or id in Med.CRAFTED_IDS) and int(host.profile.inventory.get(id,0))<1:continue
			if service==resistance and not resistance.available_item(id,attached_root,true):continue
			var a=service.items[id];rows.add_item("%s  ·  %s +%d"%[a.name,Resist.title(a.group) if service==resistance else str(a.stat).to_upper(),a.amount]);rows.set_item_metadata(rows.item_count-1,id)
	if rows.item_count:rows.select(0)
	render();window.popup_centered_clamped(Vector2i(514,390),.92)
func _selected()->String:return str(rows.get_item_metadata(rows.selected)) if rows.selected>=0 and rows.selected<rows.item_count else ""
func _target()->String:
	if provider(_selected())==resistance:return str(pet_targets.get_item_metadata(pet_targets.selected)) if pet_targets.selected>=0 and pet_targets.selected<pet_targets.item_count else ""
	if provider(_selected())==grocery and _selected() in grocery.living.IDS and living_candidates.selected>0:return str(living_candidates.get_item_metadata(living_candidates.selected))
	if provider(_selected())==grocery and _selected() in Grocery.Graves.IDS and grave_candidates.selected>=0:return str(grave_candidates.get_item_metadata(grave_candidates.selected))
	return str(host.sim.actor)
func render()->void:
	var service=provider(_selected())
	living_candidates.visible=service==grocery and _selected() in grocery.living.IDS and living_candidates.item_count>1
	grave_candidates.visible=service==grocery and _selected() in Grocery.Graves.IDS and grave_candidates.item_count>1
	pet_targets.visible=service==resistance
	use_btn.text="确认：本回合给所选幻兽一枚" if service==resistance else "确认：本回合自用一件"
	if _target().begins_with("ally:"):use_btn.text="确认：本回合给所选在场同伴一件"
	if _target().begins_with("grave:"):use_btn.text="确认：本回合用一瓶救起所选人物／元婴"
	var ready=authorized() and service.available(attached_root,true)
	var p:Dictionary=host.profile if is_instance_valid(host) else {}
	if not logic._valid(p):
		items_view.text="背包或药囊记录无效。";detail.text="未改动库存或当前回合。";kit_btn.disabled=true;use_btn.disabled=true;return
	var holdings=[]
	for i in rows.item_count:
		var id=str(rows.get_item_metadata(i));holdings.append("%s×%d"%[provider(id).items[id].name,int(p.get("inventory",{}).get(id,0))])
	items_view.text="实际背包："+("、".join(holdings) if not holdings.is_empty() else "没有可验证的战斗药")
	kit_btn.disabled=not authorized() or not logic.available(attached_root,true) or not logic.eligible(p)
	var checked=service.preview(p,host.sim,_selected(),_target(),key,attached_root,ready and _active()) if ready else logic.err("缺少原资料或不属于普通战斗。")
	use_btn.disabled=not checked.ok or not _active()
	if not ready:detail.text=service.why if service.why!="" else "原资料不可验证，不能使用。"
	elif host.sim.result!="":detail.text="斗法已结束，只能核对首胜药囊。"
	elif checked.ok and checked.get("living_ally",false):detail.text="活同伴 %s：%s %d → %d（实际 +%d；本机药量比例 %d%%）。只使用一件、不复活倒地个体。"%[checked.who,checked.stat.to_upper(),checked.from,checked.to,checked.gain,checked.pct]
	elif checked.ok and checked.get("grave",false):detail.text="倒地的%s：0 → %d 生命。消耗一瓶%s和本次行动；复起量按本机配置，最多恢复至原上限。不影响其他身体。"%[checked.who,checked.to,checked.name]
	elif checked.ok and service==resistance and checked.group==Resist.ICE:detail.text="给 %s：抗冰冻 +%d点（本机抵抗+%d%%），本轮余下及接下来%d整轮。人物消耗一次行动；只在原真实冰冻命中后抵抗，不清除已冻结或阻止阳炎伤害。"%[checked.who.name,checked.amount,checked.pct,checked.rounds]
	elif checked.ok and service==resistance and checked.group==Resist.POISON:detail.text="给 %s：抗毒 +%d点（本机抵抗新毒状态+%d%%），本轮余下及接下来%d整轮。消耗人物一次行动；不免初始伤害、不清旧毒，不适用于普通持续伤害。"%[checked.who.name,checked.amount,checked.pct,checked.rounds]
	elif checked.ok and service==resistance:detail.text="给 %s：%s +%d点（本机抵抗+%d%%），本轮余下及接下来%d整轮有效。消耗当前人物一次行动。不能解除已中的控制，不带出战场。"%[checked.who.name,checked.label,checked.amount,checked.pct,checked.rounds]
	elif checked.ok:detail.text="本机目标：%s（当前行动人物）\n%s：%d → %d，本次实际 +%d；原药量 %d，最多回到上限。"%[host.sim.units[host.sim.actor].name,str(checked.stat).to_upper(),checked.from,checked.to,checked.gain,checked.nominal]
	else:detail.text=str(checked.message)
func _persist(candidate:Dictionary)->Dictionary:
	if not authorized():return {"ok":false}
	if write_override.is_valid():return write_override.call(candidate)
	return host._commit_mode_candidate(candidate,"battle",attached_root)
func claim()->void:
	if not authorized():return
	var r=logic.claim(host.profile,attached_root,true,_persist)
	summary.text=r.message;render();sync()
func use()->void:
	if not authorized():return
	var r=provider(_selected()).use(host.profile,host.sim,_selected(),_target(),key,host.source,_active(),_persist)
	if not r.ok:summary.text=str(r.message);render();return
	window.hide();host.handle_turn(r)
