extends "res://tests/heaven_actual_host.gd"
func finish():
	if failures.is_empty() and not result_log.has("final"):ck(false,"complete actual separate official contribution path")
	if is_instance_valid(ui):ui.free()
	print("HEAVEN_GUIDE_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"proof":result_log,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func run():
	root.size=Vector2i(1280,800);sid_=1;var h=OS.get_environment("HOME")
	if not ck(h.get_file().begins_with("kx-m78-heaven-guide-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(h+"/") and FileAccess.file_exists(SLOT),"only genuine old earlier stage19 archived file copy"):finish();return
	put("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put("user://presentation.local.json",{"mode":"fast"})
	put(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	put(Credit.OVER,{"local_contribution_per_ordinary_win":100})
	put(GP.OVER,{"recovery_per_action":100})
	put(HeavenRec.OVER,{"allow_local":true,"payment_mode":"original_either"})
	if not ck(await start_host(),"actual cold already genuine Earth19"):finish();return
	var p=disk().profile;original_level=int(p.level);original_xp=int(p.xp);result_log.start_sha=FileAccess.get_sha256(SLOT)
	if not ck(p.created_role.school_id==1 and Authority.effective_status(p,ui.source).rank==19 and Yuan.status(p).data.level==170 and not p.has(HeavenRec.KEY) and p.level==282 and p.xp==86,"genuine old prior nine Earth ascensions with actual earned existing contribution, no real heaven purchase yet"):finish();return
	if not await ordinary_training(172):finish();return
	var before=disk().profile;var credit=Credit.ledger(before);var spirit=Mall.ledger(before)
	if not ck(Credit.balance(credit)>=200 and Authority.effective_status(before,ui.source).rank==19 and Yuan.status(before).data.level==172 and await enter_heaven(),"actual one ordinary award earns Yuan172 and earned contribution, no rank jump"):finish();return
	var page=heaven_view()
	if not ck(page!=null and page.model.cfg.payment_mode=="original_either" and page.model.token.preview(ui.profile,"guide_contribution").ok and page.model.token.preview(ui.profile,"source_spirit").ok,"both verified original routes in actual resource UI"):finish();return
	if not ck(await choose_heaven("师门兑换飞升令（官网200贡献）"),"actual explicit guide exchange button and confirmation"):finish();return
	var after=disk().profile;var a=Credit.ledger(after);var r=after.get(HeavenRec.KEY,{})
	if not ck(r.get("phase")=="token" and r.purchase.currency=="guide_contribution" and r.purchase.price==200 and r.purchase.serial==0 and a.spent==credit.spent+200 and a.earned==credit.earned and Credit.balance(a)==Credit.balance(credit)-200 and Mall.ledger(after)==spirit and HeavenRec.amount(after)==HeavenRec.amount(before)+1 and after.gold==before.gold and Authority.effective_status(after,ui.source).rank==19 and after.wins==before.wins,"real actual guide 200 contribution and exact one item, no Spirit/ordinary/GP/rank side effect"):finish();return
	if not ck(not heaven_view().model.token.preview(ui.profile,"source_spirit").ok and not heaven_view().model.token.preview(ui.profile,"guide_contribution").ok and not heaven_view().model.ascend(ui.profile).ok,"actual second purchase any route or early ascension rejected"):finish();return
	result_log.purchase={"before":Credit.balance(credit),"after":Credit.balance(a),"earned":a.earned,"price":200,"item":HeavenRec.TOKEN,"actual_currency":r.purchase.currency,"spirit_unchanged":true,"rank":19}
	grade_save("m78-guide-token-paid")
	var sha=FileAccess.get_sha256(SLOT)
	put(HeavenRec.OVER,{"allow_local":false,"payment_mode":"original_either"})
	if not ck(await reload_host() and await enter_heaven() and FileAccess.get_file_as_bytes(SLOT).size()>0,"actual cold strict source local route disabled"):finish();return
	var final=disk().profile;var current=heaven_view().model
	if not ck(FileAccess.get_sha256(SLOT)==sha and current.context(final).state.record.phase=="token" and current.context(final).state.record.purchase.currency=="guide_contribution" and not current.use_token(final).ok and Authority.effective_status(final,ui.source).rank==19 and final[Credit.KEY]==after[Credit.KEY] and final[Mall.KEY]==after[Mall.KEY] and HeavenRec.amount(final)==1,"paid real official contribution receipt held unchanged through strict restore; no repeat prior nine waves"):finish();return
	result_log.final={"hero":final.level,"yuan":Yuan.status(final).data.level,"rank":19,"balance":Credit.balance(Credit.ledger(final)),"sha":sha}
	finish()
