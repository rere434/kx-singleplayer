extends VBoxContainer
signal back_requested
const Packs=preload("res://game/egg_package.gd")
const Trade=preload("res://game/city_egg_trade.gd")
const C=preload("res://game/city_egg_source.gd")
var profile:Dictionary
var model
var shelf=preload("res://app/food_market_shelf.gd").new()
var note=Label.new();var price=Label.new();var pay=Button.new();var inspect=Button.new()
var w:Callable;var save_to:Callable;var selected="";var q={}
func setup(p:Dictionary,source:String,births,witness:Callable,writer:Callable):
	profile=p;w=witness;save_to=writer;model=Packs.source(source,births,true)
	var intro=Label.new();intro.text="商半仙·王老五　｜　金币购买幻兽";add_child(intro);add_child(shelf);shelf.fallback_title="金币购买幻兽"
	var items={"2014662":{"name":"火驹战将蛋宠礼包","price":250000}}
	for id in C.ROUTES:items[id]={"name":C.ROUTES[id][2]+"蛋宠礼包","price":50000}
	shelf.setup(source,C.STOCK,items);shelf.item_picked.connect(pick)
	add_child(price);add_child(note);note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=HBoxContainer.new();add_child(row);for b in [inspect,pay]:row.add_child(b)
	inspect.text="核对费用";pay.text="确认购买一包";inspect.pressed.connect(check);pay.pressed.connect(confirm)
	var leave=Button.new();leave.text="离开商店";row.add_child(leave);leave.pressed.connect(func():back_requested.emit());pick("")
func pick(id:String):
	selected=id;q={};pay.hide();inspect.show();inspect.disabled=not model.city_rows.has(id)
	var c=Trade.rules();price.text="当前银两：%d　｜　原普通价50000；%s"%[int(profile.get("gold",0)),"本机1:%d折算，每包扣%d银。"%[c.price_divisor,Trade.cost(c.price_divisor)] if not c.is_empty() and c.enabled else "本机购蛋未启用。"]
	note.text="先点一件礼包；只当面报价，离开后不可购买。" if id=="" else ("原货位确有该物；原包装到物种的唯一外键未核实，不出售。" if not model.city_rows.has(id) else model.city_rows[id].name+"：原包对应唯一原蛋。缺原身体时孵化为储备，不能冒用其他身体出征。")
func check():
	var v=Trade.quote(model,profile,selected,w);if not v.ok:note.text=v.message;return
	q=v;pay.show();inspect.hide();note.text=v.message
func confirm():
	if q.is_empty() or not save_to.is_valid():return
	var v=Trade.paid(model,profile,q,w);if not v.ok:pick(selected);note.text=v.message;return
	var done=save_to.call(v.profile.duplicate(true))
	if not done is Dictionary or done.get("ok")!=true:note.text="保存失败；未扣钱、未发礼包，可原地重试。";return
	profile.clear();profile.merge(v.profile,true);pick(selected);note.text=v.message
func revoke():q={};w=Callable();save_to=Callable()
