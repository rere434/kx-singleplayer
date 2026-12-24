extends SceneTree
const R=preload("res://game/local_rebirth.gd")
const Book=preload("res://rules/rule_book.gd")
const Rank=preload("res://game/ascension_authority.gd")
const Rise=preload("res://game/local_ascension.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("REBIRTH_FAIL ",t)
	return v
func done():print("LOCAL_REBIRTH_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(v:Dictionary):
	var f=FileAccess.open(R.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func run():
	var src="";var path=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):src=a.trim_prefix("--asset-root=")
		if a.begins_with("--profile="):path=a.trim_prefix("--profile=")
	var raw=FileAccess.get_file_as_bytes(path);var p=JSON.parse_string(raw.get_string_from_utf8()).profile
	if not ck(Rank.status(p).phase=="failed" and Rank.status(p).record.waves.size()==5 and Rank.status(p).record.waves.back().result=="lose" and p.level==148 and p.wins==6 and not p.has(R.KEY),"genuine historical strict actual four wins then fifth defeat, no injected failure"):done();return
	var source=R.source_info(src,11)
	if not ck(not source.is_empty() and source.realize_hint==70 and source.rank_sha==Rank.status(p).record.source_sha and R.source_info("/nonexistent",11).is_empty(),"exact original row target hint and all source text proof"):done();return
	for target in [12,19,21,22,29,31,32,36]:
		ck(R.source_info(src,target).get("realize_hint")==70,"actual original rank"+str(target)+" hint not old 20")
	for target in [6,20,30,37,39,40]:
		ck(R.source_info(src,target).is_empty(),"undefined progression or invalid grade "+str(target)+" rejected")
	put({})
	ck(R.settings().target_level==70 and not R.settings().allow_local and not R.begin_candidate(p,src).ok and not R.locked(p),"strict default no original automatic recovery")
	var policy={"allow_local":true,"target_level":4,"xp_per_level":100,"xp_per_win":100}
	put(policy)
	var missing=p.duplicate(true);missing.erase(Rank.KEY);var wrong=p.duplicate(true);wrong[Rank.KEY].waves[-1].result="win"
	ck(not R.begin_candidate(missing,src).ok and not R.begin_candidate(wrong,src).ok and not R.begin_candidate(p,"/nonexistent").ok,"missing/forged/incorrect source actual failure never opens")
	var start=R.begin_candidate(p,src)
	if not ck(start.ok and R.transition_ok(p,start.profile,src),"true historical failure one detached source candidate without writing original"):done();return
	var active=start.profile;var a=R.status(active,src).active
	if not ck(R.locked(active) and a.level==1 and a.xp==0 and a.serial==1 and a.failed_record==p[Rank.KEY] and R.frozen_hash(active)==R.frozen_hash(p) and not R.begin_candidate(active,src).ok and not R.restore_candidate(active,src).ok,"exact authentic old profile frozen, independent level1, no early restore or double begin"):done();return
	var cold=JSON.parse_string(JSON.stringify(active));var cold_st=R.status(cold,src)
	if not ck(cold_st.ok,"numeric JSON round trip exact active seal"):
		print("REBIRTH_COLD_DIAG ",cold_st.get("message","")," frozen=",R.frozen_hash(cold)," expected=",a.frozen_sha," before=",R.frozen_hash(active));done();return
	var temp=R.temporary(active,a)
	ck(temp.created_role==p.created_role and temp.level==1 and temp.xp==0 and temp.pets.is_empty() and temp.inventory.is_empty() and temp.gold==0 and not temp.has("martial_lessons") and not temp.has("local_yuanying") and not temp.has("hero_training"),"temporary actual owner with no old equipment/pets/yuan/training or money")
	for key in ["level","gold","wins","local_yuanying","pets","inventory"]:
		var bad=active.duplicate(true)
		if bad[key] is Dictionary:bad[key]["detached_bad"]=1
		else:bad[key]=int(bad[key])+1
		ck(not R.status(bad,src).ok and not R.transition_ok(active,bad,src),"sealed old field "+key+" rejected")
	var wrong_owner=active.duplicate(true);wrong_owner.created_role.name="伪造";ck(not R.status(wrong_owner,src).ok,"owner changed rejected")
	var old=active.duplicate(true);old[R.KEY].active.level=4;ck(not R.status(old,src).ok and not R.restore_candidate(old,src).ok,"no hand-written temporary level threshold")
	put({"allow_local":false})
	ck(R.locked(active) and R.status(active,src).ok and not R.restore_candidate(active,src).ok and not R.new().begin_battle(src,null,active).ok,"turning policy strict never escapes from active body")
	put(policy)
	var book=Book.new();var cfg=book.setup()
	if not ck(cfg.ok,"actual local simulator rulebook prepared without a heavy renderer"):done();return
	var seen={}
	for i in 3:
		var plan=R.new();var q=plan.begin_battle(src,book,active)
		if not ck(q.ok,"source-verified actual isolated battle "+str(i+1)):print("REBIRTH_SOURCE_BEGIN ",q.get("message",""));done();return
		ck(q.sim.units.has("hero1") and not q.sim.units.has("pet1") and not q.sim.units.has("pet2") and q.sim.yuan_context.is_empty() and q.sim.battle_id=="" and q.sim.units.hero1.name==p.created_role.name and not plan.win_candidate(active).ok,"actual source body and no prior benefits/ordinary ticket or premature win")
		for turn in 800:
			if q.sim.result!="":break
			var step=q.sim.auto_step()
			if not step.ok:break
		if not ck(q.sim.result=="win" and q.sim.units.enemy1.hp==0 and q.sim.units.enemy2.hp==0,"true detached ordinary engine outcome, two exact source enemies, no outcome assignments"):print("REBIRTH_FAIL_SIM ",q.sim.result);done();return
		var won=plan.win_candidate(active)
		if not ck(won.ok and R.transition_ok(active,won.profile,src),"real source-only win candidate and exact narrow transaction"):print("REBIRTH_WIN_FAIL ",won.get("message",""));done();return
		var receipt=R.status(won.profile,src).active.battles.back()
		var forged=won.profile.duplicate(true);forged[R.KEY].active.battles.back().foes[0].body="monster_999";ck(not R.status(forged,src).ok,"tampered actual original source body invalidates entire win ticket")
		var forged_hp=won.profile.duplicate(true);forged_hp[R.KEY].active.battles.back().foes[0].max_hp=1;ck(not R.status(forged_hp,src).ok,"changed original source enemy HP receipt cannot claim same win")
		ck(not seen.has(receipt.ticket) and receipt.before_level==i+1 and receipt.after_level==i+2 and receipt.accepted==100 and receipt.foes.size()==2 and plan.win_candidate(active).profile[R.KEY].active.battles.back().ticket==receipt.ticket,"unique actual duplicate-preview stable receipt and actual level increments")
		seen[receipt.ticket]=true;plan.settled=true;ck(not plan.win_candidate(won.profile).ok and R.frozen_hash(won.profile)==R.frozen_hash(p),"old source untouched and no duplicate settlement")
		active=JSON.parse_string(JSON.stringify(won.profile))
		ck(R.status(active,src).ok,"cold serialized detached candidate "+str(i+1))
	var completed=R.restore_candidate(active,src)
	if not ck(completed.ok and R.transition_ok(active,completed.profile,src),"real isolated level1 to4 reached allows only lawful restore"):done();return
	var final=completed.profile;var old_profile=p.duplicate(true);old_profile.erase(Rank.KEY)
	var result=R.status(final,src)
	if not ck(not R.locked(final) and result.ok and result.history.size()==1 and result.history[0].failed_record==p[Rank.KEY] and result.history[0].battles.size()==3 and result.history[0].level==4 and R.frozen_hash(final)==R.digest(old_profile) and Rank.status(final).phase=="mortal" and Rank.status(final).rank==0 and not Rank.effective_status(final,src).ok and not R.restore_candidate(final,src).ok and not R.begin_candidate(final,src).ok,"actual previous rank0 only, no grants, whole previous property and genuine failure archived"):done();return
	ck(Rise.eligibility(final,src).eligible,"previous real player may lawfully retry actual nine waves, no auto upgrade")
	var invalid=final.duplicate(true);invalid.gold=int(final.gold)+1;ck(not R.transition_ok(active,invalid,src),"restore cannot add silver or unrelated possession")
	put({})
	ck(R.status(JSON.parse_string(JSON.stringify(final)),src).ok and not R.locked(final) and FileAccess.get_file_as_bytes(path)==raw,"strict reset after completion keeps archived true detached results and original seed bytes")
	done()
