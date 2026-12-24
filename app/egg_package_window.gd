extends Window
signal opened(message:String,egg:String)
const Packs=preload("res://game/egg_package.gd")
const Role=preload("res://game/role_creation.gd")
var profile:Dictionary
var service
var pack_id=""
var quote={}
var selection:ItemList
var confirm:Button
var feedback:Label
var cancel:Button
var preview:Button
var writer:Callable
func open(p:Dictionary,root:String,births,id:String,sink:Callable)->void:
	profile=p;pack_id=id;writer=sink;service=Packs.source(root,births,true)
	title=Packs.pack_info(id).name;size=Vector2i(474,480 if id==Packs.OFFICE else 380);min_size=Vector2i(360,320);transient=true;exclusive=true
	close_requested.connect(queue_free)
	var margin=MarginContainer.new();add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left","top","right","bottom"]:margin.add_theme_constant_override("margin_"+k,10)
	var base=VBoxContainer.new();base.add_theme_constant_override("separation",7);margin.add_child(base)
	var header=Label.new();header.text="选择同一种%s蛋 ×%d（已付仙元）"%["官职" if id==Packs.OFFICE else "原生",Packs.pack_info(id).qty];if Packs.City.ROUTES.has(id):header.text="已付金币 · 拆包取得%s蛋 ×1（不会再扣钱）"%Packs.City.ROUTES[id][2]
	if Packs.Heart.BOXES.has(id):header.text="已付蛋宠之心 · 拆包取得原蛋1颗（不再扣币）"
	if id==Packs.Crystal.BOX:header.text="已付27灵石 · 拆普通水晶儿礼包取得一枚蛋，不再收费"
	header.add_theme_font_size_override("font_size",18);base.add_child(header)
	selection=ItemList.new();selection.name="NativeEggChoices";selection.size_flags_vertical=Control.SIZE_EXPAND_FILL;selection.fixed_icon_size=Vector2i(44,44);selection.max_columns=2;selection.same_column_width=true;base.add_child(selection)
	for e in Packs.choices(id):
		var fact=service.facts.get(e,{});var f=service.source_defs.get(e,{"name":Packs.City.ROUTES[id][2] if Packs.City.ROUTES.has(id) else e})
		var icon=service.portrait(e) if not fact.is_empty() else null
		var i=selection.add_item(f.name,icon);selection.set_item_metadata(i,e);selection.set_item_disabled(i,fact.is_empty());selection.set_item_tooltip(i,"原蛋、原种及原头像已核；缺原体只作储备。" if not fact.is_empty() else "本机原资料不齐。")
	if (Packs.City.ROUTES.has(id) or Packs.Heart.BOXES.has(id) or id==Packs.Crystal.BOX) and selection.item_count==1 and not selection.is_item_disabled(0):selection.select(0)
	selection.item_selected.connect(func(_i):quote={};refresh())
	feedback=Label.new();feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;feedback.custom_minimum_size.y=44;base.add_child(feedback)
	var row=HBoxContainer.new();base.add_child(row)
	preview=Button.new();preview.name="NativeEggPreview";preview.text="核对开包";row.add_child(preview);preview.pressed.connect(check)
	confirm=Button.new();confirm.name="NativeEggConfirm";confirm.text="确认开启";row.add_child(confirm);confirm.pressed.connect(commit_choice)
	cancel=Button.new();cancel.name="NativeEggCancel";cancel.text="取消";row.add_child(cancel);cancel.pressed.connect(queue_free)
	refresh();popup_centered()
func refresh()->void:
	var ids=selection.get_selected_items();preview.disabled=ids.is_empty()
	confirm.disabled=quote.is_empty();preview.visible=quote.is_empty();confirm.visible=not quote.is_empty()
	feedback.text="选择一种取得该包全部蛋；持蛋不占成宠格，缺原3D身体/动作时孵化后仅作储备。" if quote.is_empty() else str(quote.message)
	if quote.is_empty() and (Packs.City.ROUTES.has(pack_id) or Packs.Heart.BOXES.has(pack_id) or pack_id==Packs.Crystal.BOX):feedback.text="该礼包对应唯一原蛋。可先核对，再确认拆包。"
func check()->void:
	var ids=selection.get_selected_items();if ids.is_empty():return
	var q=service.quote(profile,pack_id,str(selection.get_item_metadata(ids[0])))
	if not q.ok:feedback.text=q.message;return
	quote=q;refresh();cancel.grab_focus()
func commit_choice()->void:
	if quote.is_empty() or not writer.is_valid():return
	var q=service.opened(profile,quote)
	if not q.ok:feedback.text=q.message;quote={};confirm.disabled=true;preview.show();confirm.hide();return
	var r=writer.call(q.profile.duplicate(true))
	if not r is Dictionary or r.get("ok")!=true:feedback.text="保存失败；原包完整保留，可重试。";return
	profile.clear();profile.merge(q.profile,true);opened.emit(q.message,str(quote.egg));quote={};queue_free()
