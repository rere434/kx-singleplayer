extends "res://tests/three_schools_logic.gd"
const Up=preload("res://game/trio_ranks.gd")
func finish():print("TRIO_RANK ",JSON.stringify({"passed":passed,"failed":failures,"observed":evidence}));quit(0 if failures.is_empty() else 1)
func go():
	if not ck(OS.get_environment("HOME").get_file().begins_with("kx-trio-rank-"),"explicit isolated root"):finish();return
	var source="";var cache=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):source=a.trim_prefix("--asset-root=")
		if a.begins_with("--fx-cache="):cache=a.trim_prefix("--fx-cache=")
	var strict=FileAccess.open(Up.OVERRIDE,FileAccess.WRITE);strict.store_string('{"disarm_duration_mode":"strict"}');strict.close()
	var fx=JSON.parse_string(FileAccess.get_file_as_string(cache.path_join("effects.json")))
	var b=Book.new();b.setup();var g=Growth.new().setup(b);var role=Role.new();role.load_local(source)
	if not ck(fx is Dictionary and b.load_school_training(source).ok,"read user-owned original cache and three original source tables"):finish();return
	for sid in [3,4]:
		var m=b.combat_school_advanced[sid];var id=m.course_ids()[0];var curse=sid==3
		var last=3 if curse else 12
		if not ck(m.rank_catalog.limit.get(id,-1)==last and m.ready(),"sources: contiguous cap verified "+id):finish();return
		var p=role.candidate(g,sid,1,"实测门人").profile;p.gold=100000;p.level=180
		var old=role.candidate(g,5,0,"望月访客").profile;old.gold=100000;old.level=180
		ck(not m.quote(old,id).ok,"no cross-sect member/stale candidate")
		for rk in range(1,last+1):
			var row=m.rank_row(id,rk);var fee=m.cfg.fees[id] if rk==1 else m.rank_catalog.fee(id,rk);var wallet=int(p.gold)
			var low=p.duplicate(true);low.level=row.level-1;ck(not m.quote(low,id).ok,"level "+str(row.level))
			var q=m.quote(p,id);var pre=p.duplicate(true)
			if not ck(q.ok and not m.commit(p,q.token,func(_x):return {"ok":false}).ok and p==pre,"atomic save failure"):finish();return
			q=m.quote(p,id);m.cancel();ck(not m.commit(p,q.token,func(_x):return {"ok":true}).ok and p==pre,"cancel token discarded")
			q=m.quote(p,id)
			if not ck(q.ok and m.commit(p,q.token,func(_x):return {"ok":true}).ok and int(p.gold)==wallet-int(fee),"single local tuition "+str(rk)):finish();return
			p=JSON.parse_string(JSON.stringify(p))
			if rk==1:continue
			var src=row.route_proof;var exact=fx.routes[id+":"+str(rk)];var base=fx.routes[id+":1"]
			ck(Up.exact_route(src,exact),"match all phase, anchoring, actor timing and sounds "+id+"/"+str(rk))
			ck(Up.exact_route(src,base)==(rk==2),"only II may use verified equivalent I cache; never borrow lower tier for III+")
			var fake=exact.duplicate(true);fake.groups[0].name="other";ck(not Up.exact_route(src,fake),"no silent wrong-group fallback")
			var s=Sim.new().setup(b);s.start(p,27);focus(s,"hero1");var u=s.units.hero1;var mp=int(u.mp)
			if not curse:
				# Same battle model; third genuine target slot for proving IV+, not implied for default two-enemy room.
				var added=s.units.enemy2.duplicate(true);added.id="enemy3";s.units.enemy3=added
			ck(not s.act(id,"hero2").ok and u.mp==mp,"invalid target cannot debit")
			if curse:
				var f1=s.units.enemy1;var f2=s.units.enemy2;var h=f1.hp;var z=s.act(id,"enemy2")
				ck(z.ok and z.events[0].rank==rk and u.mp==mp-row.cost and f1.hp==h and f1.huabing==2 and f2.huabing_pct==row.percent,"two original recipients; no cast damage")
				var hits=[]
				for t in 3:
					focus(s,"enemy1");var before=int(u.hp);var state=s.rng.state;var raw=s._damage(f1,u,1.);s.rng.state=state
					var a=s.act("attack","hero1");var loss=before-int(u.hp);var expected=roundi(raw*(1.-row.percent*.01)) if t<2 else raw
					ck(a.ok and loss==expected,"real outgoing damage reduced for two personal turns then normal")
					hits.append([raw,loss])
				ck(f1.huabing==0 and f2.huabing==2,"no loss of unrelated target timer")
				evidence[id+"/"+str(rk)]={"mp":row.cost,"percent":row.percent,"hits":hits,"targets":row.targets}
			else:
				var state=s.rng.state;var expected=[]
				for enemy in ["enemy2","enemy1","enemy3"].slice(0,row.targets):expected.append(maxi(1,roundi(s._damage(u,s.units[enemy],1.)*row.percent*.01)))
				s.rng.state=state;var z=s.act(id,"enemy2");var got=z.events.filter(func(x):return x.kind=="damage")
				ck(z.ok and u.mp==mp-row.cost and got.size()==row.targets and row.targets==(2 if rk<4 else 3),"area count genuinely changes at IV")
				ck(got.map(func(x):return x.amount)==expected and got[0].target=="enemy2" and got.map(func(x):return x.target).count("enemy2")==1,"correct damage and chosen primary not hit twice")
				if rk in [2,3,4,12]:evidence[id+"/"+str(rk)]={"mp":row.cost,"percent":row.percent,"hits":expected,"targets":row.targets}
		if curse:
			ck(m.rank_catalog.status_turns["30000504"]==3 and m.rank_catalog.gap[id].contains("技能说明写2回合") and m.rank_catalog.gap[id].contains("状态表写3回合"),"cross-source IV conflict explicit")
			# An existing unsupported higher rank isn't silently downcast or auto-mutated.
			var foreign=p.duplicate(true);foreign.martial_lessons.known[id]=5;var backup=foreign.duplicate(true)
			ck(m.granted(foreign).is_empty() and not m.quote(foreign,id).ok and foreign==backup,"existing unavailable high-rank record preserved, unusable")
		else:ck(m.rank_catalog.limit[id]==12 and m.rank_catalog.gap[id]=="","highest legal grade")
		ck(not m.quote(p,id).ok,"max grade cannot be repurchased")
	var moon=b.combat_school_advanced[5];ck(moon.rank_row("501001",2).get("percent")==51 and moon.rank_catalog.limit.get("501001")==12,"separate new verified Wangyue chain does not change other school ranks")
	for v in [{"enabled":false},{"pricing":{"300005":[10,2]}},{"bad":true},{"enabled":1}]:
		var file=FileAccess.open(Up.OVERRIDE,FileAccess.WRITE);file.store_string(JSON.stringify(v));file.close();var u=Up.new();u.load_policy();ck(u.fee("300005",3)<0,"invalid/disabled offline pricing")
	var f=FileAccess.open(Up.OVERRIDE,FileAccess.WRITE);f.store_string('{"pricing":{"300005":[1,3],"400028":[2,4]}}');f.close()
	var valid=Up.new();valid.load_policy();ck(valid.fee("300005",3)==4 and valid.fee("400028",4)==10,"independent configurable upgrade prices")
	finish()
