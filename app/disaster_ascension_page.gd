extends VBoxContainer
signal start_requested(mode:String)
signal ascend_requested
signal advanced_requested
signal back_requested
const Rise=preload("res://game/local_ascension.gd")
const Yuan=preload("res://game/yuan_ying.gd")
var plan=Rise.new()
var status:Label
var confirmation:ConfirmationDialog
var choice=""
func label_(parent:Node,t:String,sz:int=15)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func button_(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=36;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(cb);parent.add_child(b);return b
func setup(base:String,p:Dictionary):
	name="FormalLocalAscensionPage";size_flags_horizontal=SIZE_EXPAND_FILL;add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top)
	var tex=Yuan.texture(base,"data/interface/main/acrossbtnnormal.dds",true)
	if tex!=null:
		var icon=TextureRect.new();icon.texture=tex;icon.custom_minimum_size=Vector2(42,42);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;top.add_child(icon)
	var title=label_(top,"飞升 · 本机九阵晋升",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回资源台",func():back_requested.emit())
	status=label_(self,"九场真实获胜 → 本机待飞升 → 再确认飞升。不会领取普通胜利、经验、银两、装备或原服资格。")
	var e=Rise.eligibility(p,base)
	var intro=label_(self,"");intro.add_theme_color_override("font_color",Color("#ffd5a8"))
	var actions=HFlowContainer.new();add_child(actions)
	var original=button_(actions,"原候选 · 本机晋升挑战",func():ask("original"));original.name="FormalOriginalAscension"
	var replace=button_(actions,"原种替代 · 本机晋升挑战",func():ask("practice"));replace.name="FormalReplacementAscension"
	var ascend=button_(actions,"确认本机飞升",func():ask("ascend"));ascend.name="ConfirmLocalAscension"
	original.disabled=true;replace.disabled=true;ascend.disabled=true
	confirmation=ConfirmationDialog.new();confirmation.name="ConfirmFormalAscensionAction";add_child(confirmation);confirmation.confirmed.connect(func():
		if choice=="ascend":ascend_requested.emit()
		else:start_requested.emit(choice))
	var report=TextEdit.new();report.name="LocalAscensionSourceReport";report.editable=false;report.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;report.size_flags_vertical=SIZE_EXPAND_FILL;report.size_flags_horizontal=SIZE_EXPAND_FILL;report.custom_minimum_size.y=190;add_child(report)
	if not e.ok:
		status.text=e.message;intro.text="正式天劫原版服务器链及原完整地图仍未复刻。";return
	intro.text="人物%d/130　元婴%d/130　真实元婴主战预修%d/%d　当前：%s"%[e.hero_level,e.yuan_level,e.practice_count,e.practice_goal,{"mortal":"凡人","pending":"待飞升","ascended":str(e.source.name),"failed":"本机失败锁定"}.get(e.phase,"未知")]
	if e.phase=="ascended":
		var actual=preload("res://game/ascension_authority.gd").effective_status(p,base)
		if actual.ok:intro.text="人物%d级　元婴%d/%d级　当前真实本机：%s（%d） · 原神力上限%d"%[e.hero_level,e.yuan_level,Yuan.level_cap(p,base),actual.source.name,actual.rank,actual.source.gp_limit]
	var lines=PackedStringArray()
	lines.append("这是明确本机补充的晋升路线，不等于完成原全部修真任务；正式九阵挑战与普通无奖预演完全分开。默认败战可重试，途中离开不授资格。")
	lines.append("原GodLevelType：晋升原仙阶 %d / %s，原GP上限%d，原灵气回复列%d（单位未证）。初飞原上限，实际神力依当前真实仙阶收支；不赠。"%[e.source.rank,e.source.name,e.source.gp_limit,e.source.raw_recovery])
	lines.append("每场实际雷击采用当前已有九阵独立规则、队伍身份与原人数；没有原地图/多部件/雷电时不借其他法术称原。本机替代模式明确不是天兵天王；药物、捕捉、普通/任务奖励关闭。")
	if e.phase=="mortal":
		if e.eligible:
			var result=plan.prepare(base)
			original.disabled=not plan.verified_rosters.has("original")
			replace.disabled=not e.config.allow_substitute or not plan.verified_rosters.has("practice")
			lines.append("本机配置：波间%s，雷击基数%s，失败后%s。"%[str(plan.cfg.get("between_waves","未知")),str(plan.cfg.get("lightning_basis","未知")),"可重新挑战" if e.config.retry_on_defeat else "失败后记本机锁定"])
			for mode in plan.verified_rosters:
				var names=[];for row in plan.verified_rosters[mode]:names.append(row.name)
				lines.append(("原候选" if mode=="original" else "原种替代")+"实际模型： "+"/".join(names))
			for why in plan.missing:lines.append(str(why))
			status.text=str(result.message).replace("实际原天劫未开放。","正式原服天劫仍未复刻；本机晋升以实际九战完成。")
		else:status.text=e.reason
	elif e.phase=="pending":
		ascend.disabled=not e.may_ascend;status.text="已真实完成本机九阵并保存待飞升；再次明确确认后写入原仙阶11。"
	elif e.phase=="ascended":
		status.text="已完成本机初飞，禁止重复领取。"
		var more=button_(actions,"更高地仙晋升",func():advanced_requested.emit());more.name="OpenAdvancedImmortal"
	else:status.text="按本机当时败战禁止重试的配置，已锁定；未授飞升资格。资源台可查看独立本机兵解恢复（默认关）。"
	for i in 9:lines.append("%d / 9　雷击 %d%%　真实敌席 %d"%[i+1,Rise.Source.LIGHTNING[i],Rise.slot_count(i)])
	report.text="\n".join(lines)
func ask(mode:String):
	choice=mode
	if mode=="ascend":
		confirmation.title="本机待飞升";confirmation.dialog_text="将真实九阵待飞升转为本机初级地仙下阶（原仙阶11）。不额外赠送当前神力、装备、经验。";confirmation.ok_button_text="确认飞升"
	else:
		confirmation.title="本机晋升挑战";confirmation.dialog_text=("真实原候选九阵。" if mode=="original" else "实际六种原生野怪替代，并非原天兵天王。")+"\n必须连续实际九胜，单独保存待飞升；途中离开没有资格，不发普通奖励。";confirmation.ok_button_text="开始本机九阵"
	confirmation.popup_centered(Vector2i(350,220))
