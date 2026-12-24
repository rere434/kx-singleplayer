extends ConfirmationDialog
## Explicit single-cuisine choice. Migrating an unknown old total is never automatic.
const Cook=preload("res://game/cooking.gd")
var model
var operation_name=""
var app
var source=""
var screen=""
var slot=""
var role_owner=""
var opened_sha=""
var choice:OptionButton
var note:Label
var error:Label
func setup(a,operation:String,cuisine:int):
	app=a;operation_name=operation;source=app.source;screen=app.screen;slot=app.SLOT;role_owner=preload("res://game/local_rest.gd").owner(app.profile);opened_sha=app._wild_slot_sha();name="CuisineXpDialog"
	model=Cook.cached(source)
	if model==null or role_owner=="":queue_free();return
	title="厨神包点 · 选择菜系" if operation_name=="bun" else "旧厨师经验 · 选择归属"
	dialog_hide_on_ok=false;transient=true;exclusive=true;get_ok_button().text="确认使用" if operation_name=="bun" else "确认一次性归入";get_cancel_button().text="取消"
	var col=VBoxContainer.new();col.custom_minimum_size=Vector2(410,158);add_child(col)
	note=Label.new();note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size.y=82;col.add_child(note)
	choice=OptionButton.new();choice.name="CuisineXpChoice";col.add_child(choice)
	for c in Cook.CUISINES:choice.add_item(Cook.CUISINES[c]);choice.set_item_metadata(choice.item_count-1,c)
	choice.select(clampi(cuisine-1,0,7));choice.item_selected.connect(func(_i):refresh())
	error=Label.new();error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;error.add_theme_color_override("font_color",Color("#ffc98d"));col.add_child(error)
	confirmed.connect(apply);canceled.connect(queue_free);close_requested.connect(queue_free)
	refresh();popup_centered(Vector2i(435,230))
func current()->int:return int(choice.get_item_metadata(choice.selected))
func valid()->bool:
	return is_instance_valid(app) and app.source==source and app.screen==screen and app.SLOT==slot and not app.training and not app.block_save and role_owner!="" and preload("res://game/local_rest.gd").owner(app.profile)==role_owner and app._wild_slot_current() and app._wild_slot_sha()==opened_sha and model.fresh(false)
func refresh():
	var c=current();var l=model.ledger(app.profile);var before=model.cuisine_xp(l,c);var g=model.grade(app.profile,l,c)
	var allowed=valid() and not l.is_empty()
	if operation_name=="bun":
		note.text="消耗实际原厨神包点 ×1 · %s厨师经验 %d → %d（当前%d级）\n不会提升人物或菜谱经验，也不会增加其他菜系。"%[Cook.CUISINES[c],before,before+Cook.BUN_XP,g]
		allowed=allowed and model.bun_ready(app.profile,c)
	else:
		var old=int(l.get("unassigned_xp",0))
		note.text="旧版未记录菜系，仅保留了总经验%d。明确选择后，全部归入%s：%d → %d。已学菜谱、菜谱经验不变；不能再次分配。"%[old,Cook.CUISINES[c],before,before+old]
		allowed=allowed and model.settings.allow_legacy_assignment and old>0
	get_ok_button().disabled=not allowed
func apply():
	if not valid():error.text="人物、原资料或存档有变；请关闭重开。";refresh();return
	var r=model.use_bun(app.profile,current()) if operation_name=="bun" else model.assign_legacy(app.profile,current())
	if not r.ok:error.text=str(r.message);refresh();return
	var result=app._commit_mode_candidate(r.profile,screen,source)
	if not result.get("ok",false):error.text="没有写入；实物、经验、仙元均未变化。";refresh();return
	app.profile.clear();app.profile.merge(r.profile,true);app.tell(r.message)
	hide();queue_free()
	if screen=="equipment":app.equipment_page()
	elif screen=="profession":
		var pg=app.body.find_child("ProfessionPage",true,false)
		if pg!=null:pg._filter()
