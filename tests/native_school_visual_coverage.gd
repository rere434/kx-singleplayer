extends SceneTree
## Read-only actual admitted ordinary school roots and grades; no fake profile.
const Book=preload("res://rules/rule_book.gd")
func _initialize():run.call_deferred()
func run():
	var src=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
	if src.is_empty():quit(2);return
	var b=Book.new();b.setup()
	var result=b.load_school_training(src)
	if not result.ok:printerr(result);quit(2);return
	var rows=[];var unique={}
	for school in range(1,7):
		var m=b.school_training if school==2 else b.combat_school_advanced.get(school)
		if m==null or not m.ready():printerr("school source failed ",school);quit(3);return
		for id in m.course_ids():
			var known=m.rank_row(id,1)
			if known.is_empty():continue
			if unique.has(id):printerr("duplicate actual school root ",id);quit(4);return
			unique[id]=true
			var ranks=[];var proofs=[]
			for tier in range(1,13):
				var row=m.rank_row(id,tier)
				if row.is_empty():break
				ranks.append(tier)
				var route=row.get("route_proof",{})
				if not route.is_empty():proofs.append({"rank":tier,"route":route})
			rows.append({"school":school,"id":id,"name":known.name,"passive":bool(known.get("passive",false)) or str(known.get("t",""))=="passive" or id=="500011","ranks":ranks,"route_proofs":proofs})
	print("ADMITTED_SCHOOL_VISUAL ",JSON.stringify({"roots":rows.size(),"rows":rows,"scope":"only actual local admitted ordinary-school rows and legal ranks, not all MagicType"}))
	quit(0)
