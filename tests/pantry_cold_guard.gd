extends SceneTree
## Read-only cold check of an earned pantry/cooking chain; no user resources or save copied to repository.
const T=preload("res://game/personal_depot_tabs.gd")
const Cook=preload("res://game/cooking.gd")
const Disk=preload("res://app/persistence.gd")
const F="4240020"
var n=0
var bad=[]
func ck(v,msg):
	n+=1
	if not v:bad.append(msg);printerr("FAIL ",msg)
func _initialize():
	var a=OS.get_cmdline_user_args();if a.size()!=1:quit(3);return
	var p=Disk.unpack_slot(Disk.read_json(a[0]).value).get("profile",{})
	var l=Cook.new().ledger(p);var shelf=T.foods(p)
	ck(p.get("wins")==13 and p.get("gold")==916 and not p.inventory.has(F) and p.inventory.get("4240040")==1,"paid noodle and balance")
	ck(shelf.get("rev")==2 and shelf.get("slots")=={} and T.herbs(p).get("rev")==2 and p.inventory.get("4135103")==1,"independent ledgers after actual cooking")
	ck(l.get("learned",{}).has("1001") and l.get("learned",{}).has("1002") and l.get("job")=={} and l.get("plates")==[],"recipes learnt, both settled, no expiring dish")
	var copy=p.duplicate(true);var stock=T.foods(copy);stock.slots={"10":{"id":F,"n":1},"2":{"id":F,"n":1},"40":{"id":"4222010","n":99}}
	ck(T.draw(copy,{F:1}) and T.foods(copy).slots.has("10") and not T.foods(copy).slots.has("2"),"consume earliest numeric slot, not lexical or insertion order")
	var old=copy.duplicate(true)
	ck(not T.draw(copy,{F:1,"4222010":100}) and copy==old,"insufficient second ingredient never partially consumes first")
	ck(not T.draw(copy,{"4135103":1}) and copy==old,"herb cannot be drawn as a cooking ingredient")
	ck(T.draw(copy,{F:1,"4222010":98}) and T.foods(copy).slots.size()==1 and int(T.foods(copy).slots["40"].n)==1 and T.foods(p).slots.is_empty(),"exact multistack draw with original untouched")
	print("PANTRY_COLD ",JSON.stringify({"checks":n,"errors":bad,"gold":p.get("gold"),"wins":p.get("wins")}));quit(0 if bad.is_empty() else 1)
