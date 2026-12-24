extends "res://tests/crystal_donor_source.gd"
const X=preload("res://game/crystal_cultivation.gd")
const Book=preload("res://rules/rule_book.gd")
const Feed=preload("res://game/pet_feed.gd")
const Policy=preload("res://game/fusion_policy.gd")
func tuning(on_:bool,xp:=1000):
	var f=FileAccess.open(X.LOCAL,FileAccess.WRITE);f.store_string(JSON.stringify({"enabled":on_,"points_per_donor":xp}))
func done():print("CRYSTAL_CULTIVATION_SOURCE ",JSON.stringify({"checks":k,"bad":bad,"real_profile_writes":0}));quit(0 if bad.is_empty() else 1)
func run():
	var a=OS.get_cmdline_user_args();if a.size()!=2 or not OS.get_environment("HOME").get_file().begins_with("kx-crystal-guard-"):quit(3);return
	var src=a[0];var raw=FileAccess.get_sha256(a[1]);var p=D.unpack_slot(D.read_json(a[1]).value).profile
	var b=B.new();b.open(src);var m=P.source(src,b,true);var book=Book.new();book.setup();book.load_native_traits(src);book.attach_egg_source(src,b);var core=book.pet_core;var policy=Policy.new()
	ck(p.wins==3 and p.level==193 and p.gold==50216 and p.pets.starter.level==3 and p.pets.hatched_1.level==1 and M.ledger(p).balance==6 and core.plans[p.pets.starter.type_id].size()==15,"actual same paid role and two source individuals, all 15 main ranks")
	opts(true);tuning(false);ck(not X.quote(p,"starter","hatched_1",core,m,policy).ok,"disabled by default/explicit false")
	tuning(true);ck(not X.quote(p,"starter","hatched_1",core,m,policy).ok,"real current main below30, never silently modify its level")
	var f=FileAccess.open(Feed.LOCAL,FileAccess.WRITE);f.store_string('{"ball_xp":2160}');f.close()
	var feed=Feed.new();feed.setup(src,book.values,b)
	for id in ["starter","hatched_1"]:
		for op in ["buy","feed"]:
			var q=feed.quote(p,id,op,Feed.BALL)
			if not q.ok:ck(false,str(q));done();return
			var r=feed.commit(p,q.token,memory)
			ck(r.ok,"read-only candidate original earned silver and actual XP: "+op+" "+id);if not r.ok:printerr(r);done();return
	ck(p.gold==50180 and p.pets.starter.level==30 and p.pets.hatched_1.level==28,"same role pays 2×18, legitimate isolated acceleration; no levels pasted")
	var q=X.quote(p,"starter","hatched_1",core,m,policy,true)
	if not q.ok:ck(false,q.message);done();return
	ck(q.after-q.before==1000 and q.grass_cost==0 and q.receipt.ticket==p[C.KEY].receipts[0].uid,"authentic regular signed donor only and configurable quote")
	var wrong=p.duplicate(true);wrong.pets.hatched_1.deployed=true;ck(not X.quote(wrong,"starter","hatched_1",core,m,policy).ok,"deployed donor protected")
	wrong=p.duplicate(true);wrong.pets.hatched_1.birth6.acquired.ordinary_crystal_receipt="0".repeat(64);ck(not X.quote(wrong,"starter","hatched_1",core,m,policy).ok,"wrong original paid UID rejected")
	wrong=p.duplicate(true);wrong.pets.hatched_1.relief_deputy={"fake":true};ck(not X.quote(wrong,"starter","hatched_1",core,m,policy).ok,"deputy protected")
	wrong=p.duplicate(true);wrong.pets.hatched_1.level=1;ck(not X.quote(wrong,"starter","hatched_1",core,m,policy).ok,"no bypass of established guide lower limit for an aux")
	var prior=p.duplicate(true);ck(not X.commit(p,q,core,m,policy,deny).ok and p==prior,"write rejection retains physical individual, grass, points, source records")
	tuning(true,2000);ck(not X.commit(p,q,core,m,policy,memory).ok and p==prior,"rule changed → must review again; cannot consume")
	tuning(true);var made=X.commit(p,q,core,m,policy,memory);ck(made.ok,"one actual atomic candidate");if not made.ok:printerr(made);done();return
	ck(core.view(p,"starter").points==1000 and core.view(p,"starter").available==3 and not p.pets.has("hatched_1") and p.pets.starter.birth6==prior.pets.starter.birth6 and p.pets.starter.attrs==prior.pets.starter.attrs and p.pets.starter.total_stars==0,"separate Dao only, three prior wins unclaimed, six stats/stars/attributes unchanged")
	ck(not X.commit(p,q,core,m,policy,memory).ok,"cannot replay single receipt")
	wrong=p.duplicate(true);wrong.pets["clone"]=prior.pets.hatched_1;ck(not X.audit(wrong).ok,"cannot reintroduce same consumed UID at different roster key")
	wrong=p.duplicate(true);wrong[X.KEY][0].points+=1;ck(not X.audit(wrong).ok,"corrupted credits fail closed")
	tuning(false,2000);ck(core.view(p,"starter").ordinary_crystal_points==1000,"stored credit is frozen when policy is turned off")
	ck(FileAccess.get_sha256(a[1])==raw,"real file left unchanged, no real resources re-purchased");done()
