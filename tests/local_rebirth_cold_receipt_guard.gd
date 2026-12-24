extends SceneTree
## Read-only final independent assertion on the genuine prior strict failure
## and actual restored slot. No gameplay replay, state assignment or files.
const R=preload("res://game/local_rebirth.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Rise=preload("res://game/local_ascension.gd")
var n=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String):
	if v:n+=1
	else:errors.append(t)
func run():
	var src="";var file="";var old=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):file=a.trim_prefix("--profile=")
		if a.begins_with("--original="):old=a.trim_prefix("--original=")
	var b=FileAccess.get_file_as_bytes(old);var f=FileAccess.get_file_as_bytes(file)
	var initial=JSON.parse_string(b.get_string_from_utf8()).profile;var terminal=JSON.parse_string(f.get_string_from_utf8()).profile
	var before=Rank.status(initial);var after=Rank.status(terminal);var s=R.status(terminal,src)
	ck(before.ok and before.phase=="failed" and before.record.waves.size()==5 and before.record.waves.back().result=="lose","genuine historic strict first failure")
	ck(s.ok and s.active.is_empty() and not R.locked(terminal) and s.history.size()==1,"same true cold owner, independent complete recovery only")
	if s.ok and s.history.size()==1:
		var a=s.history[0];var original=initial.duplicate(true);original.erase(Rank.KEY)
		ck(a.failed_record==before.record and a.frozen_sha==R.frozen_hash(initial) and R.digest(a.source)==R.digest(R.source_info(src,11)),"actual source and full old failure proof")
		ck(R.frozen_hash(terminal)==R.digest(original),"all previous property/reward/levels byte-meaning same except reset old failure gate")
		ck(a.policy.target_level==4 and a.policy.xp_per_level==100 and a.policy.xp_per_win==100 and a.level==4 and a.xp==0 and a.battles.size()==3,"actual isolated short three-wave policy explicitly not source70 proof")
		var unique={}
		for i in a.battles.size():
			var r=a.battles[i]
			ck(r.seq==i+1 and r.before_level==i+1 and r.after_level==i+2 and r.accepted==100 and r.result=="win" and r.ticket==R.ticket(a.failure_uid,r) and not unique.has(r.ticket),"actual unique direct original temporary win "+str(i+1))
			unique[r.ticket]=true
			ck(r.foes.size()==2 and r.foes[0].monster=="10033" and r.foes[0].type=="100110" and r.foes[0].body=="monster_400" and r.foes[0].hp==0 and r.foes[1].monster=="10007" and r.foes[1].type=="401800" and r.foes[1].body=="monster_480" and r.foes[1].hp==0,"actual source two full defeated bodies "+str(i+1))
	ck(after.ok and after.phase=="mortal" and after.rank==0 and not Rank.effective_status(terminal,src).ok and Rise.eligibility(terminal,src).eligible,"old mortal can retry but no promotion")
	ck(terminal.level==148 and terminal.local_yuanying.level==130 and terminal.gold==432 and terminal.wins==6 and not terminal.has("local_god_power_v1") and terminal.pets==initial.pets and terminal.inventory==initial.inventory,"actual old 148/130/432/6 and earned property intact; no GP")
	ck(not R.settings().allow_local and not R.begin_candidate(terminal,src).ok and not R.restore_candidate(terminal,src).ok,"strict off no additional recovery or claims")
	ck(FileAccess.get_file_as_bytes(old)==b and FileAccess.get_file_as_bytes(file)==f,"both real archived slots untouched")
	print("LOCAL_REBIRTH_COLD_RECEIPTS ",JSON.stringify({"passed":n,"errors":errors,"original_sha":FileAccess.get_sha256(old),"final_sha":FileAccess.get_sha256(file)}));quit(0 if errors.is_empty() else 1)
