extends SceneTree
## Read only: actual pre-payment and post-payment slot from the recorded host.
## Does not rerun a real purchase or full original asset/scene startup.
const R=preload("res://game/pet_tempering_receipts.gd")
const Hub=preload("res://game/pet_paradise.gd")
const Secret=preload("res://game/pet_expedition.gd")
const Stone=preload("res://game/pet_stone_ledger.gd")
const Forge=preload("res://game/pet_forging.gd")
const Battle=preload("res://game/pet_tempering_battle.gd")
const Rest=preload("res://game/local_rest.gd")
var passed=0;var failures=[]
func _initialize():call_deferred("run")
func ck(ok:bool,label:String)->bool:
	if ok:passed+=1
	else:failures.append(label)
	return ok
func end():
	print("PET_TEMPERING_COLD ",JSON.stringify({"passed":passed,"failed":failures}));quit(0 if failures.is_empty() else 1)
func run():
	var src="";var before="";var after=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--source="):src=a.trim_prefix("--source=")
		elif a.begins_with("--before="):before=a.trim_prefix("--before=")
		elif a.begins_with("--after="):after=a.trim_prefix("--after=")
	if not ck(FileAccess.file_exists(before) and FileAccess.file_exists(after),"two actual prior/post material slots"):end();return
	var sha0=FileAccess.get_sha256(before);var sha1=FileAccess.get_sha256(after)
	var p0=JSON.parse_string(FileAccess.get_file_as_string(before)).profile;var p1=JSON.parse_string(FileAccess.get_file_as_string(after)).profile
	var owner=Rest.owner(p1);var state=R.state(p1,owner);var ctx=R.context(src)
	if not ck(not state.is_empty() and state.data.receipts.size()==1 and ctx.rows.size()==124,"one real paid local receipt and true 124 source rows"):end();return
	var a=state.data.receipts[0];var h=Hub.shared(src)
	if not ck(h.stone_ready() and h.forging_ready(),"actual original material source models"):end();return
	var s0=h.stone_source.ledger(p0);var g0=h.forge_source.ledger(p0);var s1=h.stone_source.ledger(p1);var g1=h.forge_source.ledger(p1)
	if not ck(not s0.is_empty() and not g0.is_empty() and not s1.is_empty() and not g1.is_empty(),"cold old and new source-backed material accounts"):end();return
	ck(int(s0.money.stones.get("0",0))==2 and int(s1.money.stones.get("0",0))==0 and int(s1.money.stones.get("1",0))==1 and int(s1.money.stone_history.used["0"])==6 and p0[Stone.KEY]==p1[Stone.KEY],"actual independently conserved two original base stones")
	ck(g0.held.size()==1 and g1.held.is_empty() and g1.consumed.size()==1 and g1.consumed[0].uid==a.gear_uid and g1.consumed[0].item=="620031" and p0[Forge.KEY]==p1[Forge.KEY],"actual unique original picked forge consumed, historical receipt unchanged")
	ck(p0.pets.starter==p1.pets.starter and p0.pets.starter.total_stars==0 and p1.pets.starter.birth6.uid==a.pet_uid and not p0.has(R.KEY),"same original pet record, original ordinary zero, no old retrocredit")
	var enabled=Battle.plan(p1,ctx,true,src);var disabled=Battle.plan(p1,ctx,false,src)
	ck(enabled.has(a.pet_uid) and enabled[a.pet_uid]==a and disabled.is_empty(),"enable validates actual material history; disable suppresses only battle")
	var bad=p1.duplicate(true);bad[R.KEY].receipts[0].gear_grade=4
	ck(Battle.plan(bad,ctx,true,src).is_empty() and h.forge_source.ledger(bad).is_empty() and h.stone_source.ledger(bad).is_empty(),"corrupt UID/material proof fail closed")
	ck(FileAccess.get_sha256(before)==sha0 and FileAccess.get_sha256(after)==sha1,"both original test receipts remain read-only")
	end()
