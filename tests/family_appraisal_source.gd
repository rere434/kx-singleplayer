extends "res://tests/family_hatch_source.gd"
const A=preload("res://game/hatch_appraisal.gd")
func finish():
	print("FAMILY_APPRAISE_SOURCE ",JSON.stringify({"passed":checked-bad.size(),"errors":bad,"details":audit}));quit(0 if bad.is_empty() else 1)
func run():
	var src="";var seed="";var dest=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--verified-slot="):seed=a.trim_prefix("--verified-slot=")
	var hash0=FileAccess.get_sha256(seed);var p=JSON.parse_string(FileAccess.get_file_as_string(seed)).profile
	var births=B.new();var hub=H.new();var svc=A.new()
	if not ck(p.wins==10 and p.gold==720 and p.pets.size()==22 and p[H.KEY].slots.size()==9 and not p.has(A.KEY) and births.open(src,"").ok,"requires existing real M60 after spending 20 spirit/claiming 2, no previous appraisals"):finish();return
	if not ck(hub.open(P.source(src,births,true)) and svc.open(hub) and svc.current(true),"all five strict original 5670 prompts, same species/fee/balance and true local source"):finish();return
	var all=svc.subjects(p);var u=p.pets.hatched_21.birth6.uid;var k=p[H.KEY].slots["海洋系:2"];var v=k.pet.birth6.uid;var human=p[H.KEY].slots["人形系:0"].pet.birth6.uid
	if not ck(all.has(u) and all.has(v) and all.has(human) and all[u].where=="roster" and all[v].where=="cell" and all[u].type==all[v].type and all[u].type!=all[human].type,"genuine held Bubu + matured original Bubu and Chaowang"):finish();return
	ck(not svc.compare(p,u,v).ok and not svc.compare(p,u,human).ok,"no display before paid appraisal; no across-species result")
	ck(not svc.offer(p,[u,u]).ok and not svc.offer(p,[u,human]).ok,"duplicate/split species refused")
	tick=hub.now();hub.clock=func():return int(k.due)-1
	ck(not svc.offer(p,[v]).ok,"one second before due cannot appraise")
	hub.clock=Callable()
	var q=svc.offer(p,[u,v]);if not ck(q.ok and q.total_native==20000 and q.fee==200 and q.wallet==720,"native screenshot example 2/20000, explicit local 100:1 silver denomination"):finish();return
	var stale=q.duplicate(true);stale.fee=1;ck(not svc.pay(p,stale).ok,"cannot change the confirmed price")
	var paid=svc.pay(p,q);if not ck(paid.ok and p.gold==720 and paid.profile.gold==520 and W.ledger(p).balance==W.ledger(paid.profile).balance,"only earned ordinary wallet debited; spirit unchanged"):finish();return
	var c=paid.profile;ck(c[H.KEY]==p[H.KEY] and c.pets==p.pets and c.inventory==p.inventory,"no re-roll, level gain, awakening or birth change, no item consumed")
	ck(not svc.pay(c,q).ok and not svc.offer(c,[u,v]).ok,"no double charge for readout")
	var report=svc.compare(c,u,v)
	if not ck(report.ok and report.rows.size()==6 and not report.has("score") and not report.has("growth"),"exact six individual fields and no unproven score/growth"):finish();return
	for key in A.FIELDS:
		ck(report.rows[key].main==p.pets.hatched_21.birth6.current[key] and report.rows[key].main_at_birth==p.pets.hatched_21.birth6.born[key] and report.rows[key].diff==int(k.pet.birth6.born[key])-int(p.pets.hatched_21.birth6.current[key]),"original native individ., not species maximum: "+key)
	var x=c.duplicate(true);x[A.KEY].owner="not-owner";ck(svc.record(x).is_empty() and not svc.compare(x,u,v).ok,"owner scoped; wrong owner cannot unlock readout")
	x=c.duplicate(true);x[A.KEY].receipts[v].silver=1;ck(svc.record(x).is_empty(),"receipt charge mismatch refuses")
	var wrong_home=p.duplicate(true);wrong_home.singleplayer_home={"pets":{"bogus":p.pets.hatched_21.duplicate(true)}}
	ck(svc.subjects(wrong_home)[u].where=="roster" and not svc.subjects(wrong_home).values().any(func(v):return v.where=="home"),"invalid deposit degrades to empty storage; no counterfeit warehouse subject")
	var cashpoor=c.duplicate(true);cashpoor.gold=0;ck(not svc.offer(cashpoor,[human]).ok,"insufficient available silver refuses all")
	var cold=JSON.parse_string(JSON.stringify(c));ck(svc.compare(cold,u,v).rows==report.rows,"JSON cold read returns same values and UID")
	var collected=hub.collect(c,"海洋系:2",k.id,v)
	if not ck(collected.ok and svc.known(svc.record(collected.profile),svc.subjects(collected.profile)[v]) and not svc.compare(collected.profile,u,v).ok,"collected individual retains its paid provenance; empty abstract cell is not compared"):finish();return
	ck(FileAccess.get_sha256(seed)==hash0,"never wrote to the source play history")
	audit={"native_gold_example":q.total_native,"local_silver_actual":q.fee,"remaining":c.gold,"rows":report.rows};finish()
