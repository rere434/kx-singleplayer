extends SceneTree
const W=preload("res://game/second_weapon_slot.gd")
const X=preload("res://game/weapon_exchange.gd")
var n=0;var errors=[]
func ok(yes:bool,name_:String):
	if yes:n+=1
	else:errors.append(name_)
func _initialize():
	var base={"schema":"kx.weapon-exchange/1","enabled":true,"cost":"consume_turn"}
	ok(X.key("[TRADE]\nKey=ALT,X\n[CHG_WEAPON]\nKey=ALT,X")=="ALT,X","correct in-combat section, not trade")
	ok(X.key("[TRADE]\nKey=ALT,X")=="" and X.key("[CHG_WEAPON]\nKey=ALT,X\n[CHG_WEAPON]\nKey=ALT,X")=="","absent and duplicate section fail")
	ok(X.parse(base,{}).cost=="consume_turn" and X.parse(base,{"cost":"free_once_per_round"}).cost=="free_once_per_round","separate local costs")
	ok(X.parse(base,{"enabled":1}).is_empty() and X.parse(base,{"extra":2}).is_empty() and X.parse(base,{"cost":"0"}).is_empty(),"bad rules don't silently revert")
	ok(W.good_id("431010") and W.good_id("440000") and W.good_id("431121") and W.good_id("431254") and not W.good_id("431255") and not W.good_id("564003") and not W.good_id(431000),"original candidate classes and bounds only, not a grant or actual ownership")
	var p={W.KEY:{"item":"440000"}}
	ok(W.held(p,"440000") and not W.held(p,"431010"),"chosen vs other lawful reference")
	ok(W.held({W.KEY:42},"440000") and not W.held({W.KEY:42},"163000") and not W.held({},"440000"),"malformed fail-closed only for weapons")
	var r={"schema":1,"owner":["a","3","1","uid"],"item":"440000","uid":3,"proof":"school_receipt"};var json=JSON.parse_string(JSON.stringify(r))
	ok(W.same(r,json) and not W.same(r,{"schema":1,"owner":r.owner,"item":r.item,"uid":4,"proof":r.proof}),"normalised valid cold UID but not another item")
	ok(not W.valid(p) and W.valid({}),"invalid proof not accepted, old slot absent untouched")
	ok(preload("res://game/personal_item_depot.gd").is_worn(p,"440000"),"store guarded")
	ok(preload("res://game/ordinary_resale.gd").wearing_slots_issue(p,"440000")!="" and preload("res://game/addition_donor.gd").worn(p,"440000"),"ordinary sale and forge donor guarded")
	ok(W.A.move_issue(p,"440000","440010")!="" and W.A.move_issue(p,"431000","440000")!="","transfer blocks consumption and merging into registered type")
	ok(not preload("res://game/crystal_refinery.gd").new().preview(p,"440000").ok,"no consumption by refining")
	ok(X.wear_hand({"singleplayer_right_hand":"431010"},{"weapon_exchange":{"serial":3}})=="431010","synthetic receipt without reserve can't redirect wear")
	print("SECOND_WEAPON_RULES ",JSON.stringify({"passed":n,"failed":errors}));quit(0 if errors.is_empty() else 1)
