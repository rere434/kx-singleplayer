extends SceneTree
## Actual source cave/targets and engine defeats. No claim of original desert acceptance.
const Q=preload("res://quests/multi_hunt/quest.gd")
const Book=preload("res://rules/rule_book.gd")
const Progress=preload("res://game/progression.gd")
var passed=0
var failed=[]
var evidence=[]
func ck(v:bool,m:String)->bool:
	if v:passed+=1
	else:failed.append(m);printerr("MULTI_HUNT_FAIL ",m)
	return v
func done():print("MULTI_HUNT_GUARD ",JSON.stringify({"passed":passed,"failed":failed,"evidence":evidence}));quit(0 if failed.is_empty() else 1)
func _initialize():run.call_deferred()
func run():
	var path="";var extra=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):path=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--supplement="):extra=arg.trim_prefix("--supplement=")
	if not ck(path.is_absolute_path(),"explicit original root"):done();return
	var book=Book.new();book.setup();var p=Progress.new().setup(book).new_profile()
	# Authored isolated test character only; no claimed real quest acceptance.
	p.created_role={"version":1,"leader":0,"school_id":4,"name":"MultiFixture","avatar":"player_0001","starter_type":"402500","opening_mode":"adventure"}
	var before=p.duplicate(true)
	var q=Q.new()
	for id in ["3558","3559"]:
		var ready=q.load_local(path,extra,id,{"10089":"5topure05-01"},100)
		var s=q.src.readiness()
		if not ck(not ready and s.targets_ready and not s.entry_ready and s.entry_issues.any(func(x):return str(x).contains("newdesert.dmap")),"real source targets independent of missing desert "+id+": "+str(s)):done();return
		ck(q.src.terrains["5topure05-01"].summary.floor_refs==240 and q.src.data.target==Vector2i(51,61),"actual complete cave ground and original target "+id)
		ck(q.status(p).ok and q.status(p).blocked!="" and not p.has(Q.KEY),"real quest remains locked with absent original giver")
		var expected=["23847","23848"] if id=="3558" else ["23849"]
		ck(q.src.targets.map(func(t):return t.template)==expected and q.src.targets.all(func(t):return t.needed==20),"exact independent original templates / 20 each")
		var r=q._blank();var detail=[]
		for d in q.src.targets:
			# Even a genuine win in this isolated source test cannot grant live
			# quest progress. Only the source-bound reduction is under test.
			var b=q.build_battle(book,p,d,8712+detail.size())
			if not ck(b.ok,"actual target battle builder "+str(d.template)):done();return
			for n in 300:
				if b.sim.result!="":break
				b.sim.auto_step()
			if not ck(b.sim.result=="win" and b.sim.eligible_defeats(d)==2,"actual two defeats for original template "+str(d.template)):done();return
			var target=r.duplicate(true);target.counts[d.template]=19
			var cap=q.credit(target,d,b.sim,b.ticket)
			ck(not cap.is_empty() and cap.counts[d.template]==20 and cap.receipts[b.ticket].count==1,"individual count stops at 20, no overflow")
			var changed=q.credit(r,d,b.sim,b.ticket)
			if not ck(not changed.is_empty() and changed.counts[d.template]==2 and q.credit(changed,d,b.sim,b.ticket).is_empty(),"real event count and duplicate ticket refuse"):done();return
			for other in q.src.targets:
				if other.template!=d.template:ck(q.credit(r,other,b.sim,b.ticket).is_empty(),"different actual target cannot borrow defeat events")
			r=changed
			detail.append({"template":d.template,"enemy":d.enemy,"original_species":d.species,"look":d.look,"presentation":d.presentation,"actual_defeats":b.sim.eligible_defeats(d)})
		var w={"source":path,"supplement_root":extra,"external":true,"tour":false,"steps_left":0,"engaged":false,"map":"5topure05-01","known_travel_domain":"10089","poi_domain":"10089","poi_npc_id":"","poi_cell":[51,61],"cell":[51,61]}
		ck(not q.begin(book,p,w,999).ok and p==before,"source-only combat probe cannot open live task or alter profile")
		# Author-only ledger transaction fixture: no actual character task
		# accepted or saved; a copied active ledger remains gated by missing map.
		var copy=p.duplicate(true);var author=r.duplicate(true);author.accepted=true
		ck(not q._store(copy,author,0,func(_c):return {"ok":false}).ok and copy==p,"failed isolated ledger writer cannot add its UID/counts")
		ck(q._store(copy,author,0,func(_c):return {"ok":true}).ok and q._state(copy).counts==r.counts and copy[Q.KEY][id].owner_uid==copy.native_handoff_owner_uid_v1.uid and q.status(copy).blocked!="","coherent author ledger remains blocked, identity and source counts conserved")
		evidence.append({"task":id,"entry_ready":s.entry_ready,"targets_ready":s.targets_ready,"actual_target_defeats":detail,"authored_counter_preview":r.counts,"live_receipt":false})
	done()
