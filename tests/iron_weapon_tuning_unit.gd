extends SceneTree
const P=preload("res://game/iron_weapon_policy.gd")
var failed=[]
var passed=0
func test(v,label):
	if v:passed+=1
	else:failed.append(label)
func _initialize():
	var defs=P.parsed(FileAccess.get_file_as_string(P.BASE),true)
	test(defs.ok and defs.value=={"initial_sword_skill":1,"apply_order":"percent_then_flat","rounding":"nearest"},"complete project defaults")
	test(P.parsed("{}",false).ok and not P.parsed("{}",true).ok,"base and optional patch have different requirements")
	for bad in ['{"initial_sword_skill":1.0}','{"initial_sword_skill":-1}','{"initial_sword_skill":2}','{"initial_sword_skill":null}','{"initial_sword_skill":true}','{"initial_sword_skill":"1"}','{"initial_sword_skill":1e0}','{"rounding":"auto"}','{"apply_order":"nearest"}','{"rounding":"floor","rounding":"ceil"}','{"apply_order":"percent_then_flat",}','{"model":"420010"}','{"uID":"420010"}','{"price":5}','{"required_skill":0}','{"flat":99}','{"pct":95}','{"verified":true}','{"local_rules":{"pct":80}}','{"source":"path"}','[]','1','{']:test(not P.parsed(bad,false).ok,bad)
	# All orders/roundings, values that do and do not change, and a .5 boundary.
	for row in [[218,"percent_then_flat","nearest",228],[218,"percent_then_flat","floor",228],[218,"percent_then_flat","ceil",229],[219,"flat_then_percent","nearest",230],[219,"flat_then_percent","floor",229],[219,"flat_then_percent","ceil",230],[225,"percent_then_flat","nearest",236],[225,"percent_then_flat","floor",235],[225,"percent_then_flat","ceil",236],[200,"percent_then_flat","ceil",210]]:
		test(P.attack(row[0],2,6,{"apply_order":row[1],"rounding":row[2]})==row[3],JSON.stringify(row))
	print("IRON_TUNING_UNIT ",JSON.stringify({"passed":passed,"failed":failed}));quit(0 if failed.is_empty() else 1)
