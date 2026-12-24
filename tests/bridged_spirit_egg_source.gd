extends SceneTree
const Packs=preload("res://game/egg_package.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
const Catalog=preload("res://game/egg_catalog.gd")
const Shop=preload("res://game/local_spirit_shop.gd")
var ok_count=0;var fails=[]
func _initialize():call_deferred("run")
func ck(y:bool,label:String)->bool:
	if y:ok_count+=1
	else:fails.append(label)
	return y
func finish():
	print("BRIDGED_EGG_MIXED_SOURCE ",JSON.stringify({"passed":ok_count,"failed":fails}));quit(0 if fails.is_empty() else 1)
func run():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var b=Birth.new()
	if not ck(b.open(path,"").ok and FileAccess.file_exists(seed),"expected real source and actual paid 50-immortal unopened pack slot"):finish();return
	var sha=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	if not ck(Shop.ledger(p).balance==48 and p.inventory.get(Packs.OFFICE)==1 and p.pets.size()==16,"actual earned wallet and initially unopened 30 officer eggs"):finish();return
	var m=Packs.source(path,b,true);var c=Catalog.new();c.configure(path,b)
	for e in Packs.DIRECT_BRIDGED:
		var body=c.held_body(Packs.EGGS[e].type)
		ck(m.direct_rows.has(e) and m.portrait(e)!=null and not body.is_empty() and body.avatar==m.facts[e].avatar,"exact original portrait and nine-file original body agree for "+e)
	for e in ["10200110","10401800"]:
		# Both routes supply the SAME original item. Simulate both orderings from
		# the genuinely paid original pack + earned money; never write the input.
		for direct_first in [true,false]:
			var current=p.duplicate(true);var direct={};var pack={}
			if direct_first:
				direct=m.purchase_direct(current,m.quote_direct(current,e));if not direct.ok:ck(false,"first direct purchase");continue
				current=direct.profile
				pack=m.opened(current,m.quote(current,Packs.OFFICE,e));if not pack.ok:ck(false,"subsequent pack");continue
				current=pack.profile
			else:
				pack=m.opened(current,m.quote(current,Packs.OFFICE,e));if not pack.ok:ck(false,"initial pack");continue
				current=pack.profile
				direct=m.purchase_direct(current,m.quote_direct(current,e));if not direct.ok:ck(false,"subsequent direct purchase");continue
				current=direct.profile
			current=JSON.parse_string(JSON.stringify(current))
			ck(current.inventory[e]==31 and current.gold==p.gold and current.pets==p.pets and Shop.ledger(current).balance==48-int(m.direct_rows[e].price) and not m.ledger(current).is_empty(),"mixed held 31 from 30 plus one original item, not free/rebilled "+e+str(direct_first))
			ck(Packs.payment_nonce(current,e)==p.local_immortal_office_pack_purchases.last.uid,"old pack salt preserved when identical paid stock coexists "+e+str(direct_first))
	ck(FileAccess.get_sha256(seed)==sha and not p.has(Packs.DIRECT_KEY),"input source slot untouched")
	finish()
