extends Window
## Source index; may pass the chosen merchant to a separate explicitly confirmed local visit.
const Index=preload("res://game/cooking_market_guide.gd")
var model=Index.new()
var mats=OptionButton.new()
var merchants=ItemList.new()
var info=Label.new()
signal visit_requested(shop:String)
var travel=Button.new()
var rows=[]
func open_for(source:String,recipe:Dictionary)->void:
	name="CookingMarketGuide";title="食材在哪买 · 原柜台索引";size=Vector2i(595,410);min_size=Vector2i(450,325);transient=true;exclusive=true
	var margin=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(margin)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,12)
	var col=VBoxContainer.new();margin.add_child(col)
	var label=Label.new();label.text="菜谱："+str(recipe.get("name",""))+"　｜　本机查询，不是异地商店。";col.add_child(label);col.add_child(mats)
	col.add_child(merchants);merchants.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(info);info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	travel.text="查看本机采购行程…";travel.disabled=true;travel.pressed.connect(_visit);col.add_child(travel)
	var back=Button.new();back.text="返回烹饪";back.pressed.connect(queue_free);col.add_child(back);close_requested.connect(queue_free)
	mats.item_selected.connect(_pick);merchants.item_selected.connect(_detail)
	if not model.open(source):info.text=model.why
	else:
		for id in recipe.get("ingredients",{}):
			if not model.inputs.has(id):continue
			var m=model.items[id];mats.add_item("%s ×%d　｜　ID %s　原价 %d"%[m.name,recipe.ingredients[id],id,m.price]);mats.set_item_metadata(mats.item_count-1,id)
		if mats.item_count:mats.select(0);_pick(0)
		else:info.text="本菜谱没有可供核对的原料。"
	popup_centered()
func _pick(i:int):
	merchants.clear();rows=model.for_item(str(mats.get_item_metadata(i)))
	for id in rows:
		var row=model.sellers[id];var town=model.towns[row.domain]
		merchants.add_item("%s　%s　(%d,%d)"%[town.name,row.title,row.cell[0],row.cell[1]])
	if not rows.is_empty():merchants.select(0);_detail(0)
func _detail(i:int):
	if i<0 or i>=rows.size():return
	var r=model.sellers[rows[i]];var t=model.towns[r.domain]
	travel.disabled=not visit_requested.has_connections()
	info.text="%s · 原逻辑图 %s · %s\n导航点「%s」→ 同ID货架 %s「%s」；%s。\n标的是原导航坐标，不代表已取得NPC模型或原版对话。"%[t.name,t.id,t.physical,r.marker,r.id,r.title,model.terrain_label(t.id)]

func _visit():
	var picked=merchants.get_selected_items();if picked.is_empty() or picked[0]>=rows.size():return
	hide();visit_requested.emit(str(rows[picked[0]]));queue_free()
