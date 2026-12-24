extends VBoxContainer
signal back_requested
const Model=preload("res://game/city_fish_sale.gd")
var svc=Model.new()
var profile:Dictionary
var shelf=preload("res://app/food_market_shelf.gd").new()
var w:Callable;var writer:Callable;var selected="";var ticket=0
var info=Label.new();var result=Label.new();var qty=SpinBox.new();var ask=Button.new();var buy=Button.new()
func setup(p:Dictionary,source:String,proof,check_site:Callable,save:Callable):
	profile=p;w=check_site;writer=save;add_child(info)
	if not svc.guide.open(proof):info.text=svc.guide.why;var back_=Button.new();back_.text="离开";add_child(back_);back_.pressed.connect(func():back_requested.emit());return
	add_child(shelf);shelf.fallback_title="鱼商";shelf.setup(source,svc.guide.STOCK,svc.guide.items);shelf.item_picked.connect(select)
	add_child(result);result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=HBoxContainer.new();add_child(row);row.add_child(qty);qty.min_value=1;qty.step=1;qty.allow_greater=false;qty.allow_lesser=false;qty.value_changed.connect(func(_x):refresh())
	ask.text="核对数量和总价";buy.text="确认付款";row.add_child(ask);row.add_child(buy);ask.pressed.connect(preview);buy.pressed.connect(pay)
	var leave=Button.new();leave.text="离开";row.add_child(leave);leave.pressed.connect(func():back_requested.emit());select(svc.guide.STOCK[0])
func select(id:String):
	if not svc.guide.items.has(id):return
	selected=id;shelf.mark(id);qty.max_value=svc.stock_cap(id);qty.set_value_no_signal(1);refresh()
func refresh():
	ticket=0;svc.cancel();buy.hide();if selected=="":return
	var it=svc.guide.items[selected];var q=svc.estimate(profile,"2912",selected,int(qty.value))
	info.text="%s · 原货号 %s　原单价 %d 金币　每格最多 %d　｜　人物现有 %d 银"%[it.name,selected,it.price,it.stack,int(profile.gold)]
	ask.disabled=not q.ok;result.text=("×%d，本机合计 %d 银；当前背包 %d 份。"%[q.quantity,q.total,int(profile.inventory.get(selected,0))]) if q.ok else q.message
func preview():
	var q=svc.quote(profile,"2912",selected,w,int(qty.value));if not q.ok:result.text=q.message;return
	ticket=q.ticket;result.text=q.message;buy.show()
func pay():
	var q=svc.commit(profile,ticket,w,writer);refresh();result.text=q.message
func revoke():svc.cancel();ticket=0;w=Callable();writer=Callable()
