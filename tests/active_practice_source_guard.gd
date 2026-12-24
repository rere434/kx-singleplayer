extends SceneTree
const Facts=preload("res://game/active_practice_facts.gd")
const Rec=preload("res://game/active_practice_record.gd")
const Model=preload("res://game/active_practice.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Rest=preload("res://game/local_rest.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Hero=preload("res://game/hero_growth.gd")
const Cook=preload("res://game/cooking.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("PRACTICE_FAIL ",t)
	return v
func done():print("ACTIVE_PRACTICE_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(d:Dictionary):var f=FileAccess.open(Rec.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
	var src="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(path);var actual=JSON.parse_string(bytes.get_string_from_utf8()).profile;var r=Rank.effective_status(actual,src);var t=Rest.now()
	if not ck(r.ok and int(r.rank) in range(11,20) and Credit.balance(Credit.ledger(actual))>=100 and not actual.has(Rec.KEY) and Rec.free_total(actual)==0 and Rec.cooking_score(actual)==0,"genuine earlier earned Earth role, enough actual contribution, no prior practice gifts"):done();return
	var m=Model.new();var prepared=m.prepare(src)
	if not ck(prepared.ok and m.facts.signature==Facts.canonical_signature() and m.facts.current(true) and m.facts.titles.size()==1000 and m.facts.map_present.is_empty() and Facts.TYPES.size()==20,"actual exact 20 types/1000 titles/3 original items and source tasks, 0/11 actual original maps"):print(JSON.stringify(prepared));done();return
	for tier in Facts.MATERIALS:ck(m.facts.signatures[tier]==Facts.item_signature(tier),"actual exact material row pinned "+tier)
	ck(not m.cfg.allow_local and not m.preview_buy(actual,"earth",t).ok and not m.claim(actual,"free",t).ok,"strict actual missing original map route default lock")
	ck(Facts.COOK_IDS==[5,6,11,12,13] and Facts.MATERIALS.earth.price==50 and Facts.MATERIALS.heaven.price==70 and Facts.MATERIALS.golden.price==70,"exact independently documented official costs and five cook attributes")
	ck(Rec.options("earth",19,8,49,49,0,false)==["free","special"] and Rec.options("earth",19,9,49,49,0,false)==["special"] and Rec.options("earth",19,8,50,50,0,false)==["free"] and Rec.options("earth",19,9,50,50,0,false).is_empty(),"controlled Earth independent9/50 boundaries, no level gift")
	ck(Rec.options("earth",31,0,0,0,0,false)==["free","special"] and Rec.options("earth",30,0,0,0,0,false).is_empty() and Rec.options("earth",37,0,0,0,0,false).is_empty(),"original Earth-above scope and unsupported rank rejection")
	ck(Rec.options("heaven",21,0,49,49,0,false).is_empty() and Rec.options("heaven",21,0,50,49,0,false).is_empty() and Rec.options("heaven",21,0,50,50,0,false)==["special"] and Rec.options("heaven",29,9,99,50,0,false)==["special"] and Rec.options("heaven",29,9,100,100,0,false).is_empty(),"controlled genuine special50 to <100 and allocated gate")
	ck(Rec.options("heaven",31,9,50,50,0,false).is_empty() and Rec.options("heaven",31,9,50,50,0,true)==["special"],"higher grade catch-up explicitly local default closed")
	ck(Rec.options("golden",29,9,100,100,0,false).is_empty() and Rec.options("golden",31,9,99,99,0,false).is_empty() and Rec.options("golden",31,9,100,99,0,false).is_empty() and Rec.options("golden",31,9,100,100,14,false)==["potential"] and Rec.options("golden",36,9,100,100,15,false).is_empty(),"controlled original Golden allocated100, potential <15, no implied high-grade gift")
	put({"allow_local":true});m=Model.new()
	if not ck(m.prepare(src).ok and m.preview_buy(actual,"earth",t).ok and not m.preview_buy(actual,"heaven",t).ok and not m.preview_buy(actual,"golden",t).ok,"explicit source-backed Earth route; later stages not gifted"):done();return
	var c0=Credit.ledger(actual);var q=m.buy(actual,"earth",t)
	if not ck(q.ok,"controlled original50 debit and unique material candidate only"):print(JSON.stringify(q));done();return
	var paid=q.profile;var a=paid[Rec.KEY].active;var paid_status=Rec.status(paid);var credit=Credit.ledger(paid)
	ck(a.item=="2011869" and a.price==50 and a.currency=="guide_contribution" and credit.spent==c0.spent+50 and credit.earned==c0.earned and Rec.amount(paid,a.item)==Rec.amount(actual,a.item)+1 and paid_status.ok and paid_status.free==0 and paid_status.special==0 and paid_status.potential==0 and paid.level==actual.level and paid.wins==actual.wins,"controlled genuine50 only; no point or actual level/win mutation")
	ck(not m.buy(paid,"earth",t).ok and not m.preview_claim(paid,"potential",t).ok and not m.preview_claim(paid,"special",t-1).ok,"repeat purchase, wrong reward, and reversed time refused")
	var c=m.claim(paid,"special",t)
	if not ck(c.ok,"controlled actual same material consumed once and daily special reward candidate"):print(JSON.stringify(c));done();return
	var p=c.profile;var st=Rec.status(p)
	ck(st.ok and st.special==1 and st.reserve==1 and st.allocated_total==0 and st.free==0 and st.potential==0 and st.record.active.is_empty() and st.record.history.size()==1 and Rec.amount(p,a.item)==Rec.amount(actual,a.item) and Credit.ledger(p)==credit and p.xp==actual.xp and p.level==actual.level and p.wins==actual.wins and p.local_yuanying==actual.local_yuanying,"controlled one real material, no fake direct XP/GP/wins or extra point")
	ck(not m.claim(p,"special",t).ok and not m.buy(p,"earth",t).ok and not m.buy(p,"earth",t-1).ok and Rec.cooking_score(p)==0,"same-day no second reward and unallocated point gives no score")
	var dt=Rec.empty_vector();dt[5]=1;var alloc=m.allocate(p,dt)
	if not ck(alloc.ok and Rec.status(alloc.profile).allocated[5]==1 and Rec.cooking_score(alloc.profile)==1 and Rec.status(alloc.profile).reserve==0,"controlled actual first allocated悟性 adds1 confirmed score"):done();return
	p=alloc.profile
	ck(not m.allocate(p,dt).ok,"no reserve, cannot allocate duplicate")
	# A separate pure in-memory clock boundary exercise, not an actual user
	# second day or gameplay. The original true saved seed remains untouched.
	var q2=m.buy(p,"earth",t+86400)
	if not ck(q2.ok,"controlled following local day (mathematical clock only) independent genuine50 receipt"):print(JSON.stringify(q2));done();return
	var c2=m.claim(q2.profile,"free",t+86400)
	if not ck(c2.ok and Rec.status(c2.profile).free==1 and Rec.status(c2.profile).special==1 and Rec.cooking_score(c2.profile)==1 and Rec.status(c2.profile).record.history.size()==2 and not m.buy(c2.profile,"earth",t+86400).ok and not m.buy(c2.profile,"earth",t).ok,"controlled next-day free point only, later rollback and replay blocked"):done();return
	var second=c2.profile;var bad=second.duplicate(true);bad[Rec.KEY].history[1].purchase.uid=bad[Rec.KEY].history[0].purchase.uid
	ck(not Rec.status(bad).ok and Rec.free_total(bad)<0,"forged duplicate prior receipt rejected")
	bad=second.duplicate(true);bad[Rec.KEY].history[1].reward="potential"
	ck(not Rec.status(bad).ok,"forged unearned potential rejected")
	bad=second.duplicate(true);bad[Rec.KEY].allocated[5]=2
	ck(not Rec.status(bad).ok and Rec.cooking_score(bad)<0,"forged allocated count cannot increase score")
	bad=second.duplicate(true);bad[Rec.KEY].history[1].day=bad[Rec.KEY].history[0].day
	ck(not Rec.status(bad).ok,"forged same day record rejected")
	bad=second.duplicate(true);bad[Rec.KEY].source_sha="invalid"
	ck(not Rec.status(bad).ok,"wrong exact original source signature rejected")
	var hero=Hero.new()
	if not ck(hero.prepare(src).ok,"actual original growth source without changing old template fingerprint"):done();return
	var before=hero.status(p);var after=hero.status(second)
	if not ck(before.ok and after.ok and before.practice_points==0 and after.practice_points==1 and after.earned==before.earned+1 and after.achievement_points==before.achievement_points and after.draught_points==before.draught_points and after.level==before.level,"controlled real free point enters existing hero-growth budget only"):print(JSON.stringify({"before":before,"after":after}));done();return
	# Real source recipe and actual prior actor in a detached cooking candidate;
	# both use existing paid learn/start, only elapsed times controlled. No
	# user file writes or claim of an actual extra practice day.
	var cook=Cook.new()
	if not ck(cook.prepare(src),"actual original recipe and item sources for score-component integration"):done();return
	var id=""
	for key in cook.recipes:
		var rr=cook.recipes[key].get(1,{})
		if rr.get("req")==1 and cook.items.get(rr.get("product"),{}).get("dish",false):id=key;break
	if not ck(id!="","actual eligible original grade-I dish recipe"):done();return
	var a0=cook.learn(actual,id);var a1=cook.learn(p,id)
	if not ck(a0.ok and a1.ok,"controlled same real recipe learning costs, no invented ingredient stock"):done();return
	var b0=cook.start(a0.profile,id,"practice-test/1,1");var b1=cook.start(a1.profile,id,"practice-test/1,1")
	if not ck(b0.ok and b1.ok,"controlled same actual cooking start through existing material offer"):done();return
	for b in [b0,b1]:
		var job=b.profile[Cook.KEY].job;var drift=int(job.end)-Rest.now()+1
		job.start-=drift;job.end-=drift;job.fresh_until-=drift
	var f0=cook.finish(b0.profile,"practice-test/1,1");var f1=cook.finish(b1.profile,"practice-test/1,1")
	if not ck(f0.ok and f1.ok,"controlled actual source cooking completion after test elapsed time"):print(JSON.stringify({"no":f0.get("message"),"yes":f1.get("message")}));done();return
	var plate0=f0.profile[Cook.KEY].plates.back();var plate1=f1.profile[Cook.KEY].plates.back()
	ck(plate0.size()==2 and not plate0.has("practice_score_bonus") and plate1.practice_score_bonus==1 and plate1.item==plate0.item and not cook.ledger(f1.profile).is_empty() and f1.profile[Cook.KEY].profession_xp==f0.profile[Cook.KEY].profession_xp and f1.profile[Cook.KEY].learned==f0.profile[Cook.KEY].learned and f1.message.contains("评分增量+1"),"source-confirmed +1 additive score on true candidate dish only; old two-key dish, no XP effect")
	put({"allow_local":false});m=Model.new();ck(m.prepare(src).ok and not m.preview_buy(p,"earth",t+86400).ok and Rec.status(p).ok and Rec.cooking_score(p)==1 and Rec.free_total(second)==1,"strict closure retains prior earned/allocated and source-confirmed effect")
	ck(FileAccess.get_file_as_bytes(path)==bytes,"actual older Earth profile byte-identical; all positive new candidates controlled, not player save")
	done()
