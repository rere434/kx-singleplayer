extends "res://tests/martial_school.gd"
const R=preload("res://game/martial_ranks.gd")
func finish():print("MARTIAL_RANK_LOGIC ",JSON.stringify({"passed":n,"failed":errors,"evidence":evidence}));quit(0 if errors.is_empty() else 1)
func go():
	var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-martial-rank-") and not cache.is_empty(),"isolated slot, named original materials"):finish();return
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	if not ck(fx is Dictionary and fx.get("routes") is Dictionary,"actual cache"):finish();return
	var book=B.new();book.setup();if not ck(book.load_school_training(src).ok,"local original tables"):finish();return
	losses(book.combat_school_advanced[1]);var role=Birth.new();role.load_local(src);var growth=Growth.new().setup(book)
	for sid in [1,6]:
		var m=book.combat_school_advanced[sid];var ids=m.BASE_COURSES[sid];var p=role.candidate(growth,sid,1,"验阶").profile;p.gold=100000;p.level=180
		var alternative=role.candidate(growth,2,1,"他派").profile;alternative.gold=100000;alternative.level=180
		if not ck(m.rank_catalog.limit.get(ids[0],0)==12 and m.rank_catalog.limit.get(ids[1],0)==12,"both original independent grade chains "+str(sid)):finish();return
		ck(not m.quote(p,ids[1]).ok and not m.quote(alternative,ids[0]).ok,"secondary prerequisite/opposite sect")
		for id in ids:
			var q=m.quote(p,id);if not ck(q.ok and m.commit(p,q.token,write).ok,"base receipt "+id):finish();return
		for rk in range(2,13):
			for id in ids:
				var row=m.rank_row(id,rk);var fee=m.rank_catalog.fee(id,rk);var prev=int(p.gold);var low=p.duplicate(true);low.level=row.level-1
				ck(not m.check(low,id).ok,"exact required level "+id+"/"+str(rk))
				var q=m.quote(p,id);if not ck(q.ok,"can request "+id+"/"+str(rk)):finish();return
				var unchanged=p.duplicate(true)
				ck(not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==unchanged,"I/O rejection no debit/grade")
				q=m.quote(p,id);ck(m.commit(p,q.token,write).ok and not m.commit(p,q.token,write).ok and p.gold==prev-fee,"only once, correct tuition")
				p=JSON.parse_string(JSON.stringify(p))
				var s=Sim.new().setup(book);s.start(p,37);focus(s);var player=s.units.hero1
				ck(s._skill(id).rank==rk and s._skill(id).cost==row.cost and s._skill(id).percent==row.percent,"new combat uses precisely stored rank")
				var proof=row.route_proof
				var actual=fx.routes.get(id+":"+str(rk),{})
				ck(R.exact_route(proof,actual) and R.exact_route(proof,fx.routes.get(id+":1",{})),"actual cache fields match independently checked exact grade. Grade1 also truly identical.")
				var tamper=actual.duplicate(true);tamper.actions.uAtkAction="-55";ck(not R.exact_route(proof,tamper),"reject stale actor route")
				tamper=actual.duplicate(true);tamper.sounds["attack"]="wrong";ck(not R.exact_route(proof,tamper),"reject stale sound")
				tamper=actual.duplicate(true);if tamper.groups.size():tamper.groups[0].anchor="wrong"
				ck(not R.exact_route(proof,tamper),"reject mislabeled anchor")
				if id=="100701":
					player.formation=3;s.units.enemy3=s.units.enemy2.duplicate(true);s.units.enemy3.id="enemy3"
				var tgt="hero1" if id=="100001" else "enemy2";var before=int(player.mp);var h=int(player.hp);var state=s.rng.state;var want=[]
				if id=="600008":
					for k in 3:want.append(maxi(1,floori(row.percent*.01*s._damage(player,s.units[tgt],1.))))
				elif id!="100001":
					var ordered=["enemy2","enemy1","enemy3"]
					for enemy in ordered.slice(0,row.targets):want.append(maxi(1,roundi(row.percent*.01*s._damage(player,s.units[enemy],1.))))
				s.rng.state=state
				var a=s.act(id,tgt);if not ck(a.ok and before-player.mp==row.cost,"exact MP/valid action "+id):finish();return
				var c=getevents(a,"cast");ck(c.size()==1 and c[0].rank==rk and R.exact_route(c[0].source_route,actual),"presentation proof actually delivered to arena")
				if id=="100001":
					var b=getevents(a,"buff");ck(b.size()==4 and is_equal_approx(float(s.units.pet1.formation_rate),row.percent*.01),"actual 4-sided ally formation")
					var u=s.units.pet1;var f=s.units.enemy1;s._v.crit_chance=0;s._v.damage_variation=0
					var out=s._damage(u,f,1.);var inc=s._damage(f,u,1.);u.formation=0
					ck(absi(out-roundi(s._damage(u,f,1.)*(1.+row.percent*.01)))<=1 and absi(inc-roundi(s._damage(f,u,1.)*(1.+row.percent*.01)))<=1,"both sides of risky buff apply")
				else:
					var dmg=getevents(a,"damage").map(func(ev):return ev.amount)
					ck(dmg==want,"per target, correct round/cap, no repeated visuals "+id+"/"+str(rk))
					if id=="600008":ck(player.hp==h-maxi(1,roundi(h*.1)) and player.fatigue_phase==2,"only once HP and actual delayed skip")
				if rk in [2,4,12]:evidence[id+"/"+str(rk)]={"level":row.level,"mp":row.cost,"percent":row.percent,"targets":row.targets,"actual_damages":want}
		for id in ids:
			ck(not m.check(p,id).ok,"max grade preserved")
			var corrupt=p.duplicate(true);corrupt[m.store_key()].known[id]=2.5;ck(not m.read(corrupt).ok,"no fractional grade")
		var poor=p.duplicate(true);poor[m.store_key()].known[ids[0]]=1;poor.gold=0
		ck(not m.check(poor,ids[0]).ok,"no funds/no debit")
	for override_value in [{"pricing":{"100001":[1,1]}},{"xyz":true},{"enabled":false},{"enabled":1}]:
		var f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify(override_value));f.close()
		var t=R.new();t.load_policy();ck(t.fee("100001",2)==-1,"offline policy guard")
	var f=FileAccess.open(R.LOCAL,FileAccess.WRITE);f.store_string('{"pricing":{"100001":[5,1],"100701":[5,2],"600008":[7,3],"600005":[7,5]}}');f.close()
	var t=R.new();t.load_policy();ck(t.fee("600008",4)==13,"editable offline fees")
	finish()

