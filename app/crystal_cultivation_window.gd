extends Window
## Grounded in the existing AttributeM altar, original left/right donor and
## confirmation pattern; not a purported historical standalone window.
const Model=preload("res://game/crystal_cultivation.gd")
var altar
var host
var key:String
var source:String
var selection:OptionButton
var note:Label
var inspect_btn:Button
var confirm:ConfirmationDialog
var pending={}
var used=false
func setup(a,k:String)->void:
	altar=a;host=a.host;key=k;source=host.source;name="CrystalCultivationWindow";title="幻化炉 · 水晶儿内丹修行"
	size=Vector2i(475,340);transient=true;exclusive=true;close_requested.connect(queue_free)
	var root=MarginContainer.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(root)
	for s in ["left","right","top","bottom"]:root.add_theme_constant_override("margin_"+s,12)
	var panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",a.frame("BackGroundBG"));root.add_child(panel)
	var col=VBoxContainer.new();panel.add_child(col);a.txt(col,"主幻兽："+str(host.profile.pets[key].name),20,a.GOLD)
	a.txt(col,"副幻兽：只可选本人用普通27灵石礼包孵化的水晶儿。将永久消耗此UID，保留主宠的初值与普通星。",14)
	selection=OptionButton.new();col.add_child(selection)
	for id in host.profile.pets:
		var pet=host.profile.pets[id]
		if id==key or pet.get("type_id")!=Model.Parcel.SPEC or not pet.get("birth6") is Dictionary:continue
		selection.add_icon_item(a.face(id),"%s　Lv.%s　%s"%[pet.name,pet.level,str(pet.birth6.uid).left(14)]) if a.face(id)!=null else selection.add_item(pet.name+"　"+id)
		selection.set_item_metadata(selection.item_count-1,id)
	note=a.txt(col,"普通水晶儿可给异种宠增加内丹修为。具体数值缺原服公式，由本机工作台 crystal_cultivation 明示配置。",14)
	inspect_btn=a.act(col,"核对本人主副宠、草及修为",inspect,true);inspect_btn.name="PreviewCrystalCultivation";inspect_btn.disabled=selection.item_count==0
	a.act(col,"返回",queue_free)
	confirm=ConfirmationDialog.new();confirm.title="永久消耗选中的水晶儿";confirm.ok_button_text="确认消耗这一只";confirm.cancel_button_text="保留";confirm.confirmed.connect(commit);confirm.canceled.connect(func():pending={});add_child(confirm);popup_centered()
func alive()->bool:
	return not used and is_instance_valid(altar) and is_instance_valid(host) and host.screen=="pets" and host.source==source and not host.training and not host.block_save and not host.xp_source_mismatch and host._wild_slot_current()
func inspect()->void:
	if not alive() or selection.selected<0:note.text="角色或档位不可写，未消耗。";return
	var id=str(selection.get_item_metadata(selection.selected));var q=Model.quote(host.profile,key,id,host.book.pet_core,altar.held_egg_source,host.growth.fusion_policy)
	if not q.ok:note.text=q.message;pending={};return
	pending=q;confirm.dialog_text="%s 内丹修为 %d → %d（本机本次 +%d）；需草 %d。永久消耗 %s，UID %s。不使用75%%六维吸收，不增普通星或凭空生成道具。"%[q.main_name,q.before,q.after,q.receipt.points,q.grass_cost,q.donor_name,q.receipt.donor]
	confirm.popup_centered(Vector2i(465,210))
func commit()->void:
	var q=pending;pending={}
	if not alive():note.text="档位变化，未消耗。";return
	var v=Model.commit(host.profile,q,host.book.pet_core,altar.held_egg_source,host.growth.fusion_policy,host._commit_mode_candidate.bind("pets",source))
	note.text=v.message
	if v.ok:
		used=true;inspect_btn.disabled=true;altar.auxiliaries.erase(q.aux);altar.mains.erase(q.aux);altar.chosen.erase(q.aux);altar.armed=false;altar.armed_individuals={};altar.fee_review={}
		# External shell refresh is deferred until this explanatory modal closes.
		var h=host
		tree_exited.connect(func():if is_instance_valid(h) and h.screen=="pets":h.pet_page.call_deferred(),CONNECT_ONE_SHOT)
