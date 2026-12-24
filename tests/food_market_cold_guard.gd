extends SceneTree
const Sell=preload("res://game/cooking_market_sale.gd")
const D=preload("res://app/persistence.gd")
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var p=D.unpack_slot(D.read_json(a[1]).value).profile;var svc=Sell.new();var e=[]
	if not svc.guide.open(a[0]):e.append("source")
	var l=svc.ledger(p);var r=l.get("last",{})
	if r.get("shop")!="6977" or r.get("physical")!="cb-fuzhou" or r.get("item")!="4222010" or r.get("domain")!="100101":e.append("original seller/item/town")
	if int(r.get("raw",0))!=250 or int(r.get("divisor",0))!=1 or int(r.get("price",0))!=250:e.append("native raw vs actual price")
	if int(r.get("before",0))!=916 or int(r.get("after",0))!=666 or p.get("gold")!=666:e.append("paid")
	if int(l.get("n",0))!=1 or int(l.get("paid",0))!=250 or l.get("by_stock",{}).get("6977/4222010",[]).size()!=2:e.append("counter")
	for id in ["4222010","4240040","4135103"]:
		if int(p.get("inventory",{}).get(id,0))!=1:e.append(id)
	print("FOOD_MARKET_COLD ",JSON.stringify({"checks":8,"errors":e,"wins":p.wins,"gold":p.gold}));quit(0 if e.is_empty() else 1)
