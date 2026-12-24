extends SceneTree
const Rank=preload("res://game/ascension_authority.gd")
const Yuan=preload("res://game/yuan_ying.gd")
const GP=preload("res://game/god_power.gd")
const Rec=preload("res://game/heaven_ascension_record.gd")
const Later=preload("res://game/heaven_progress_record.gd")
const Token=preload("res://game/heaven_next_token_source.gd")
const Model=preload("res://game/heaven_later_ascension.gd")
const Points=preload("res://game/heaven_points.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Mall=preload("res://game/local_spirit_shop.gd")
var passed=0
var errors=[]
func _initialize():call_deferred("run")
func ck(v:bool,t:String)->bool:
	if v:passed+=1
	else:errors.append(t);printerr("HEAVEN_LATER_FAIL ",t)
	return v
func finish():print("HEAVEN_LATER_SOURCE_CONTROLLED ",JSON.stringify({"passed":passed,"errors":errors}));quit(0 if errors.is_empty() else 1)
func put(d:Dictionary):var f=FileAccess.open(Later.OVER,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
func run():
	var src="";var path=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--asset-root="):src=arg.trim_prefix("--asset-root=")
		if arg.begins_with("--profile="):path=arg.trim_prefix("--profile=")
	var bytes=FileAccess.get_file_as_bytes(path);var actual=JSON.parse_string(bytes.get_string_from_utf8()).profile
	var state=Rank.effective_status(actual,src)
	if not ck(state.ok and state.rank==21 and state.heaven_history.is_empty() and state.heaven_stage.is_empty() and Yuan.status(actual).data.level==172 and GP.authority(actual,src).cap==2358 and Points.status(actual,src).limit==5 and Points.status(actual,src).spent==5,"actual earlier genuine first heaven and spent five point ledger unchanged"):finish();return
	for r in range(21,30):
		var src_row=Rank.row_grade(src,r);var i=r-21
		ck(src_row.get("rank")==r and src_row.hero_req==172+2*i and src_row.yuan_req==172+2*i and src_row.name==Later.TITLES[i] and src_row.gp_limit==Later.CAPS[i] and src_row.heaven_points_limit==Later.POINTS[i] and src_row.points_limit==20 and src_row.raw_recovery==19+i and src_row.sha==state.source.sha,"exact original real heaven row "+str(r))
	ck(Rank.row_grade(src,20).is_empty() and Rank.row_grade(src,30).is_empty() and Rank.row_grade(src,31).get("hero_req")==190 and Rank.row_grade(src,37).is_empty(),"raw20/30/37 rejected; new original31 source visible without actual qualification")
	ck(Rank.training_cap(actual,src)==174 and Rank.training_cap(actual)==174 and Yuan.status(actual).data.level==172,"new next source growth cap only, no free level or rank")
	var token=Token.new();var m=Model.new()
	if not ck(token.prepare(src) and token.row.szName=="天仙渡劫盘" and token.row.uID=="2001995" and token.row.uEmoneyPrice=="980" and token.row.unContributionPrice=="0" and token.current(true) and Later.PRICE==200,"raw exact 2001995 item and documented independent guide200, no merchant invention"):finish();return
	ck(m.prepare(src).ok and not m.cfg.allow_local and m.context(actual).ok and m.context(actual).target.rank==22 and not m.token.preview(actual,"guide_contribution").ok,"strict original lock while source next visible")
	put({"allow_local":true})
	ck(not token.preview(actual,"guide_contribution").ok,"real existing172 before actual experience cannot pay for next")
	# Detachment for mathematical guards only. Never create fake nine wins or
	# a real earned grade, and never touch the existing actual player file.
	var p=actual.duplicate(true)
	if not ck(Yuan.apply(p,{"hero":0,"yuan":2000,"bound":true},100,src) and Yuan.status(p).data.level==174 and Rank.effective_status(p,src).rank==21,"controlled XP arithmetic next cap, no title"):finish();return
	var bad=p.duplicate(true);bad.local_yuanying.level=175
	ck(not Rank.effective_status(bad,src).ok and GP.authority(bad,src).is_empty(),"reject level above true rank next cap")
	var wallet=Credit.ledger(p);var spirits=Mall.ledger(p)
	ck(token.preview(p,"guide_contribution").ok and not token.preview(p,"source_spirit").ok,"true route guide 200 only; raw merchant item without shelf not sold")
	var q=token.buy(p,"guide_contribution")
	if not ck(q.ok,"controlled exact next payment with old real earned source ledger"):print("HEAVEN_LATER_BUY ",JSON.stringify(q));finish();return
	var after=q.profile;var r=after[Later.CURRENT];var c=Credit.ledger(after)
	ck(r.target==22 and r.yuan_level==174 and r.purchase.item==Later.TOKEN and r.purchase.currency=="guide_contribution" and r.purchase.price==200 and r.purchase.serial==0 and c.spent==wallet.spent+200 and c.earned==wallet.earned and Mall.ledger(after)==spirits and Later.amount(after)==Later.amount(p)+1 and after[Rec.KEY]==p[Rec.KEY],"controlled separate 200 next token, first original980 paid record unchanged")
	ck(not token.buy(after,"guide_contribution").ok and Rank.effective_status(after,src).rank==21 and not after.has(Later.KEY),"repeat purchase and fake completed rank blocked")
	m=Model.new()
	if not ck(m.prepare(src).ok and m.context(after).ok and m.verified_rosters.get("practice",[]).size()==6,"explicit genuine six local bodies and current stage source"):finish();return
	var u=m.use_token(after)
	if not ck(u.ok,"controlled candidate only actual exact consumed next token"):print("HEAVEN_LATER_USE ",JSON.stringify(u));finish();return
	ck(Later.amount(u.profile)==Later.amount(p) and u.profile[Later.CURRENT].phase=="ready" and u.profile[Later.CURRENT].consumed and not m.use_token(u.profile).ok and not m.ascend(u.profile).ok and Rank.effective_status(u.profile,src).rank==21,"single consume, no real nine wins no new title")
	bad=u.profile.duplicate(true);bad[Later.CURRENT].phase="pending"
	ck(not Rank.effective_status(bad,src).ok and GP.authority(bad,src).is_empty(),"pending without nine receipts cannot grant title")
	bad=u.profile.duplicate(true);bad[Later.CURRENT].target=23
	ck(not Rank.effective_status(bad,src).ok,"skip rank or use next higher source invalid")
	bad=u.profile.duplicate(true);bad[Later.CURRENT].purchase.price=980
	ck(not Rank.effective_status(bad,src).ok,"wrong original path price rejected")
	bad=u.profile.duplicate(true);bad[Later.KEY]={"schema":Later.SCHEMA,"owner":Yuan.owner(p),"source_sha":state.source.sha,"first_uid":p[Rec.KEY].purchase.uid,"stages":[]}
	ck(not Rank.effective_status(bad,src).ok,"invalid invented empty history cannot grant")
	put({"allow_local":true,"hp_step":0})
	var tweak=Model.new()
	if not ck(tweak.prepare(src).ok and tweak.context(u.profile).ok and tweak.retry_tune(u.profile).ok,"explicit only future still-unwon confirmed difficulty permitted"):finish();return
	var t=tweak.retry_tune(u.profile).profile
	var old=u.profile[Later.CURRENT].duplicate(true);var new=t[Later.CURRENT].duplicate(true);old.erase("policy");new.erase("policy")
	ck(old==new and t[Later.CURRENT].policy.hp_step==0 and t[Credit.KEY]==u.profile[Credit.KEY] and t[Rec.KEY]==u.profile[Rec.KEY] and t.local_yuanying==u.profile.local_yuanying and not tweak.ascend(t).ok,"retune does not modify real payment, consumed marker or history")
	put({"allow_local":false})
	var off=Model.new()
	ck(off.prepare(src).ok and off.context(t).ok and not off.use_token(t).ok and Rank.effective_status(actual,src).rank==21 and Points.status(actual,src).spent==5,"strict restore keeps actual old heaven + controlled stage frozen, no new purchase")
	ck(FileAccess.get_file_as_bytes(path)==bytes,"genuine previous first-heaven player file exactly unchanged")
	finish()
