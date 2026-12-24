extends "res://tests/cooking_host.gd"
## Real UI/CAS and real saved owner. Each isolated source archive is a different
## already-earned owner; no injected day/points, no original absent map claims.
const Rec=preload("res://game/active_practice_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
const Rank=preload("res://game/ascension_authority.gd")
var kind="special"
func finish():
	if failures.is_empty() and not measures.has("final"):ck(false,"actual terminal cold slot required")
	if is_instance_valid(ui):ui.free()
	print("ACTIVE_PRACTICE_ACTUAL ",JSON.stringify({"kind":kind,"passed":passed,"errors":failures,"result":measures,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func put_(path:String,v:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(v));f.close()
func cold_page()->bool:
	return click("资源台") and click("主动历练 · 特殊属性") and ui.screen=="active_practice" and practice_view()!=null
func enter_world_()->bool:
	for b in ui.body.find_children("*","Button",true,false):
		if b.text.begins_with("进入地图") and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit();await process_frame;await process_frame
			return ui.screen=="world"
	return false
func practice_view():return ui.body.find_child("ActivePracticePage",true,false)
func act_(caption:String)->bool:
	var pg=practice_view()
	if pg==null or not click(caption) or not pg.confirm.visible:return false
	pg.confirm.hide();pg.confirm.confirmed.emit();await process_frame;await process_frame
	return ui.screen=="active_practice"
func points_view():
	return find_script(ui.body,"hero_points_page.gd")
func find_script(n:Node,s:String):
	if n.get_script()!=null and str(n.get_script().resource_path).ends_with(s):return n
	for ch in n.get_children():
		var f=find_script(ch,s)
		if f!=null:return f
	return null
func press_(b)->bool:
	if b==null or not b.is_visible_in_tree() or b.disabled:return false
	b.pressed.emit();return true
func points_entry()->bool:return click("幻兽与装备") and click("装备与战利品") and click("人物配点") and points_view()!=null
func same_grade(a:Dictionary,b:Dictionary)->bool:
	for k in ["level","xp","wins","claimed","local_yuanying","local_ascension_v1","local_immortal_progress_v1","local_god_power_v1","local_immortal_attributes_v1","martial_lessons","created_role"]:
		if a.get(k)!=b.get(k):return false
	return Rank.effective_status(a,ui.source).rank==Rank.effective_status(b,ui.source).rank
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
	var home=OS.get_environment("HOME").simplify_path();var src=OS.get_environment("KX_REAL_PRACTICE_PROFILE")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kind="):kind=a.trim_prefix("--kind=")
	if not ck(home.get_file().begins_with("kx-m81-practice-actual-") and ProjectSettings.globalize_path(SLOT).simplify_path().begins_with(home+"/") and FileAccess.file_exists(SLOT) and FileAccess.file_exists(src) and FileAccess.get_sha256(src)==FileAccess.get_sha256(SLOT) and kind in ["special","free"],"exact genuine pre-existing archived owner; isolated local save"):finish();return
	put_("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":100,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put_("user://presentation.local.json",{"mode":"fast"});put_(Credit.OVER,{"local_contribution_per_ordinary_win":100})
	put_(Rec.OVER,{});fixture_opts({"time_divisor":35})
	if not ck(await start_host(),"actual read-only source scan and cold prior earned role in normal world"):finish();return
	var initial=disk().profile;var starting_sha=FileAccess.get_sha256(SLOT);var source_wallet=Credit.ledger(initial);var wallet=Credit.balance(source_wallet)
	if not ck(Rank.effective_status(initial,ui.source).rank==19 and initial.created_role.school_id==(3 if kind=="special" else 1) and not initial.has(Rec.KEY) and wallet>=50 and not initial.has(Kitchen.KEY),"actual distinct original grade19, historically earned credit and no prior practice or cook gift"):finish();return
	if not ck(cold_page() and practice_view().model.context(ui.profile).ok and not click("师门兑换乾元珠（50贡献）") and FileAccess.get_sha256(SLOT)==starting_sha,"strict default actual page locks absent original task/rebirth, no payment"):finish();return
	if kind=="free":
		if not ck(click("返回资源台") and await enter_world_() and points_entry(),"actual world equipment point page to choose manual"):finish();return
		var pt=points_view();pt.modes.select(1);pt.modes.item_selected.emit(1)
		if not ck(press_(pt.advance) and press_(pt.advance) and points_view().live.mode=="manual" and disk().profile.hero_training.mode=="manual","real confirm manual projection before earning independent free point"):finish();return
		if not ck(click("返回人物装备") and click("返回探索") and cold_page(),"normal resource navigation after saved manual"):finish();return
	put_(Rec.OVER,{"allow_local":true})
	if not ck(click("返回资源台") and click("主动历练 · 特殊属性"),"explicit isolated policy allows local equivalent; original stage still not asserted"):finish();return
	var before=disk().profile;var before_points=ui.book.hero_training.status(before);var model=practice_view().model;var original_inventory=before.inventory.duplicate(true);var original_amount=Rec.amount(before,"2011869")
	if not ck(model.context(before).local_allowed and model.preview_buy(before,"earth").ok and not model.preview_buy(before,"heaven").ok and not model.preview_buy(before,"golden").ok and before_points.ok,"true allowed route Earth only, no free 50/100 or higher reward"):finish();return
	if not ck(await act_("师门兑换乾元珠（50贡献）"),"actual paid quote and confirmed original material50"):finish();return
	var bought=disk().profile;var bought_state=Rec.status(bought);var pay=bought_state.record.active
	if not ck(bought_state.ok and bought_state.free==0 and bought_state.special==0 and bought_state.potential==0 and pay.item=="2011869" and pay.price==50 and pay.currency=="guide_contribution" and pay.claim_count==before.claimed.size() and Rec.amount(bought,"2011869")==original_amount+1 and Credit.balance(Credit.ledger(bought))==wallet-50 and Credit.ledger(bought).earned==source_wallet.earned and same_grade(before,bought) and bought.gold==before.gold,"actual material and unique paid receipt; no points until consume, correct old balance and rank"):finish();return
	if not ck(not model.preview_buy(bought,"earth").ok and not model.preview_claim(bought,"potential").ok,"duplicate or wrong choice refused before consume"):finish();return
	var name_="特殊属性点" if kind=="special" else "自由点"
	if not ck(await act_("确认化劫 · 领取1"+name_),"actual visible independent local claim and one unique original item"):finish();return
	var claimed=disk().profile;var state=Rec.status(claimed)
	if not ck(state.ok and state[kind]==1 and state["free" if kind=="special" else "special"]==0 and state.potential==0 and state.record.active.is_empty() and state.record.history.size()==1 and state.record.history[0].purchase.uid==pay.uid and state.last_day==Rec.day(int(Time.get_unix_time_from_system()),480) and claimed.inventory==original_inventory and Rec.amount(claimed,"2011869")==original_amount and same_grade(before,claimed) and claimed.gold==before.gold and Credit.ledger(claimed)==Credit.ledger(bought),"real same day receipt, one material consumed, exactly one named point, unchanged old level/rank/gold/wins"):finish();return
	if not ck(not practice_view().model.preview_buy(claimed,"earth").ok and not practice_view().model.preview_claim(claimed,kind).ok and not click("师门兑换乾元珠（50贡献）"),"no same original actor same real day repeat, no new charge/point"):finish();return
	measures={"initial_sha":starting_sha,"owner":initial.created_role,"before_credit":wallet,"after_credit":wallet-50,"day":state.last_day,"original_item":"2011869","purchase_uid":pay.uid,"rank":19}
	if kind=="special":
		var pg=practice_view();pg.controls[5].value=1
		if not ck(await act_("确认真实特殊属性分配"),"actual UI assigns exactly one earned point into original 悟性"):finish();return
		var p=disk().profile;var a=Rec.status(p)
		if not ck(a.ok and a.special==1 and a.reserve==0 and a.allocated[5]==1 and a.allocated_total==1 and Rec.cooking_score(p)==1 and ui.book.hero_training.status(p)==before_points and same_grade(before,p),"actual special point not mixed into Hero/Earth/Heaven/Potential"):finish();return
		if not ck(click("返回资源台") and await enter_world_() and choose_map("5topure05-01"),"actual cave with legal local cooking station"):finish();return
		var k=await kitchen()
		if not ck(k!=null and k.loaded and await go_to(k),"actual reachable stove and native recipe catalog"):finish();return
		if not ck(select_recipe(k,1,"1001") and click("学习菜谱") and click("开始烹饪") and await await_finish(k) and click("出锅领取"),"actual timed flour from paid source ingredients"):finish();return
		var flour=disk().profile
		if not ck(flour.inventory.get("4240020",0)==1 and flour.singleplayer_cooking.profession_xp==100 and flour.singleplayer_cooking.plates.is_empty(),"flour original100 profession XP, not a plate or bonus"):finish();return
		if not ck(select_recipe(k,8,"8005") and click("学习菜谱") and click("开始烹饪") and await await_finish(k) and click("出锅领取"),"actual paid recipe transforms real first flour into exact source dish"):finish();return
		var dish=disk().profile;var plates=dish.singleplayer_cooking.plates
		if not ck(plates.size()==1 and plates[0].item=="4251020" and plates[0].practice_score_bonus==1 and dish.inventory.get("4251020",0)==1 and dish.singleplayer_cooking.profession_xp==240 and dish.singleplayer_cooking.cuisine_xp["8"]==140 and k.food.item_count==1 and k.food.get_item_text(0).contains("评分增量+1") and Rec.cooking_score(dish)==1 and same_grade(before,dish),"actual served original dish +1 score component only; source profession XP unchanged, explicit UI"):finish();return
		measures.plate=plates[0];measures.cook_xp=dish.singleplayer_cooking.profession_xp
		k.close();await process_frame
	else:
		if not ck(click("返回资源台") and await enter_world_() and points_entry(),"actual return to original basic five-dimension points"):finish();return
		var pt=points_view()
		if not ck(pt.live.mode=="manual" and pt.live.practice_points==1 and pt.live.reserve==int(before_points.reserve)+1 and pt.live.earned==int(before_points.earned)+1 and pt.earned.text.contains("历练 +1"),"earned separate historical free point appears as actual manual reserve"):finish();return
		var target=int(pt.live.alloc[2])+1
		if not ck(press_(pt.buttons_plus[2]) and press_(pt.advance) and press_(pt.advance),"actual preview/confirm original attack allocation"):finish();return
		var p=disk().profile;var s=ui.book.hero_training.status(p)
		if not ck(p.hero_training.practice_points==1 and s.practice_points==1 and int(s.alloc[2])==target and s.reserve==before_points.reserve and s.earned==int(before_points.earned)+1 and Rec.cooking_score(p)==0 and same_grade(before,p),"one true free point physically saved; no other rank or special increase"):finish();return
		measures.hero_points={"before":before_points.earned,"after":s.earned,"attack_alloc":s.alloc[2],"free_reserve":s.reserve}
	var terminal=disk().profile;var sha=FileAccess.get_sha256(SLOT);put_(Rec.OVER,{"allow_local":false})
	if not ck(await reload_host() and cold_page(),"actual cold restart with strict local switch restored"):finish();return
	var final=disk().profile;var verified=Rec.status(final)
	if not ck(FileAccess.get_sha256(SLOT)==sha and FileAccess.get_sha256(src)==starting_sha and verified.ok and verified[kind]==1 and not practice_view().model.context(final).local_allowed and not practice_view().model.preview_buy(final,"earth").ok and final==terminal and same_grade(before,final),"actual final bytes unchanged, original seed bytes unchanged and strict cold locks new local equivalent"):finish();return
	if kind=="special":
		var logic=Kitchen.new()
		if not ck(logic.prepare(ui.source) and logic.ledger(final).plates[0].practice_score_bonus==1 and Rec.cooking_score(final)==1,"actual cooked score and original allocated point cold read"):finish();return
	else:
		if not ck(ui.book.hero_training.status(final).practice_points==1 and final.hero_training.practice_points==1,"actual manual free projection survives cold strict restore"):finish();return
	measures.final={"sha":sha,"record":verified.record,"credit":Credit.balance(Credit.ledger(final)),"hero":final.level,"wins":final.wins}
	finish()
