extends "res://tests/pet_book_source_rules.gd"
const F=preload("res://game/pet_book_forget.gd")
const G=preload("res://game/pet_book_ranks.gd")
const C=preload("res://game/pet_skill_achievements.gd")
const BID="2000079"
func done():
	print("PET_SKILL_FORGET_RULES ",checks,"/",checks+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var path="";var seed="";var reward=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):path=x.trim_prefix("--asset-root=")
		if x.begins_with("--seed="):seed=x.trim_prefix("--seed=")
		if x.begins_with("--award="):reward=x.trim_prefix("--award=")
	var bytes=FileAccess.get_file_as_bytes(seed);var a_bytes=FileAccess.get_file_as_bytes(reward)
	if not ck(not bytes.is_empty() and not a_bytes.is_empty(),"two independent previously earned slots"):done();return
	var p=JSON.parse_string(bytes.get_string_from_utf8()).profile;var origin=p.duplicate(true);var k="starter";var u=p.pets[k].birth6.uid;var old=p.pets[k][B.MARK].duplicate(true);var ledger=Birth.new();ledger.open(path)
	var s=B.source(path);var f=F.new();var st=B.new();var shop=Mall.new();var yes=func(_p):return {"ok":true}
	var no=func(_p):return {"ok":false}
	if not ck(s!=null and old.size()==6 and shop.prepare(path,true) and F.A.cfg().gold_fee==0,"six original paid skills, independent native mall, local zero-cost default"):done();return
	for high in ["2000017","2000072"]:ck(not f.quote(p,k,high,ledger,path).ok,"rank II protected "+high)
	ck(not f.quote(p,k,"2000019",ledger,path).ok,"unlearned rejected")
	ck(not f.quote(p,"hatched_1",BID,ledger,path).ok,"same-species different owner rejected")
	var q=f.quote(p,k,BID,ledger,path)
	if not ck(q.ok and q.view.ticket==old[BID] and q.view.uid==u and q.view.others==5 and q.view.fee==0 and q.message.contains("不退"),"explicit single-skill quote and consequences"):done();return
	f.cancel();ck(not f.commit(p,q.token,ledger,yes).ok and p==origin,"cancel preserves everything")
	q=f.quote(p,k,BID,ledger,path);ck(not f.commit(p,q.token,ledger,no).ok and p==origin,"writer failure atomic")
	q=f.quote(p,k,BID,ledger,path);var stale=p.duplicate(true);ck(not f.commit(stale,q.token,ledger,yes).ok,"wrong instance rejected");p.gold+=1;ck(not f.commit(p,q.token,ledger,yes).ok,"changed wallet rejects old quote");p.assign(origin.duplicate(true))
	q=f.quote(p,k,BID,ledger,path)
	if not ck(q.ok and f.commit(p,q.token,ledger,yes).ok and not f.commit(p,q.token,ledger,yes).ok,"one removal, no repeated token"):done();return
	var after=B.learned(p,p.pets[k],s);var row=p[F.A.KEY].rows[0];var gold=p.gold
	ck(after.ok and after.rows.size()==5 and not after.rows.has(BID) and p[B.KEY]==origin[B.KEY] and p.inventory==origin.inventory and p.gold==origin.gold and p[G.KEY]==origin[G.KEY],"one empty slot, no refund or destroyed purchase/rank histories")
	ck(row.coupon==old[BID] and row.uid==u and row.book==BID and row.gold_fee==0,"archive bound to the exact old receipt")
	ck(not st.quote(p,k,BID,path,ledger).ok,"no relaunch with consumed old copy")
	var broken=p.duplicate(true);broken[F.A.KEY].rows.append(row);ck(B.wallet(broken).is_empty(),"duplicate retirement blocked")
	broken=p.duplicate(true);broken[F.A.KEY].rows[0].uid="other";ck(B.wallet(broken).is_empty(),"foreign receipt blocked")
	broken=p.duplicate(true);broken.pets[k][B.MARK][BID]=old[BID];ck(not B.learned(broken,broken.pets[k],s).ok,"archived coupon cannot reactivate")
	broken=p.duplicate(true);broken[F.A.KEY].rows[0].previous_fails=1;ck(G.wallet(broken,s).is_empty(),"forged fail count rejected")
	var pay=shop.quote(p,BID);if not ck(pay.ok and shop.commit(p,pay.token,yes).ok and p.inventory[BID]==1,"new physical book from independent purchase"):done();return
	var ticket=Mall.ledger(p).purchase.uid;q=st.quote(p,k,BID,path,ledger)
	if not ck(q.ok and st.commit(p,q.token,ledger,yes).ok and ticket!=old[BID] and p.pets[k][B.MARK][BID]==ticket,"fresh payment and finite physical book required"):done();return
	ck(p[B.KEY].tickets[ticket].recipient==u and p[B.KEY].tickets[old[BID]].recipient==u and B.learned(p,p.pets[k],s).rows.size()==6 and not p.inventory.has(BID),"old spent and fresh active retained without double benefit")
	var cold=JSON.parse_string(JSON.stringify(p));ck(not B.wallet(cold).is_empty() and not G.wallet(cold,s).is_empty() and cold[F.A.KEY].rows[0].coupon==old[BID],"history/currency/capacity cold valid")
	var fixture=origin.duplicate(true);var d=fixture[G.KEY];var firsttwo=d.used.slice(0,2);d.used=firsttwo
	for t in d.bought.keys():
		if not firsttwo.any(func(x):return x.coupon==t):d.bought.erase(t)
	var x=G.wallet(fixture,s);var hp=G.SKU
	if not ck(not x.is_empty() and G.progress(x,u,hp).fails==2,"controlled historical prefix of two genuine failed materials, in memory only"):done();return
	q=f.quote(fixture,k,hp,ledger,path);if not ck(q.ok and q.view.fails==2 and f.commit(fixture,q.token,ledger,yes).ok,"old two failures retained with retired learning ticket"):done();return
	pay=shop.quote(fixture,hp);if not ck(pay.ok and shop.commit(fixture,pay.token,yes).ok,"replacement health book charged in fixture"):done();return
	q=st.quote(fixture,k,hp,path,ledger);if not ck(q.ok and st.commit(fixture,q.token,ledger,yes).ok,"replacement can learn fresh I"):done();return
	x=G.wallet(fixture,s);ck(not x.is_empty() and G.progress(x,u,hp)=={"rank":1,"fails":0} and x.used.size()==2 and fixture[F.A.KEY].rows[0].previous_fails==2,"pity never transferred but original payments are unchanged")
	var reward_p=JSON.parse_string(a_bytes.get_string_from_utf8()).profile;var subject=""
	for key in reward_p.pets:
		if reward_p.pets[key].has(C.FIELD):subject=key;break
	var ac=C.new()
	if not ck(subject!="" and ac.prepare(path) and ac.inspect(reward_p,subject,"66",ledger).claimed,"independent actual trained level-100 pet had already claimed point 66"):done();return
	q=f.quote(reward_p,subject,hp,ledger,path)
	if not ck(q.ok and f.commit(reward_p,q.token,ledger,yes).ok,"forget actual recorded level-one health on in-memory clone"):done();return
	var av=ac.inspect(reward_p,subject,"66",ledger)
	ck(av.ok and av.claimed and not av.learned and av.points==1 and not ac.preview(reward_p,subject,"66",ledger).ok,"kept original prize but won't award twice; archived source proof")
	ck(FileAccess.get_file_as_bytes(seed)==bytes and FileAccess.get_file_as_bytes(reward)==a_bytes,"both genuine source files remain byte-identical")
	done()
