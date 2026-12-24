extends SceneTree
const C=preload("res://game/personal_depot_expansion.gd")
const D=preload("res://game/personal_item_depot.gd")
const T=preload("res://game/personal_depot_tabs.gd")
const W=preload("res://game/local_spirit_shop.gd")
const P=preload("res://app/persistence.gd")
var checks=0;var errors=[]
func ck(v,k):
	checks+=1;if not v:errors.append(k);printerr(k)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var p=P.unpack_slot(P.read_json(a[0]).value).profile;var history=C.history(p);var w=W.ledger(p)
	ck(C.cap(p)==90 and C.policy().get("mode")=="reference_only" and C.policy().get("fee_1")==0,"all five paid tiers survive production defaults; no free opening for new customers")
	ck(history.get("orders",[]).size()==5 and int(w.get("spent",0))==164 and int(w.get("balance",-1))==36 and int(w.get("earned",0))==200,"five earned-only receipts, 67 paid, actual wallet consistent")
	ck(D.state(p).slots.get("90",{}).get("mark",{}).get("uid")==1 and p.inventory.get("110010")==2 and p.wins==3,"held item #1 genuinely housed in last unlocked slot")
	var original=p.duplicate(true);var z=p.duplicate(true);z.erase(C.KEY);ck(C.cap(z)==0,"detect missing orders after latest expansion")
	z=p.duplicate(true);z[C.WALLET].owner="wrong";ck(C.cap(z)==0,"different wallet owner quarantined")
	z=p.duplicate(true);z[C.KEY].orders[1].uid=z[C.KEY].orders[0].uid;ck(C.cap(z)==0,"duplicate paid stamp does not unlock")
	z=p.duplicate(true);z[C.KEY].orders.reverse();ck(C.cap(z)==0,"out of order stages do not unlock")
	z=p.duplicate(true);z[C.KEY].orders.append(z[C.KEY].orders[4]);ck(C.cap(z)==0,"sixth stage fails")
	ck(C.admitted(p,{"admission_limit":3})==3 and C.admitted(p,{"admission_limit":40})==90,"local new-admission throttle does not change paid capacity")
	# Pure boundary check: same capacity law across regular, food, herb. No sample rows are committed.
	z=p.duplicate(true);z[T.F]=T.foods(z);z[T.F].slots["90"]={"id":"4240020","n":1}
	ck(not T.foods(z).is_empty() and T.draw(z,{"4240020":1}) and T.foods(z).slots.is_empty(),"cooking can consume already held stock beyond forty")
	z[T.H]=T.herbs(z);z[T.H].slots["90"]={"id":"4135103","n":1};ck(not T.herbs(z).is_empty(),"herb ledger shares paid upper boundary")
	z[T.H].slots["91"]={"id":"4135103","n":1};ck(T.herbs(z).is_empty() and p==original,"nothing may own slot91 or alter real file while testing")
	print("DEPOT_CAP_COLD ",JSON.stringify({"checks":checks,"errors":errors,"cap":C.cap(p),"balance":w.get("balance")}));quit(0 if errors.is_empty() else 1)
