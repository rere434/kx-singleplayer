extends VBoxContainer
## Source-inspired local operations, not a claim of native quest scene/HUD.
signal back_requested
signal refresh_requested
signal heaven_requested
signal fight_requested(kind:String)
const Logic=preload("res://game/local_immortal_progression.gd")
const Points=preload("res://game/immortal_points.gd")
const PointDraft=preload("res://app/ascension_point_draft.gd")
const Source=preload("res://game/immortal_soul_source.gd")
var model
var profile:Dictionary
var writer:Callable
var status:Label
var confirm:ConfirmationDialog
var pending={}
var controls={}
var births
var pool
const Monkey=preload("res://game/ascension_monkey_reward.gd")
func label_(parent:Node,t:String,sz:int=15)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func button_(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=36;b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;b.pressed.connect(cb);parent.add_child(b);return b
func setup(m,p:Dictionary,save_:Callable,births_=null,pool_=null):
	births=births_;pool=pool_
	model=m;profile=p;writer=save_;name="AdvancedImmortalPage";add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"地仙进阶 · 本机妖魂试炼",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回飞升",func():back_requested.emit())
	status=label_(self,"仅本机真实战斗及单次原物品交易；原服务器高级天劫未重建。")
	confirm=ConfirmationDialog.new();confirm.name="AdvancedImmortalConfirm";add_child(confirm)
	confirm.confirmed.connect(_commit);confirm.canceled.connect(func():pending={})
	var e=model.eligibility(p)
	if not e.ok:status.text=e.message;return
	var left=HBoxContainer.new();add_child(left)
	var begin=label_(left,"当前：%s（%d）　原神力上限%d"%[e.source.name,e.rank,e.source.gp_limit],20);begin.size_flags_horizontal=SIZE_EXPAND_FILL
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=SIZE_EXPAND_FILL;scroll.size_flags_horizontal=SIZE_EXPAND_FILL;add_child(scroll)
	var area=VBoxContainer.new();area.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(area);area.add_theme_constant_override("separation",8)
	var complete=bool(e.get("complete",false))
	if complete:
		label_(area,"当前第九地仙履历完整；天仙使用独立真实资格、飞升令与九场替代，不重复授地仙次数。",19)
		var go=button_(area,"天仙 · 本机晋升",func():heaven_requested.emit());go.name="OpenHeavenAscension"
	else:
		label_(area,"下一阶：%s（%d）　人物 %d/%d　元婴 %d/%d"%[e.next.name,e.target,e.hero_level,e.next.hero_req,e.yuan_level,e.next.yuan_req],19)
		label_(area,"真实普通斗法的元婴经验可自然增长至下一原阶要求。原始级别、原属性次数与本机配点增量分开。")
	var point=Points.status(p,model.source.root)
	if point.ok:
		label_(area,"地仙基础属性分配　已用 %d / %d 次，未用 %d（不同于元婴独立点）"%[point.spent,point.limit,point.remaining],18)
		var draft=PointDraft.new();area.add_child(draft)
		draft.setup(profile,point,Points.FIELDS,Points.LABEL,"确认分配仙阶属性","AdvancedImmortalAllocate",
			func():return Points.status(profile,model.source.root),
			func(delta,old):pending={"kind":"points","value":delta,"before":old};_commit())
		controls=draft.controls
	else:label_(area,point.message)
	var monkey=Monkey.preview(p,model.source.root,births,pool)
	if e.rank>=19 or p.has(Monkey.KEY):
		label_(area,"历史高级地仙奖励 · 太上老君领取（本机独立替代）",18)
		var gift=button_(area,"我要领取孙悟空（本机0星）",func():ask("monkey",monkey,monkey.message))
		gift.name="AscensionMonkeyReward";gift.disabled=not monkey.ok;gift.tooltip_text=monkey.message
		label_(area,monkey.message)
	if complete:
		status.text="下一步：当前地仙履历完成，可分配独立余点或查看天仙晋升。";return
	var original=button_(area,"原版妖魂阵/劫星阵（原服务器与原地图缺证，锁定）",func():pass)
	original.disabled=true
	var missing=0;var candidate_count=0
	for row in model.source.report.get("maps",[]):
		if not row.present:missing+=1
	for row in model.source.report.get("candidates",[]):
		if row.model_ok:candidate_count+=1
	var star_count=0
	for row in model.source.report.get("trial_candidates",[]):
		if row.model_ok:star_count+=1
	label_(area,"原地图外键已核%d，缺DMap %d；妖魂候选可渲染 %d/18，星象候选 %d/%d。真原身体如齐可入本机局，不冒原服阵容。"%[model.source.report.maps.size(),missing,candidate_count,star_count,model.source.report.get("trial_candidates",[]).size()])
	if not e.get("local_allowed",false):
		status.text="默认严格原链锁定。若愿意体验独立本机替代，请到开发参数→高级本机地仙试炼，开启「允许真实原种替代」。不会自动改开关。"
		if p.has(Logic.KEY):label_(area,"已保存进行中的本机试炼原样暂停，恢复此前同一配置即可续；已晋升仙阶和属性不丢失。")
		return
	var st=model.state(p,e)
	if not st.ok:
		status.text=st.message
		var retune=model.retry_tune(p)
		if retune.ok:
			button_(area,"确认仅调整未胜渡劫难度",func():ask("retune","retune",retune.message+" 确认保留已耗信物与真实材料，仅更新下一未胜渡劫？"))
		return
	if not st.exists:
		status.text="下一步：明确选择收石阵营。尚未消耗材料；当日/阵营规则仍有效。"
		var line=HBoxContainer.new();area.add_child(line)
		var green=button_(line,"选择绿兽（本机替代）",func():ask("open","green","按原绿魄石一次兑换，当前仅真实原种替代，不是原图/原服怪物。"))
		var blue=button_(line,"选择蓝军（本机替代）",func():ask("open","blue","按原蓝魂石一次兑换，当前仅真实原种替代，不是原图/原服怪物。"))
		green.name="AdvancedGreen";blue.name="AdvancedBlue";green.disabled=not e.qualified;blue.disabled=not e.qualified
		if not e.qualified:status.text="先达到对应真实人物/元婴等级并用完当阶原表分配次数。"
		return
	var r=st.data
	label_(area,"本阶段：%s　原石 %d / %d　"%["绿兽" if r.faction=="green" else "蓝军",st.collected,st.cost],18)
	label_(area,"本机每实际击败敌人得%d石；%s；当前真战收据%d，不发普通战奖励。"%[model.cfg.stones_per_foe,"今日可重复" if model.cfg.repeat_same_day else "默认每日16敌、一阵营",r.collections.size()])
	var act=HBoxContainer.new();area.add_child(act)
	var b:Button
	match r.phase:
		"collect":
			status.text="下一步：继续实际收石 %d/%d。" %[st.collected,st.cost] if st.collected<st.cost else "下一步：交付 %d 个本轮原石兑换材料。"%st.cost
			if st.collected<st.cost:b=button_(act,"开始收石斗法",func():fight_requested.emit("collect"))
			else:b=button_(act,"兑换妖魂材料",func():ask("exchange","exchange","实际支付本阶段%d个同阵营石，换1个%s？"%[st.cost,Source.ITEMS[st.ingredient][0]]))
		"material":
			status.text="下一步：交付本轮实际妖魂材料，换一件原渡劫信物。";b=button_(act,"师门换渡劫信物",func():ask("exchange","master","交付本次材料，换1个%s？"%Source.ITEMS[st.token][0]))
		"token":
			status.text="下一步：消耗本轮唯一实际原信物；这一步尚不授仙阶。";b=button_(act,"使用渡劫信物",func():ask("exchange","use","实际消耗本次信物，进入待渡劫。只消耗一次。"))
		"ready":
			status.text="下一步：已消费真实信物，开始本机高级渡劫。失败/退出不会自动晋升。"
			b=button_(act,"开始高级本机渡劫",func():ask("start_trial","trial","本轮原信物已真实消费；开始实际本机替代渡劫。失败或中途退出不授下一仙阶，不领取普通奖励。"))
		"pending":
			status.text="下一步：已保存真胜，尚未晋升；独立确认实际下一仙阶。";b=button_(act,"确认高级本机飞升",func():ask("exchange","ascend","根据本机实际已获胜和消耗的真实收据，确认升入%s？不赠神力余额。"%e.next.name))
	if b!=null:b.disabled=not e.qualified;b.name="AdvancedImmortalPhaseAction";b.tooltip_text=status.text
	if not e.qualified:status.text="当前真实人物/元婴等级或独立次数未达要求，不能执行。 "+status.text
	var inventory=HBoxContainer.new();inventory.add_theme_constant_override("separation",12);area.add_child(inventory)
	for id in [st.stone,st.ingredient,st.token]:
		var cell=HBoxContainer.new();inventory.add_child(cell)
		var icon=model.item_icons.get(id,{})
		if icon.get("texture")!=null:
			var art=TextureRect.new();art.texture=icon.texture;art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size=Vector2(36,36);cell.add_child(art)
		var count_label=label_(cell,"%s × %d"%[Source.ITEMS[id][0],model.amount(p,id)])
		count_label.tooltip_text="原 ItemMinIcon: "+str(icon.get("rel","未核"))+" / "+str(icon.get("status","原标缺失，文字保留"))
func ask(kind:String,v,msg:String):
	pending={"kind":kind,"value":v,"before":profile.duplicate(true)}
	confirm.title="确认本机独立操作";confirm.dialog_text=msg;confirm.ok_button_text="确认";confirm.popup_centered(Vector2i(400,210))
func _commit():
	var pr=pending;pending={}
	if pr.is_empty() or profile!=pr.before:status.text="状态变化，请重新选择。";return
	if pr.kind=="start_trial":
		fight_requested.emit("trial");return
	var q={}
	match pr.kind:
		"open":q=model.open(profile,pr.value,"practice")
		"points":q=Points.preview(profile,model.source.root,pr.value)
		"exchange":q=model.exchange(profile,pr.value)
		"retune":q=model.retry_tune(profile)
		"monkey":q=Monkey.claim(profile,model.source.root,births,pool,pr.value)
	if not q.get("ok",false):status.text=str(q.get("message","实际操作未通过。"));return
	var written=writer.call(q.profile) if writer.is_valid() else {}
	if not written is Dictionary or not written.get("ok",false):status.text="尚未保存，原状态不变。";return
	profile.clear();profile.merge(q.profile,true)
	status.text=q.message;refresh_requested.emit()
