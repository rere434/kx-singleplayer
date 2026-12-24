extends SceneTree
## Read actual completed mixed stone/egg/forge reward receipt, no replay of earned operations.
const S=preload("res://game/pet_expedition.gd")
const P=preload("res://game/pet_paradise.gd")
const E=preload("res://game/egg_package.gd")
const W=preload("res://game/local_spirit_shop.gd")
const L=preload("res://game/pet_stone_ledger.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	if ok:passed+=1
	else:errors.append(label)
func run():
	var a={}
	for v in OS.get_cmdline_user_args():
		if v.begins_with("--") and v.contains("="):a[v.get_slice("=",0)]=v.substr(v.find("=")+1)
	for k in ["--source","--slot"]:
		if not a.has(k):quit(2);return
	var f=a["--slot"];var sha=FileAccess.get_sha256(f);var z=JSON.parse_string(FileAccess.get_file_as_string(f))
	if not z is Dictionary or not z.get("profile") is Dictionary:quit(2);return
	var p=z.profile;var hub=P.new()
	if not hub.prepare(a["--source"]) or not hub.can_open(p,"3").ok or not hub.can_open(p,"5").ok:quit(2);return
	var s=hub.secret_source;var stone=hub.stone_source;var forge=hub.forge_source
	var d=s.ledger(p)
	ck(not d.is_empty() and d.coins==29 and d.spent==10 and d.stones.get("0")==2 and d.stones.get("1")==1,"actual original mixed reward balance")
	ck(d.stone_history.received.get("0")==6 and d.stone_history.received.get("1")==1 and d.stone_history.used.get("0")==4,"actual grade-specific conservation")
	ck(d.parcel_history.opened.get("2014856")==1 and d.parcel_history.opened.get("2014870")==1 and not d.parcels.has("2014856"),"exact independent crystal and egg parcel counts")
	var m=E.source(a["--source"],s.camp.births,true)
	ck(not m.ledger(p).is_empty() and m.secret_supply(p,p[E.KEY].receipts).count==1 and p.inventory.get(E.SECRET_EGG)==1,"actual independent held crocodile not counted as stone")
	var q=stone.ledger(p);var g=forge.ledger(p)
	ck(not q.is_empty() and not g.is_empty() and g.held.size()==1 and g.held[0].item=="620031","actual new stone receipts and old unique forge held")
	ck(p.gold==15863 and W.ledger(p).balance==70,"actual other resource unchanged")
	var r=p[L.KEY].receipts
	ck(r.size()==2 and r[0].kind=="refine" and r[0].parcel=="2014856" and r[1].kind=="merge" and r[1].qty==4 and r[1].made==1,"one actual refine and one actual merge")
	var bad=p.duplicate(true);bad[L.KEY].receipts[0].grade=2
	ck(s.ledger(bad).is_empty() and m.ledger(bad).is_empty(),"tampered actual crystal grade rejected by both consumers")
	ck(FileAccess.get_sha256(f)==sha,"strictly read-only actual file")
	print("PET_STONE_ACTUAL_READBACK ",JSON.stringify({"passed":passed,"errors":errors}))
	quit(0 if errors.is_empty() else 1)
