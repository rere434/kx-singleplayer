extends "res://tests/pet_book_source_rules.gd"
const G=preload("res://game/pet_book_ranks.gd")
const Up=preload("res://game/pet_book_upgrade.gd")
func done():
	print("PET_RANK_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):path=a.trim_prefix("--asset-root=")
		if a.begins_with("--seed="):seed=a.trim_prefix("--seed=")
	var raw=FileAccess.get_file_as_bytes(seed);if not ck(not raw.is_empty(),"established original save provided"):done();return
	var p=JSON.parse_string(raw.get_string_from_utf8()).profile;var k="starter";var uid=p.pets[k].birth6.uid;var src=B.source(path);var orig=G.source(src,true);var cfg=G.settings();var l=Birth.new();l.open(path);var local=Up.new();var store=Mall.new();var study=B.new()
	if not ck(not orig.is_empty() and orig.stages.size()==9 and orig.bands.size()==8 and orig.materials.size()==3,"rank skill/status/explanation/version and exact purchase bands"):done();return
	for i in range(1,10):ck(orig.stages[i].id==G.stage_id(i) and orig.stages[i].value==G.VALUES[i-1],"stage "+str(i))
	ck(orig.materials[G.MAT[0]].price==48 and orig.materials[G.MAT[1]].price==108 and orig.materials[G.MAT[2]].price==188,"3 original prices")
	ck(G.book(3)==G.MAT[0] and G.book(4)==G.MAT[1] and G.book(7)==G.MAT[2],"tier boundaries use CURRENT rank")
	ck(G.available_material(cfg,G.MAT[0]) and not G.available_material(cfg,G.MAT[1]) and not G.available_material(cfg,G.MAT[2]),"default gate opens only usable normal tome; others priced only")
	if not ck(store.prepare(path,true) and store.goods[G.MAT[0]].route=="pet_rank" and store.goods[G.MAT[1]].route=="" and store.goods[G.MAT[2]].route=="","real shop admission"):done();return
	ck(not local.inspect(p,k,G.SKU,path,l).ok and not local.inspect(p,k,"6100084",path,l).ok and local.inspect(p,k,"2000071",path,l).ok,"unlearned health / unrelated native spell excluded; existing paid attack I now previewable")
	var true_p=p.duplicate(true)
	var pay=store.quote(p,G.SKU);if not ck(pay.ok and store.commit(p,pay.token,func(_x):return {"ok":true}).ok,"in-memory existing real wallet buys level-one book"):done();return
	var learn=study.quote(p,k,G.SKU,path,l);if not ck(learn.ok and study.commit(p,learn.token,l,func(_x):return {"ok":true}).ok,"in-memory actual UID learns paid book"):done();return
	var v=local.inspect(p,k,G.SKU,path,l);if not ck(v.ok and not v.available and v.rank==1 and v.pct==10 and v.next_pct==12 and v.chance==300,"current original passive preview vs explicit local default 30, no free stock"):done();return
	var old=p.duplicate(true);var write=func(_x):return {"ok":true}
	var die=func(_x):return {"ok":false}
	pay=store.quote(p,G.MAT[0]);if not ck(pay.ok and not store.commit(p,pay.token,die).ok and p==old,"failed write cannot debit or issue real material"):done();return
	var payments=0;var prev=0;var traces=[];var actual_study=p.pets[k][B.MARK][G.SKU]
	while v.rank==1 and payments<5:
		pay=store.quote(p,G.MAT[0]);if not ck(pay.ok and store.commit(p,pay.token,write).ok,"purchase one exact registered 48 material"):done();return
		payments+=1;var same=p.duplicate(true);v=local.inspect(p,k,G.SKU,path,l);var q=local.quote(p,k,G.SKU,path,l)
		if not ck(q.ok and v.available and v.chance==mini(1000,300+prev*200) and v.fails==prev and p==same,"preview read-only, +20.0pp per earlier failure"):done();return
		ck(not local.commit(p,q.token,l,die).ok and p==same,"writer failure leaves paid coupon")
		q=local.quote(p,k,G.SKU,path,l);var tok=q.token;var commit=local.commit(p,tok,l,write)
		if not ck(commit.ok and not local.commit(p,tok,l,write).ok and not p.inventory.has(G.MAT[0]) and p.pets[k][B.MARK][G.SKU]==actual_study,"one attempt uses one coupon, rank-one proof intact"):done();return
		traces.append(commit.attempt);v=local.inspect(p,k,G.SKU,path,l);if not commit.won:prev+=1
	if not ck(v.rank==2 and v.pct==12 and not v.enabled_tier and not v.available and G.rank_effect(p,uid,src).id=="6200083","rank two applied, locked higher rank cannot consume"):done();return
	var state=JSON.parse_string(JSON.stringify(p));var cold=G.wallet(state,src)
	ck(not cold.is_empty() and cold.progress[uid].rank==2 and cold.progress[uid].fails==0 and cold.used.size()==payments,"JSON round trip and same paid UID rank persisted")
	var modified=state.duplicate(true);modified[G.KEY].used[0].stage_sig="bad";ck(G.wallet(modified,src).is_empty(),"modified stage evidence blocked")
	modified=state.duplicate(true);modified[G.KEY].used[0].draw=1001;ck(G.wallet(modified,src).is_empty(),"invalid roll blocked")
	modified=state.duplicate(true);modified[B.KEY]=false;ck(G.wallet(modified,src).is_empty(),"malformed learning ledger blocked")
	modified=state.duplicate(true);modified[B.KEY].tickets[actual_study]=7;ck(G.wallet(modified,src).is_empty(),"malformed original ticket blocked")
	modified=state.duplicate(true);modified.inventory[G.MAT[0]]=1;ck(G.wallet(modified,src).is_empty(),"stray material rejected rather than minted coupon")
	var fighter={"id":"pet1","side":"ally","source_type":p.pets[k].type_id,"max_hp":1000,"hp":630,"max_mp":1280,"mp":400,"atk":120,"def":80}
	B.apply_entry(fighter,p,k,p.pets[k],l,path);ck(fighter.max_hp==1120 and fighter.hp==750 and fighter.book_passives[G.ID].rank==2 and fighter.book_passives[G.ID].uid==uid and p.pets[k].birth6==true_p.pets[k].birth6,"12% instead of 10%+12%, old absolute deficit and identity retained")
	B.apply_entry(fighter,p,k,p.pets[k],l,path);ck(fighter.max_hp==1120,"no double effect")
	ck(Mall.ledger(p).spent==int(Mall.ledger(true_p).spent)+25+48*payments and FileAccess.get_file_as_bytes(seed)==raw,"exact lawful debits; source bytes untouched")
	print("memory-only default trials ",payments," / outcomes ",traces.map(func(x):return x.won));done()
