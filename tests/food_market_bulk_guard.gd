extends SceneTree
const Sell=preload("res://game/cooking_market_sale.gd")
const D=preload("res://app/persistence.gd")
var n=0;var e=[]
func ck(q,msg):
	n+=1;if not q:e.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=2:quit(3);return
	var s=Sell.new();var p=D.unpack_slot(D.read_json(a[1]).value).profile
	if not s.guide.open(a[0]) or int(p.get("gold",0))!=666:quit(3);return
	var old=s.ledger(p);var snap=p.duplicate(true)
	ck(not old.is_empty() and old.n==1 and not old.last.has("qty"),"previous 250-paid one-unit record remains valid with no migration")
	var q=s.estimate(p,"6977","4222010",2);ck(q.ok and q.price==250 and q.total==500 and q.max_units==2 and q.quantity==2,"affordable exact native base × two, no discount")
	for bad in [0,-1,3,100,1.5,"2"]:ck(not s.estimate(p,"6977","4222010",bad).ok,"invalid quantity refused without clamping "+str(bad))
	ck(not s.estimate(p,"6989","4240020",2).ok and int(s.guide.items["4240020"].stack)==0,"nonstacked flour bought one unit per transaction, never a stack of99")
	var near=p.duplicate(true);near.inventory["4222010"]=98;ck(s.estimate(near,"6977","4222010").max_units==1 and not s.estimate(near,"6977","4222010",2).ok,"single local capacity left; no partial checkout")
	near.inventory["4222010"]=99;ck(not s.estimate(near,"6977","4222010",1).ok,"already at local same-ID carry guard")
	ck(not s.quote(p,"6977","4222010",func():return false,2).ok,"no remote bulk purchase")
	var open=func():return true
	q=s.quote(p,"6977","4222010",open,2);ck(q.ok and q.message.contains("500") and q.message.contains("×2"),"shows quantity and exact order total before payment")
	var stale=q.ticket;s.cancel();ck(not s.commit(p,stale,open,func(_c):return {"ok":true}).ok,"cancelled batch never replayed")
	q=s.quote(p,"6977","4222010",open,2);ck(not s.commit(p,q.ticket,open,func(_c):return {"ok":false}).ok and p==snap,"failed atomic checkout delivers no wheat and changes no balance")
	var t=old.duplicate(true);t.last.qty=2;var badp=p.duplicate(true);badp[Sell.KEY]=t
	ck(s.ledger(badp).is_empty(),"adding a fake quantity to prior one-unit receipt fails")
	print("FOOD_MARKET_BULK_GUARD ",JSON.stringify({"tests":n,"errors":e,"seed_gold":p.gold,"seed_items":p.inventory["4222010"]}));quit(0 if e.is_empty() else 1)
