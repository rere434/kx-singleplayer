extends SceneTree
const R=preload("res://game/pet_relief.gd")
var n=0;var bad=[]
func ck(ok:bool,t:String):
	if ok:n+=1
	else:bad.append(t)
func _initialize():
	var base=JSON.parse_string(FileAccess.get_file_as_string(R.CFG))
	var r=R.new();r.origin="main";r.keys=["A","B","C"];r.auto_keys=["A","B"];r.policy=R.parse_policy(base,{})
	ck(r.policy.cost_mode=="historical_2009","default distinguished reviewed historical rule")
	for k in ["A","B"]:ck(r.turn_quote(k).group=="deputy" and not r.turn_quote(k).owner_turn_spent,"actual ranked deputy is free: "+k)
	ck(r.turn_quote("C").group=="first" and r.turn_quote("C").owner_turn_spent,"first echelon costs owner turn")
	ck(r.turn_quote("main").owner_turn_spent and r.turn_quote("main").evidence=="recall_local","original starter recall is explicitly local cost")
	ck(r.turn_quote("同名").is_empty() and r.turn_quote("").is_empty(),"unregistered/empty never admitted")
	r.policy=R.parse_policy(base,{"recall_consumes_turn":false});ck(not r.turn_quote("main").owner_turn_spent and r.turn_quote("C").owner_turn_spent and not r.turn_quote("A").owner_turn_spent,"separate uncertain recall override only")
	for x in [true,false]:
		r.policy=R.parse_policy(base,{"consume_owner_turn":x,"auto_on_ko":false})
		ck(r.policy.cost_mode=="uniform" and r.turn_quote("main").owner_turn_spent==x and r.turn_quote("A").owner_turn_spent==x and r.turn_quote("C").owner_turn_spent==x,"older explicit uniform replays old cost "+str(x))
	r.policy=R.parse_policy(base,{"consume_owner_turn":false,"cost_mode":"historical_2009"});ck(r.turn_quote("C").owner_turn_spent,"explicit newer mode wins conflicting fallback")
	for o in [{"cost_mode":"free"},{"recall_consumes_turn":"false"},{"consume_owner_turn":1},{"more":true},{"schema":"kx.pet-relief/2"},[]]:ck(R.parse_policy(base,o).is_empty(),"bad options do not silently fallback: "+str(o))
	r.policy={};ck(r.turn_quote("A").is_empty(),"invalid policy cannot quote")
	print("RELIEF_TURN_COST_RULES ",JSON.stringify({"passed":n,"failures":bad}));quit(0 if bad.is_empty() else 1)
