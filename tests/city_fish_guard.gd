extends SceneTree
const H=preload("res://world/merchant_host.gd")
const U=preload("res://app/city_fish_counter.gd")
const Proof=preload("res://world/shop_proof.gd")
const Fish=preload("res://game/city_fish_sale.gd")
const Store=preload("res://app/persistence.gd")
const Rack=preload("res://game/city_fish_source.gd")
var n=0;var errs=[]
func ck(q,msg):
	n+=1;if not q:errs.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var pr=Proof.new();pr.load_facts(a[0]);var s=pr.records.get("2912",{});var t=Fish.new()
	ck(s.get("cell")==[327,304] and s.get("domain")=="1000" and s.get("shop")=="Shop33" and s.get("quest")=="3728" and s.get("ground_basis")=="quest_endpoints_only" and not s.has("map_pin"),"both original endpoints, no fabricated map marker or navigation")
	ck(pr.current(true,"fish_goods") and t.guide.open(pr),"five genuine source joins including unique item rows")
	var bad="[Quest_ID:3728]\nBeginNpcID=[one]\nFinishNpcID=[other]\n"
	var one=pr._quest_rows(bad.to_utf8_buffer());ck(one.size()==2 and one[0].id=="fish_begin" and one[1].id=="fish_finish","both endpoints in a single original quest")
	ck(pr._quest_rows((bad+bad).to_utf8_buffer()).is_empty(),"repeated quest ID cannot bind any endpoints")
	ck(t.guide.items.keys().size()==3 and t.guide.sellers.get("2912",{}).get("stock")==Rack.STOCK,"strict original shop ordering and exact IDs")
	if t.guide.items.size()!=3:done();return
	var p=Store.unpack_slot(Store.read_json(a[1]).value).profile;var was=p.duplicate(true)
	for i in Rack.STOCK.size():
		var id=Rack.STOCK[i];var item=t.guide.items[id]
		ck(item.name==Rack.EXPECTED[id][0] and item.price==[10000,130000,10000][i] and t.stock_cap(id)==[10,5,5][i],"source name, native silver and stack "+id)
	ck(t.sale_policy().get("price_divisor")==1 and int(p.gold)==223 and not t.estimate(p,"2912",Rack.STOCK[0]).ok,"real earned 223 cannot buy under 1:1 original 10000")
	ck(not t.estimate(p,"2912","4222010").ok and not t.estimate(p,"6977","2020164").ok,"no food merchant/food item bleed")
	ck(not t.quote(p,"2912","2020164",func():return false).ok and t.account_key()!=t.KEY,"no offsite quote; not a cooking merchant receipt")
	ck(not t.ledger(p).is_empty() and p==was,"old genuine profile unmodified")
	done()
func done():print("FISH_SOURCE_GUARD ",JSON.stringify({"checks":n,"errors":errs}));quit(0 if errs.is_empty() else 1)
