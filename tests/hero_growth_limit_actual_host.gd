extends "res://tests/yuanying_host.gd"
const HeroCap=preload("res://game/hero_growth_limit.gd")
const XP=preload("res://game/experience_progression.gd")
var rows=[]
func finish():
	if failures.is_empty() and not trace.has("final"):ck(false,"complete actual owner cap route")
	if is_instance_valid(ui):ui.free()
	print("HERO_GROWTH_LIMIT_ACTUAL ",JSON.stringify({"passed":passed,"errors":failures,"actual":rows,"proof":trace,"home":OS.get_environment("HOME")}));quit(0 if failures.is_empty() else 1)
func put_config(path:String,value:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(value));f.close()
func confirm_button(b)->bool:
	if not is_instance_valid(b) or b.disabled:return false
	b.pressed.emit();return true
func battle(body:String)->bool:
	var pre=disk().profile
	if not ck(click("进入斗法") and await hero_turn(),"ordinary source fight opened with true player turn"):return false
	if body=="yuan":
		if not ck(click("辅助") and click("元婴参战") and ui.sim.yuan_active=="yuan","select actual independent Yuan body"):return false
	var snap=ui.sim.snapshot()
	var expected=Yuan.split(pre,snap,int(ui.book.values.reward_xp),external)
	var plan=pre.duplicate(true)
	var hv=XP.hero_preview(pre,int(expected.get("hero",0)),int(ui.book.values.level_xp))
	if not ck(expected.ok and Yuan.apply(plan,expected,int(ui.book.values.level_xp),external),"preview true source reward only, no write"):return false
	if not ck(await auto_win(),"genuine win via actual normal commands"):return false
	var after=disk().profile;var y=Yuan.status(after)
	if not ck(int(after.wins)==int(pre.wins)+1 and int(after.gold)==int(pre.gold)+72 and after.level==plan.level and after.xp==plan.xp and (not y.exists or (y.data.level==Yuan.status(plan).data.level and y.data.xp==Yuan.status(plan).data.xp)) and (not snap.has("yuanying") or ui.sim.yuan_active==body) and not ui.growth.claim_reward(after,ui.sim.snapshot()).ok,"actual persisted one reward matches independent cap/share, no duplicate"):return false
	rows.append({"body":body,"before_hero":pre.level,"before_yuan":Yuan.status(pre).get("data",{}).get("level",0),"hero":after.level,"yuan":y.get("data",{}).get("level",0),"hero_share":expected.hero,"hero_accepted":hv.accepted,"yuan_share":expected.yuan,"wins":after.wins,"silver":after.gold,"sha":FileAccess.get_sha256(SLOT)})
	print("HERO_CAP_ACTUAL_STEP ",JSON.stringify(rows.back()))
	return ck(click("返回地图"),"ordinary return after durable receipt")
func run():
	root.size=Vector2i(1280,800);var home=OS.get_environment("HOME").simplify_path()
	if not ck(home.get_file().begins_with("kx-hero-cap-actual-") and ProjectSettings.globalize_path(SLOT).begins_with(home+"/") and not FileAccess.file_exists(SLOT) and not FileAccess.file_exists(HeroCap.OVER) and HeroCap.limit()==250,"fresh isolated new profile, default source-supported hero ceiling"):finish();return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asset-root="):external=a.trim_prefix("--asset-root=")
	# Explicit accelerated local QA economy. No inserted level, XP, pet,
	# silver, skill, result, actor, or HP data. Default real formation gate 70.
	put_config("user://rules.local.json",{"initial_xp_curve":"flat","level_xp":1,"pet_level_xp":80,"reward_xp":80,"reward_gold":72})
	put_config("user://presentation.local.json",{"mode":"fast"})
	put_config(Yuan.OVERRIDE,{"level_xp":1,"hp":5000,"atk":600,"def":300})
	if not ck(await new_adventure() and not ui.profile.has(Yuan.KEY) and Yuan.policy().unlock_level==70 and int(ui.profile.level)<70 and int(ui.profile.wins)==0 and ui.profile.gold==0,"actual character creation at normal initial level and no gifts"):finish();return
	trace.initial={"level":ui.profile.level,"xp":ui.profile.xp,"wins":ui.profile.wins}
	if not await battle("hero"):finish();return
	if not ck(int(disk().profile.level)>=70 and int(disk().profile.level)<130,"first real normal victory earns actual Yuan level requirement"):finish();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("元婴"),"actual original equipment to Yuan tab"):finish();return
	var panel=pg()
	if not ck(panel!=null and click("凝结元婴") and panel.confirm.visible and confirm_button(panel.confirm.get_ok_button()),"real default eligibility, original source and separate confirmation"):finish();return
	await process_frame
	if not ck(Yuan.status(disk().profile).data.level==1 and Yuan.status(disk().profile).data.xp==0 and click("返回人物") and click("返回探索"),"actual Yuan initially level1/0XP, not gifted growth"):finish();return
	if not await battle("yuan") or not await battle("yuan"):finish();return
	if not ck(int(disk().profile.level)<170 and Yuan.status(disk().profile).data.level==130 and Yuan.level_cap(disk().profile,external)==130,"actual Yuan naturally reaches its current mortal cap while hero below170"):finish();return
	if not await battle("hero"):finish();return
	if not ck(int(disk().profile.level)>170 and int(disk().profile.level)<200 and Yuan.status(disk().profile).data.level==130,"actual ordinary hero continues past170 with fully capped Yuan"):finish();return
	if not await battle("hero"):finish();return
	var final=disk().profile
	if not ck(int(final.level)==250 and int(final.xp)==0 and Yuan.status(final).data.level==130 and int(final.wins)==5 and not preload("res://game/ascension_authority.gd").effective_status(final).ok,"actual ordinary XP crosses 200 and stops at independent local source-table limit, no bestowed ascension"):finish();return
	if not await battle("hero"):finish();return
	final=disk().profile
	if not ck(final.level==250 and final.xp==0 and Yuan.status(final).data.level==130 and final.wins==6 and rows.back().hero_share==0 and rows.back().yuan_share==0,"both actual full bodies still earn normal victory without exceeding level or XP cap"):finish();return
	if not ck(await reload_host() and int(ui.profile.level)==250 and Yuan.status(ui.profile).data.level==130 and ui.profile.wins==final.wins and ui.profile.xp==final.xp and HeroCap.limit()==250,"cold save retains both separate natural levels"):finish();return
	if not ck(click("幻兽与装备") and click("装备与战利品") and click("元婴") and pg()!=null and pg().status_label.text.contains("250/250") and pg().status_label.text.contains("130/130"),"actual separate ceilings visible together in original Yuan panel"):finish();return
	trace.final={"hero":ui.profile.level,"yuan":Yuan.status(ui.profile).data.level,"wins":ui.profile.wins,"gold":ui.profile.gold,"sha":FileAccess.get_sha256(SLOT),"qa_flat_step":1,"qa_reward":80}
	finish()