func losses(m):
	var ids=m.course_ids();var keys=[]
	for id in ids:
		for k in range(2,13):keys.append(id+"%02d"%k)
	var desc=m.sections(m.text(m.files[0]),ids);var tree=preload("res://game/penglai_upper.gd").tracked_sections(m.text(m.files[1]),keys)
	var f=FileAccess.open(m.files[2],FileAccess.READ);var cols=f.get_line().trim_prefix("\uFEFF").strip_edges().split("\t");var all={};var first={}
	var ii=cols.find("idType");var ri=cols.find("uLevel")
	while f.get_position()<f.get_length():
		var l=f.get_line()
		if l.get_slice("\t",ii) not in ids:continue
		var row=l.split("\t")
		if row[ri]=="1":first[row[ii]]=row
		else:all[row[ii]+"/"+row[ri]]=row
	var t=R.new()
	tree.erase("10000104");t.parse(m,desc,tree,all,cols,first)
	ck(t.limit["100001"]==3 and t.limit["100701"]==12,"missing formation IV does not unlock V, unrelated sword XII intact")
	var row=all["100701/7"];row[cols.find("uAtkAction")]="902";all["100701/7"]=row;t.parse(m,desc,tree,all,cols,first)
	ck(t.limit["100701"]==6,"new unchecked movement never silently borrows lower visual")
	var c=tree["10070104"];c.Precondition1="10070101";t.parse(m,desc,tree,all,cols,first)
	ck(t.limit["100701"]==3,"no jump when composed prerequisite mismatches")
