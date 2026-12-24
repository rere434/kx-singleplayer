extends SceneTree
const N=preload("res://game/pet_nickname.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var pass_=0;var bad=[];var writes=0
func ck(v:bool,label:String)->bool:
	if v:pass_+=1
	else:bad.append(label);push_error(label)
	return v
func nowrite(_p):return {"ok":false}
func success(_p):writes+=1;return {"ok":true}
func done():
	print("PET_NICKNAME_RULES ",pass_,"/",pass_+bad.size()," ",bad);quit(0 if bad.is_empty() else 1)
func _initialize():
	var rootp="";var filename=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):rootp=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--seed="):filename=arg.trim_prefix("--seed=")
	if not ck(rootp.is_absolute_path() and filename.is_absolute_path() and FileAccess.file_exists(filename) and OS.get_environment("HOME").get_file().begins_with("kx-name-rules-"),"private genuine read-only source and isolated HOME"):done();return
	var p=JSON.parse_string(FileAccess.get_file_as_string(filename)).profile;var original:Dictionary=p.duplicate(true)
	var l=Birth.new();l.open(rootp);var a="hatched_10";var b="hatched_11";var true_a=N.subject(p,a,l);var true_b=N.subject(p,b,l);var rawgold=int(p.gold);var api=N.new()
	if not ck(true_a.ok and true_b.ok and true_a.uid!=true_b.uid and true_a.species=="雪猿" and true_a.species==true_b.species,"two genuinely owned, distinct hatch receipts of same original species"):print(true_a," ",true_b);done();return
	ck(N.settings({"max_characters":0}).is_empty() and N.settings({"ordinary_fee":-1}).is_empty() and N.settings({"x":1}).is_empty() and N.settings().ordinary_fee==0,"source-unproved fee free by default, invalid settings fail")
	for s in ["","   ","../雪猿","雪/猿","白\\雪","坏\n名","A\u202E反转","<b>","-.","　　　　　　　　"]:
		ck(not N.approved(s,12),"reject unsafe or empty "+str(s.unicode_at(0) if s!="" else 0))
	ck(N.approved("云间小白",12) and N.approved("Mao-2",5) and not N.approved("六个汉字有点长",6),"local multilingual whitelist and limit")
	var q=api.quote(p,a,"云间小白",false,l)
	ck(q.ok and p==original and q.fee==0 and q.uid==true_a.uid,"preview charges nothing, wrong sibling not targeted")
	api.cancel();ck(not api.commit(p,q.token,l,success).ok and p==original and writes==0,"cancel prevents stale confirmation")
	q=api.quote(p,a,"云间小白",false,l);ck(not api.commit(p,q.token,l,nowrite).ok and p==original and writes==0,"failed disk writer no fee or rename")
	q=api.quote(p,a,"云间小白",false,l);var ok=api.commit(p,q.token,l,success)
	ck(ok.ok and writes==1 and N.display(p.pets[a])=="云间小白" and N.display(p.pets[b])=="雪猿" and p.gold==rawgold,"only nominated birth gets a nickname")
	var copy=p.duplicate(true);copy.pets[a].erase(N.FIELD)
	ck(copy==original and not api.commit(p,q.token,l,success).ok and writes==1,"entire unmodified raw original plus one metadata record, no replay")
	var cold=JSON.parse_string(JSON.stringify(p))
	ck(N.display(cold.pets[a])=="云间小白" and N.subject(cold,a,l).ok and cold.pets[a].birth6==original.pets[a].birth6,"cold fingerprint, identities, original initial stats preserved")
	var inherited=cold.pets[a].duplicate(true);inherited.birth6.uid=true_b.uid
	ck(N.display(inherited)=="雪猿" and N.known(inherited).is_empty(),"cannot lend alias to another birth from same species")
	var taken=cold.duplicate(true);taken.pets["duplicated"]=taken.pets[a].duplicate(true)
	ck(not N.subject(taken,a,l).ok,"ambiguous or duplicated ownership rejected before commit")
	q=api.quote(p,a,"下一次",false,l);p.pets[b].level=int(p.pets[b].level)+1
	ck(not api.commit(p,q.token,l,success).ok and N.display(p.pets[a])=="云间小白","changed roster/state invalidates pending write")
	p=cold.duplicate(true);var f=FileAccess.open(N.LOCAL,FileAccess.WRITE);f.store_string('{"ordinary_fee":7}');f.close()
	q=api.quote(p,a,"",true,l)
	ck(q.ok and q.fee==7 and api.commit(p,q.token,l,success).ok and p.gold==rawgold-7 and N.display(p.pets[a])=="雪猿" and int(N.known(p.pets[a]).seq)==2,"reset charges explicit override exactly once retains UID and sequence")
	var enough=api.quote(p,a,"再相见",false,l);var f2=FileAccess.open(N.LOCAL,FileAccess.WRITE);f2.store_string('{"ordinary_fee":8}');f2.close()
	ck(enough.ok and not api.commit(p,enough.token,l,success).ok and p.gold==rawgold-7,"option change between quote and confirmation cannot change purchase")
	done()
