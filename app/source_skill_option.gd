extends OptionButton
## Accessible list uses the same cached facts as the visible battle grid.
## The selected control gets the shared custom card; native popup rows have
## identical plain-text tooltips, without introducing a second selection route.
const Card=preload("res://app/slot_detail_card.gd")
const Detail=preload("res://app/battle_skill_detail.gd")
var _details:Dictionary={}
func _ready()->void:
	item_selected.connect(func(_i):refresh_selected_detail())
	add_theme_constant_override("icon_max_width",23)
	get_popup().add_theme_constant_override("icon_max_width",23)
func clear_details()->void:
	_details.clear();tooltip_text=""
func bind_item_detail(index:int,data:Dictionary)->void:
	if index<0 or index>=item_count:return
	_details[index]=data.duplicate(true)
	get_popup().set_item_tooltip(index,Detail.as_text(data))
	refresh_selected_detail()
func refresh_selected_detail()->void:
	tooltip_text=Detail.as_text(_details.get(selected,{}))
func detail_snapshot(index:int)->Dictionary:return _details.get(index,{}).duplicate(true)
func _get_tooltip(_at_position:Vector2)->String:return Detail.as_text(_details.get(selected,{}))
func _make_custom_tooltip(for_text:String)->Object:
	return Card.make(_details.get(selected,{}),for_text,get_theme_default_font())
