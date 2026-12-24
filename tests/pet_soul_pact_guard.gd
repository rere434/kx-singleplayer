extends SceneTree
const Pact=preload("res://game/pet_soul_pact.gd")
const Shop=preload("res://game/grocery_shop.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Fusion=preload("res://game/fusion_policy.gd")
var checks=0;var failed=[]
func ck(a:bool,s:String):checks+=1;if not a:failed.append(s);push_error(s)
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2:quit(2);return
	var root_=args[0];var p=JSON.parse_string(FileAccess.get_file_as_string(args[1])).profile;var original=p.duplicate(true);var sha=FileAccess.get_sha256(args[1])
	var sig=Pact.source_sig(root_);var birth=Birth.new();ck(birth.open(root_).ok and sig.length()==64 and Pact.source_sig("")=="","original two items/21 native restriction/UI strings + formal birth source")
	var shop=Shop.new();ck(shop.load_local(root_).ok and shop.items[Pact.SIGN].kind=="pet_pact" and shop.items[Pact.BOOK].kind=="pet_pact","two exact goods sold in original 16-slot registry")
	ck(shop.price(Pact.SIGN)==300000 and shop.price(Pact.BOOK)==300000 and shop.price("1001000")==9 and shop.quote(p,Pact.SIGN).code=="funds","original 300000 on two only; normal potion and real unequipped seed unchanged")
	var policy={"local_prices":{Pact.SIGN:10,Pact.BOOK:20}};ck(shop.load_local(root_,policy).ok and shop.price(Pact.SIGN)==10,"explicit isolated two item prices")
	var service=Pact.new();service.birth=birth;service.source=root_
	var k="hatched_7";var m="hatched_10";var uid=p.pets[k].birth6.uid;var person=p.pets.duplicate(true);var gold=int(p.gold)
	var w=func(_x):return {"ok":true}
	var fail=func(_x):return {"ok":false}
	ck(not service.quote(p,k,Pact.SIGN).ok,"unfunded user can't sign")
	var q=shop.quote(p,Pact.SIGN);ck(q.ok and not shop.commit(p,q.quote.token,fail).ok and p==original,"failed purchase write does not issue material")
	q=shop.quote(p,Pact.SIGN);ck(q.ok and shop.commit(p,q.quote.token,w).ok and p.gold==gold-10 and not shop.quote(p,Pact.SIGN).ok,"buy one, non-stack, charge 10 once")
	q=service.quote(p,k,Pact.SIGN);ck(q.ok and q.op=="sign" and q.uid==uid,"fingerprint exact real donor")
	ck(not service.commit(p,q.token,fail).ok and p.inventory[Pact.SIGN]==1,"failed sign leaves item and no binding")
	q=service.quote(p,k,Pact.SIGN);ck(q.ok and service.commit(p,q.token,w).ok and not p.inventory.has(Pact.SIGN) and not service.commit(p,q.token,w).ok,"one paid sign no replay")
	ck(p.pets==person and Fusion.donor_guard(p,k,p.pets[k]).get("code")=="blood_pact" and Pact.protection(p,p.pets[m])=="","bound donor rejected; same species sibling retains all stats/history")
	q=shop.quote(p,Pact.BOOK);ck(q.ok and shop.commit(p,q.quote.token,w).ok,"buy one release book")
	ck(not service.quote(p,m,Pact.BOOK).ok,"other same species cannot consume this one's book")
	q=service.quote(p,k,Pact.BOOK);ck(q.ok and service.commit(p,q.token,w).ok and not p.inventory.has(Pact.BOOK),"actually use one release book")
	var h=Pact.ledger(p);var due=int(h.states[uid].due);var t=int(h.last)
	ck(due==t+432000 and Pact.matured(p,due-1).is_empty() and Pact.matured(p,t-1).is_empty() and Pact.protection(p,p.pets[k])!="","real five-day deadline, rollback never unbinds early")
	var future=Pact.matured(p,due);ck(not future.is_empty() and Pact.protection(future,future.pets[k])=="" and Pact.matured(future,t).is_empty() and Pact.ledger(future).states[uid].state=="free","pure time boundary on private copy, irreversible observed expiry")
	q=shop.quote(p,Pact.SIGN);ck(q.ok and shop.commit(p,q.quote.token,w).ok,"repurchase a new original contract")
	q=service.quote(p,k,Pact.SIGN);ck(q.ok and q.op=="renew" and service.commit(p,q.token,w).ok and p.gold==gold-40,"second new contract consumed to cancel pending release")
	ck(Pact.ledger(p).states[uid].state=="bound" and Pact.matured(p,due).is_empty() and p.pets==person and p.wins==original.wins,"renew cancels deadline, no new stats or wins")
	var tamper=p.duplicate(true);tamper[Pact.KEY].events[0].uid=uid
	ck(Pact.ledger(tamper).is_empty() and Pact.protection(tamper,tamper.pets[k])!="","malformed ledger fails closed")
	ck(sha==FileAccess.get_sha256(args[1]),"did not write actual input slot; all store callbacks in-memory")
	print("PET_PACT_GUARD ",JSON.stringify({"checks":checks,"failed":failed,"original_price":300000,"days":5}));quit(0 if failed.is_empty() else 1)
