extends SceneTree
const B=preload("res://rules/rule_book.gd")
const Model=preload("res://game/original_vital_ranks.gd")
const Layer=preload("res://game/school_vital_layers.gd")
const GP=preload("res://game/god_power.gd")
var good=0
var failures=[]
func ck(v,s):
	if v:good+=1
	else:failures.append(s);printerr("ORIGINAL_VITAL_FAIL ",s)
func _initialize():call_deferred("run")
func run():
	var src="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var book=B.new();book.setup();book.load_school_training(src)
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json"))) if cache!="" else {}
	var pl=book.school_training;var sr=book.combat_school_advanced[3]
	for id in Model.ALL:
		var model=pl if id==Model.SPRING else sr;var lens=Model.ALL.find(id)
		ck(model.vital_ranks.limit.get(id)==12,"12 continuous original rows "+id+" "+str(model.vital_ranks.gap))
		for i in 12:
			var row=model.rank_row(id,i+1)
			if row.is_empty():ck(false,"no "+id+" "+str(i+1));continue
			ck(row.cost==Model.MP[lens][i] and row.gp_cost==(500 if lens==0 or (lens==1 and i==0) else 0) and row.level==Model.LV[lens][i] and row.source_needgod==(1 if lens==0 else 0) and row.source_contribution==(180 if lens==0 and i==0 else 0),"exact price/level/gp "+id+" "+str(i+1))
			ck(row.turns==(3 if lens==0 else Model.CAP[i]) and row.percent==(Model.PC[0][i] if lens==0 else -Model.PC[1][i]),"exact turns, percentage "+id+" "+str(i+1))
			ck(row.route_proof.groups.is_empty() if lens==0 else not row.route_proof.groups.is_empty(),"real zero or explicit effects "+id+" "+str(i+1))
			if fx.get("routes",{}).has(id+":"+str(i+1)):ck(Model.exact_route(row.route_proof,fx.routes[id+":"+str(i+1)]),"matches external actual cache "+id+" "+str(i+1))
		ck(model.rank_row(id,13).is_empty(),"no XIII "+id)
	var u={"hp":250,"mp":175,"max_hp":1000,"max_mp":500}
	var set_=Layer.set_status(u,Model.SPRING,3,23,true)
	ck(set_.get("ok")==true and u.max_hp==1230 and u.max_mp==615 and u.hp==250 and u.mp==175,"dual cap no heal, no mana")
	Layer.set_status(u,Model.SPRING,3,23,true);Layer.set_status(u,"300000",2,-25,true)
	ck(u.max_hp==980 and u.max_mp==615,"concurrent independent HP curse and both cap refraction")
	Layer.age(u);Layer.age(u);ck(u.max_hp==1230 and u.max_mp==615 and Layer.states(u).get(Model.SPRING,{}).get("turns")==1,"expiry restores previous cap with separate timing")
	Layer.age(u);ck(u=={"hp":250,"mp":175,"max_hp":1000,"max_mp":500},"no residual temporary balance")
	var v={"hp":50,"mp":20,"max_hp":1250,"max_mp":700,"vital_draughts":{"max_hp":{"amount":250},"max_mp":{"amount":200}}}
	Layer.set_status(v,Model.SPRING,3,10,true);ck(v.max_hp==1350 and v.max_mp==750,"absolute medicine excluded")
	var ident={"rank":9,"source_body":"original-source","target_body":"original-target"}
	Layer.set_status(v,"300001",3,-20,true,ident)
	var before=Layer.states(v)["300001"].duplicate(true)
	var other=ident.duplicate();other.rank=12
	ck(before.rank==9 and before.source_body=="original-source" and before.target_body=="original-target" and Layer.set_status(v,"300001",5,-25,false,other).state==before,"real source tier/body remains when same-state refresh is disabled")
	Layer.set_status(v,"300001",5,-25,true,other)
	ck(Layer.states(v)["300001"].rank==12 and Layer.states(v)["300001"].turns==5,"accepted refresh uses exact applied tier and duration")
	var z=v.duplicate(true);z.max_mp=0;var snapshot=z.duplicate(true)
	ck(Layer.set_status(z,Model.SPRING,3,23,true).is_empty() and z==snapshot,"invalid mana cannot commit half of combined status")
	ck(GP.reconcile({"600006":1,"200115":1,"300000":1},1300,3) and not GP.reconcile({"600006":1,"200115":1},600,3) and not GP.reconcile({"bogus":1},500,1) and not GP.reconcile({"200115":2},1000,1),"per ID mixed spend pure receipt validation")
	var h=OS.get_environment("HOME").get_file()
	if h.begins_with("kx-m54-vital-guard-"):
		var f=FileAccess.open(Model.OVER,FileAccess.WRITE);f.store_string('{"spring_first_mp":"historical_guide","spring_percent_mode":"historical_guide"}');f.close()
		var compare=B.new();compare.setup();compare.load_school_training(src)
		var first=compare.school_training.rank_row(Model.SPRING,1);var last=compare.school_training.rank_row(Model.SPRING,12)
		ck(first.cost==140 and first.source_mp==72 and last.percent==25 and last.source_percent==23 and first.gp_cost==500 and last.gp_cost==500,"historical spell MP and percent separately optional; preserved original row identity")
	print("ORIGINAL_VITAL_RANKS_GUARD ",JSON.stringify({"passed":good,"failures":failures}));quit(0 if failures.is_empty() else 1)
