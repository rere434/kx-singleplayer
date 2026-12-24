extends Window
const Audit=preload("res://world/map_terrain_check.gd")
const Reader=preload("res://world/source_reader.gd")
var svc
var profile:Dictionary
var w
var root_path=""
var who={}
var arrival=[]
var save_to:Callable
var audit=Audit.new()
var terrain_hashes={}
var rack=preload("res://app/food_market_shelf.gd").new()
var grid= rack.grid
var card=Label.new()
var quantity=SpinBox.new()
var selection=""
var message=Label.new()
var action=Button.new()
var approve=Button.new()
var abort=Button.new()
var ticket=0
func setup(service,p:Dictionary,world,source:String,r:Dictionary,writer:Callable)->void:
	svc=service;profile=p;w=world;root_path=source;who=r.duplicate(true);arrival=w.state().cell.duplicate();save_to=writer
	name="OriginalFoodCounter";title="%s · %s"%[svc.guide.towns[r.domain].name,r.title];transient=true;exclusive=true;size=Vector2i(530,380);min_size=Vector2i(435,322)
	var margin=MarginContainer.new();add_child(margin);margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,10)
	var v=VBoxContainer.new();margin.add_child(v);var top=Label.new();top.text="%s　（%d,%d）  ·  原柜台 %s"%[r.title,r.cell[0],r.cell[1],r.id];v.add_child(top)
	var split=HBoxContainer.new();split.size_flags_vertical=Control.SIZE_EXPAND_FILL;v.add_child(split)
	split.add_child(rack);rack.setup(source,r.stock,svc.guide.items);rack.item_picked.connect(select);rack.page_turned.connect(_changed_page)
	var detail=VBoxContainer.new();split.add_child(detail);detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.add_child(card);card.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;card.text="选择一份食材，查看原物品及实付价。"
	detail.add_child(message);message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;message.text="核验本机所处地图的完整地表…"
	var row=HBoxContainer.new();v.add_child(row);quantity.min_value=1;quantity.max_value=1;quantity.step=1;quantity.allow_greater=false;quantity.allow_lesser=false;quantity.tooltip_text="仅原可堆99食材支持本机一次采购多份；每份按标明的单价结算。";row.add_child(quantity);quantity.value_changed.connect(_units);action.text="购买 1 份";action.pressed.connect(ask);row.add_child(action);action.disabled=true
	approve.text="确认付款";approve.pressed.connect(pay);row.add_child(approve);approve.hide()
	abort.text="取消这笔";abort.pressed.connect(clear);row.add_child(abort);abort.hide()
	var close=Button.new();close.text="离开";close.pressed.connect(queue_free);row.add_child(close);close_requested.connect(queue_free)
	var rr=Reader.new();rr.open(root_path,w.state().supplement_root);audit.begin(rr,str(svc.guide.towns[r.domain].physical))
	popup_centered_clamped(size,.92)
func _process(_dt):
	if not is_instance_valid(w) or not w.is_visible_in_tree() or w.state().cell!=arrival:queue_free();return
	if audit.phase=="checking":
		audit.step(8,4500)
		if audit.phase=="ready":
			for path in audit.stamps:
				var hash=FileAccess.get_sha256(path);if hash.length()!=64:message.text="地图资料不可读。";return
				terrain_hashes[path]=hash
			select(who.stock[0])
	if audit.phase=="failed":message.text="不能用缺失地表交易："+audit.why;action.disabled=true
func live(deep:=false)->bool:
	if not visible or is_queued_for_deletion() or not is_instance_valid(w) or not w.is_visible_in_tree() or audit.phase!="ready" or terrain_hashes.size()!=audit.stamps.size() or not audit.unchanged() or not save_to.is_valid():return false
	var s=w.state()
	var path=audit.reader.locate("map/map/"+str(svc.guide.towns[who.domain].physical)+".dmap")
	if s.cell!=arrival or svc.merchant_at(w,root_path)!=who or not terrain_hashes.has(path) or terrain_hashes[path]!=w._loaded_dmap:return false
	if deep:
		for f in terrain_hashes:
			if terrain_hashes[f]!=FileAccess.get_sha256(f):return false
	return true
func clear():
	ticket=0;svc.cancel();approve.hide();abort.hide()
func _changed_page():
	clear();selection="";quantity.max_value=1;quantity.set_value_no_signal(1);quantity.editable=false;action.disabled=true;card.text="选择本页食材。";message.text="已取消上一页的未付订单。"
func select(id:String):
	if id not in who.stock.slice(rack.page*20,(rack.page+1)*20):return
	clear();selection=id;rack.mark(id);quantity.set_value_no_signal(1)
	var item=svc.guide.items[id];var icon=rack.images.get(id,{});card.text="%s　×1\n原物品 %s · 货架 %s\n身上 %d 份%s"%[item.name,id,who.id,int(profile.get("inventory",{}).get(id,0)),"" if icon.get("status")=="ready" else "\n未导入对应的原图标，保留原名。"]
	var q=svc.estimate(profile,who.id,id)
	quantity.max_value=int(q.get("max_units",1));quantity.editable=q.ok and q.max_units>1;_units(quantity.value)
func _units(_value:float):
	clear();if selection=="":return
	var q=svc.estimate(profile,who.id,selection,int(quantity.value));action.disabled=not q.ok or not live();action.text="购买 %d 份"%int(quantity.value)
	message.text=("%s · 原单价%d / 本机每份%d银。\n%d份共%d银 · 身上%d银。"%[svc.guide.items[selection].name,q.raw,q.price,q.quantity,q.total,profile.gold]) if q.ok else q.message
func ask():
	var q=svc.quote(profile,who.id,selection,live,int(quantity.value))
	if not q.ok:message.text=q.message;return
	ticket=int(q.ticket);message.text=q.message;approve.show();abort.show()
func pay():
	var q=svc.commit(profile,ticket,live.bind(true),save_to);clear();select(selection);message.text=q.message
func _exit_tree():if svc!=null:svc.cancel()
