extends SceneTree
const P=preload("res://game/egg_package.gd")
const Trade=preload("res://game/city_egg_trade.gd")
const B=preload("res://game/pet_birth_stats.gd")
const D=preload("res://app/persistence.gd")
const H=preload("res://game/egg_hatch.gd")
var n=0;var errs=[]
func ck(ok,msg):
	n+=1;if not ok:errs.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args()
	if a.size()!=1 or not OS.get_environment("HOME").get_file().begins_with("kx-city-eggs-"):quit(3);return
	var slot="user://slot-01.json";var old=FileAccess.get_sha256(slot)
	var d=D.unpack_slot(D.read_json(slot).value);var p=d.profile;var b=B.new();if not b.open(a[0],"").ok:quit(3);return
	ck(H.valid_save(p) and p.wins==28 and p.gold==223 and int(d.world.cell[0])==258 and int(d.world.cell[1])==232 and d.world.logical_arrival=="1000","cold original on-site coordinate/account with typed JSON");
	var m=P.source(a[0],b,true);var l=Trade.ledger(p,m.city_rows);var z=m.ledger(p);var idx=preload("res://game/egg_catalog.gd").new();idx.configure(a[0],b)
	ck(l.data.spent==500 and l.data.receipts.size()==2 and z.receipts.size()==2 and z.serial==2 and not p.has(P.DIRECT_KEY),"paid ordinary coin ledger separate from free/paid spirit transactions")
	for i in 2:
		var r=l.data.receipts[i];var pet=p.pets["hatched_"+str(i+1)];var cr=pet.birth6.acquired;var f=m.city_rows[r.box];var offer=P.City.ROUTES[r.box]
		ck(f.name==offer[2]+"蛋宠礼包" and pet.name==offer[2] and pet.type_id==offer[0] and pet.avatar=="monster_"+offer[3] and r.divisor==200 and r.price==250 and m.portrait(f.egg)!=null,"source original name, face, type, body ref, actual test price: "+r.box)
		ck(cr.city_coin_receipt==r.uid and Trade.hatch_witness(p,f.egg,i+1)==r.uid and m.receipt_valid(p,{"id":"hatched_"+str(i+1),"fingerprint":cr.egg_binding,"pet":pet}) and b.inspect(pet).ok,"unique parent purchase to validated physical birth "+r.box)
		ck(not pet.deployed and pet.total_stars==0 and idx.combat_pet(pet).is_empty() and int(p.inventory.get(r.box,0))==0 and int(p.inventory.get(f.egg,0))==0,"no second pet/item or substitute combat body "+r.box)
		var copy=pet.duplicate(true);copy.birth6.acquired.city_coin_receipt=l.data.receipts[1-i].uid
		ck(not m.receipt_valid(p,{"id":"hatched_"+str(i+1),"fingerprint":cr.egg_binding,"pet":copy}),"cross-swapping two purchases rejected "+r.box)
	var malformed=p.duplicate(true);malformed[Trade.KEY].receipts[0].after=0
	ck(m.ledger(malformed).is_empty() and FileAccess.get_sha256(slot)==old,"reject inconsistent gold arithmetic; native save unchanged")
	print("CITY_EGG_PAID_COLD ",JSON.stringify({"passed":n-errs.size(),"errors":errs,"gold":p.gold,"writes":0}));quit(0 if errs.is_empty() else 1)
