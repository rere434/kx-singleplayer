extends SceneTree
const Look=preload("res://game/weapon_look_link.gd")
func _initialize():
	var passed=0
	var row=func(text):return Look.look_up(Look.index(text),"420000",3)
	var cases=[["","no_override"],[";420000.3=420000","no_override"],["420000.1=420000","no_override"],["420000.3=../123","ambiguous"],["420000.3=４２００００","ambiguous"],["420000.3=420000\n420000.3=420010","ambiguous"],["420000.3=xxxxxx\n420000.3=420000","ambiguous"],["420000.3=420000\n420000.3=420000","ambiguous"],["420000.3=420000==","ambiguous"],["420000.3=420010","explicit"]]
	for c in cases:
		if row.call(c[0]).code!=c[1]:printerr(c);quit(1);return
		passed+=1
	if row.call("420000.3 = 420010").id!="420010" or Look.section_value("[0]\n1=3\n[0]\n1=3","[0]","1","3") or not Look.section_value("[0]\n1=3","[0]","1","3"):quit(1);return
	print("WEAPON_LOOK_LINK ",passed+3," passed");quit()
