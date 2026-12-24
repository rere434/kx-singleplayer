extends "res://app/heaven_ascension_page.gd"
## Source-inspired local entry for actual rank transitions only. No fake NPC
## positions, original server level map or remaining stage counts are drawn.
const Later=preload("res://game/heaven_progress_record.gd")
const Credit=preload("res://game/equipment_seal_credit.gd")
func setup(m,p:Dictionary,w:Callable):
	name="HeavenLaterPage";model=m;profile=p;writer=w;add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"天仙后阶 · 独立九战",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回天仙",func():back_requested.emit())
	status=label_(self,"官方后8阶每次双等级+2，原盘一次消耗、九场；原服务器编队未证，默认严格不开放。")
	confirm=ConfirmationDialog.new();confirm.name="HeavenLaterActionConfirm";add_child(confirm);confirm.confirmed.connect(_commit);confirm.canceled.connect(func():pending={})
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;add_child(sc)
	var area=VBoxContainer.new();area.size_flags_horizontal=SIZE_EXPAND_FILL;area.add_theme_constant_override("separation",8);sc.add_child(area)
	var c=model.context(p)
	if not c.ok:status.text=c.message;return
	label_(area,"当前真实 %s（原%d） · 下一 %s（原%d）"%[c.rank.source.name,c.rank.rank,c.target.name,c.target.rank],20)
	label_(area,"人物 %d / %d　元婴 %d / %d · 新神力上限%d（回复原列%d） · 累计天仙次数%d"%[c.hero_level,c.target.hero_req,c.yuan_level,c.target.yuan_req,c.target.gp_limit,c.target.raw_recovery,c.target.heaven_points_limit],18)
	label_(area,"原天仙渡劫盘2001995：官方师门兑换200贡献。原物表价980灵石但当前样本无准确商城货架，本机不凭猜测新增。原地图与师门兑换完整界面缺，当前独立入口，仅确认真正原物一次。")
	var source_icon=model.item_icons.get(Later.TOKEN,{}).get("texture",null)
	if source_icon!=null:
		var pic=TextureRect.new();pic.texture=source_icon;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.custom_minimum_size=Vector2(54,54);pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.size_flags_horizontal=SIZE_SHRINK_BEGIN;area.add_child(pic)
	else:label_(area,"原2001995图标缺实际DDS则只显示原物名，不借图。")
	if not model.cfg.allow_local:
		status.text="严格原链默认锁。需在开发参数 heaven_progress 中明确允许本机替代；已有真实后阶历史和已付原盘保留。"
		return
	if not c.roster_ready:
		status.text="至少六种真实原身体未齐，本页不收银或贡献。"
		return
	var eligibility=model.token.eligibility(p,model.cfg)
	if not eligibility.ok:status.text=eligibility.message;return
	label_(area,"未来独立本机九场：敌人数 "+str(model.cfg.counts)+" / 雷 "+str(model.cfg.lightning)+" / 波间 "+str(model.cfg.between_waves)+"。未当作官服场景和难度。")
	if not c.state.exists:
		status.text="下一步：以实际200师门贡献兑换本轮原盘。只购买、尚未授阶。";var wallet=Credit.ledger(p);var balance=Credit.balance(wallet) if not wallet.is_empty() else -1
		label_(area,"目前实际师门贡献 %d；官网明证兑换200。" %balance,18)
		var b=button_(area,"师门兑换天仙渡劫盘（官网200贡献）",func():ask("buy","确认实际扣200已赚师门贡献，获得当前第%d阶唯一原盘且保存；只购不授仙阶。"%c.target.rank,{},"guide_contribution"));b.name="HeavenLaterBuy";var quote=model.token.preview(p,"guide_contribution",false);b.disabled=not quote.ok;b.tooltip_text=str(quote.get("message",""))
		return
	var record=c.state.record
	if record.policy!=model.cfg:
		status.text="购得本轮原盘时冻结的政策与当前不同；保留实际付款和原盘。"
		var retry=model.retry_tune(p)
		if retry.ok:button_(area,"确认仅调整未胜后阶九场难度",func():ask("retune",retry.message))
		return
	label_(area,"本轮实际已付200师门贡献，原盘唯一收据。当前：%s"%record.phase)
	match record.phase:
		"token":
			status.text="下一步：消耗本轮已付原盘一次（尚未晋升）。"
			var b=button_(area,"使用本轮实际天仙渡劫盘",func():ask("use","确实扣本轮实际取得的原盘一次？无新仙阶及奖励。"));b.name="HeavenLaterUse"
		"ready":
			status.text="下一步：本轮原盘已消费，明确开始独立九战。失败/离开不授阶。"
			var b=button_(area,"开始本机天仙后阶九战",func():ask("start","由真实本人和已有幻兽挑战本机九场原种替代；失败/离开不可获得原新阶，普通奖励不发。"));b.name="HeavenLaterStart"
		"pending":
			status.text="下一步：真实九胜已保存，明确确认本轮天仙晋升。"
			var b=button_(area,"确认本轮天仙晋升",func():ask("ascend","已实际保存本轮九胜，确认原%d：%s，保留真GP收支、已付原盘、旧地仙20次数和既有已分天仙次数。"%[c.target.rank,c.target.name]));b.name="HeavenLaterAscend"
		"failed":status.text="已实际失败锁定；原转世/雪魄冰晶奖励仍缺，不授仙阶。可在资源台查看独立本机兵解恢复（默认关）。"
func _commit():
	if pending.get("op")!="retune":super._commit();return
	if pending.is_empty() or profile!=pending.snapshot or not writer.is_valid():pending={};status.text="确认已过期，不写。";return
	pending={}
	var r=model.retry_tune(profile)
	if not r.get("ok",false):status.text=str(r.get("message","后阶未就绪，不写。"));return
	var ack=writer.call(r.profile)
	if not ack is Dictionary or not ack.get("ok",false):status.text="实际存档写入失败，原已付盘及真记录不变。";return
	profile.clear();profile.merge(r.profile,true);status.text=r.message;refresh_requested.emit()
