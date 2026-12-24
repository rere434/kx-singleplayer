extends SceneTree
const A=preload("res://game/pet_skill_achievements.gd")
const Birth=preload("res://game/pet_birth_stats.gd")
var n=0;var failed=[]
func check(v:bool,msg:String)->bool:
	if v:n+=1
	else:failed.append(msg);push_error(msg)
	return v
func end():
	print("PET_SKILL_ACHIEVEMENTS_RULES ",n,"/",n+failed.size()," ",failed);quit(0 if failed.is_empty() else 1)
func _initialize():
	var path="";var saved=""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--asset-root="):path=x.trim_prefix("--asset-root=")
		if x.begins_with("--seed="):saved=x.trim_prefix("--seed=")
	if not check(path.is_absolute_path() and FileAccess.file_exists(saved),"local client and real two-book save"):end();return
	var bytes=FileAccess.get_file_as_bytes(saved);var src=JSON.parse_string(bytes.get_string_from_utf8()).profile;var api=A.new();var l=Birth.new();l.open(path)
	if not check(api.prepare(path) and api.rows.size()==4 and api.current(true),"original four rows, independently corroborating UI text, exact skill-book IDs"):print(api.why);end();return
	if not check(src.level==193 and src.pets.starter.level==8 and not src.pets.starter.has(A.FIELD),"genuine output from previous ordinary win, no achievement issued"):end();return
	for id in ["66","67"]:
		var v=api.inspect(src,"starter",id,l)
		if not check(v.ok and v.learned and not v.ready and v.row.level==100 and v.points==0 and v.message.contains("92"),"real Lv8 pet is short 92 even with Lv193 owner"):print(v);end();return
		check(not api.preview(src,"starter",id,l).ok,"preview cannot issue early")
	var fixture=src.duplicate(true);fixture.pets.starter.level=99
	check(not api.inspect(fixture,"starter","66",l).ready,"99 boundary remains locked (controlled)")
	fixture.pets.starter.level=100
	check(api.inspect(fixture,"starter","66",l).ready and api.inspect(fixture,"starter","67",l).ready,"100 and true learned IDs eligible (controlled in memory)")
	var stale=api.preview(fixture,"starter","66",l);fixture.gold+=1
	check(not api.submit(fixture,stale.token,l,func(_v):return {"ok":true}).ok and not fixture.pets.starter.has(A.FIELD),"stale snapshot declines");fixture.gold-=1
	var before=fixture.duplicate(true)
	for id in ["66","67"]:
		var v=api.preview(fixture,"starter",id,l);if not check(v.ok,"explicit valid preview "+id):end();return
		check(not api.submit(fixture,v.token,l,func(_v):return {"ok":false}).ok and not api.inspect(fixture,"starter",id,l).claimed,"failed writer grants nothing")
		v=api.preview(fixture,"starter",id,l)
		check(api.submit(fixture,v.token,l,func(_v):return {"ok":true}).ok,"controlled once-only submit "+id)
		check(not api.submit(fixture,v.token,l,func(_v):return {"ok":true}).ok and not api.preview(fixture,"starter",id,l).ok,"no replay/requote")
	var cold=JSON.parse_string(JSON.stringify(fixture));var summary=api.reserve(cold.pets.starter);check(summary.points==2 and summary.claims.size()==2 and summary.uid==src.pets.starter.birth6.uid,"controlled cold two separate +1 receipts, same real UID")
	var copy_=cold.duplicate(true);copy_.pets.starter.erase(A.FIELD);check(copy_==JSON.parse_string(JSON.stringify(before)),"no unapproved automatic stats/spend/birth/actor-achievement mutation")
	cold.pets.starter[A.FIELD].points=1;check(api.reserve(cold.pets.starter).is_empty(),"unbalanced reserve fails closed")
	cold=fixture.duplicate(true);cold.pets.starter[A.FIELD].uid="foreign";check(not api.inspect(cold,"starter","66",l).ok,"wrong individual receipt rejected")
	cold=fixture.duplicate(true);cold.pets.starter[A.FIELD].claims["66"].book_ticket=cold.pets.starter[A.FIELD].claims["67"].book_ticket;check(not api.inspect(cold,"starter","66",l).ok,"crossed article payments rejected")
	check(FileAccess.get_file_as_bytes(saved)==bytes and not src.pets.starter.has(A.FIELD),"actual low-level save was read only, no fabricated positive receipt")
	end()
