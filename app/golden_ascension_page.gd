extends "res://app/heaven_ascension_page.gd"
## Official Golden route/requirements and separately identified local substitute;
## original historical NPC art is not fabricated or bundled.
const Gold=preload("res://game/golden_progress_record.gd")
const GoldPoints=preload("res://game/golden_points.gd")
func setup(m,p:Dictionary,w:Callable):
	name="GoldenAscensionPage";model=m;profile=p;writer=w;add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"金仙 · 独立九战晋升",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回天仙",func():back_requested.emit())
	status=label_(self,"官网已核6阶、每次真实九战、双190/192/195/197/199/201；未证原全部编队/地图，默认禁止本机替代。")
	confirm=ConfirmationDialog.new();confirm.name="GoldenActionConfirm";add_child(confirm);confirm.confirmed.connect(_commit)
	var sc=ScrollContainer.new();sc.size_flags_vertical=SIZE_EXPAND_FILL;add_child(sc)
	var area=VBoxContainer.new();area.size_flags_horizontal=SIZE_EXPAND_FILL;area.add_theme_constant_override("separation",8);sc.add_child(area)
	var c=model.context(p)
	if not c.ok:status.text=c.message;return
	label_(area,"当前真实 %s（原%d）"%[c.rank.source.name,c.rank.rank],20)
	if int(c.rank.rank)>=Gold.GRADE:
		var pt=GoldPoints.status(p,model.root_path)
		if not pt.ok:status.text=pt.message;return
		label_(area,"金仙独立累计次数 %d/%d，剩%d（保留原天仙25、地仙20以及元婴点）"%[pt.spent,pt.limit,pt.remaining],18)
		var grid=GridContainer.new();grid.columns=3;area.add_child(grid)
		for k in GoldPoints.FIELDS:
			label_(grid,GoldPoints.LABEL[k]);label_(grid,"已用%d，本机每次+%d"%[int(pt.record.points[k]),int(pt.record.coeff[k])]);var spin=SpinBox.new();spin.min_value=0;spin.max_value=pt.remaining;spin.step=1;grid.add_child(spin);controls[k]=spin
		var give=button_(area,"确认金仙独立属性分配",func():
			var delta=GoldPoints.empty_vector()
			for k in controls:delta[k]=int(controls[k].value)
			ask("points","确认金仙独立配点？不改变原天仙、地仙和元婴点。",delta))
		give.disabled=pt.remaining<=0 or not pt.config.enabled
	if c.get("finished",false):status.text="已经实际完成官网明证金仙六阶。原37–39及40虽有原表残列，但额外资格与完整规则未证，保持严格锁。";return
	var target=int(c.target.rank);var item=Gold.material(target);var item_name=Gold.material_name(target)
	label_(area,"下一真实 %s（原%d） · 人物%d/%d　元婴%d/%d · 新神力上限%d/原回复列%d · 新累计金仙次数%d"%[c.target.name,target,c.hero_level,c.target.hero_req,c.yuan_level,c.target.yuan_req,c.target.gp_limit,c.target.raw_recovery,c.target.golden_points_limit],18)
	label_(area,"首次原2002352有真实商店980灵石与官网师门200贡献可独立选择；后续原2002353只有官网200已证货位，原物表980不推出新商城货位。完整原NPC对话未见，本机独立入口。")
	var icon=model.item_icons.get(item,{}).get("texture",null)
	if icon!=null:
		var pic=TextureRect.new();pic.texture=icon;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.custom_minimum_size=Vector2(54,54);pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.size_flags_horizontal=SIZE_SHRINK_BEGIN;area.add_child(pic)
	else:label_(area,"原%s %s图标缺DDS只显示真实原名，不借图。"%[item,item_name])
	if not model.cfg.allow_local:status.text="严格默认关闭。开发参数 golden_progress 可明确启用本机六原种九战替代；既有付费和真实晋升完整保留。";return
	if not c.roster_ready:status.text="实际六种原身体未齐，不消费新原令或盘。";return
	var e=model.token.eligibility(p,model.cfg)
	if not e.ok:status.text=e.message;return
	label_(area,"后续本机九场敌数 "+str(model.cfg.counts)+" / 雷 "+str(model.cfg.lightning)+" / 波间 "+str(model.cfg.between_waves)+"（非官服原数值）")
	if not c.state.exists:
		for mode in Gold.payment_modes(model.cfg,target):
			var price=Gold.price_for(model.cfg,target,mode);var ledger=Rec.payment_ledger(p,mode);var balance=int(ledger.get("earned",0))-int(ledger.get("spent",0))
			label_(area,"%s：%d / 实际余额%d。"%[Rec.payment_label(mode),price,balance])
			var caption="购金仙飞升令（原980灵石）" if mode=="source_spirit" else "师门兑换%s（官网200贡献）"%item_name
			var b=button_(area,caption,func():ask("buy","确认真实扣%d%s，购本轮唯一%s？不授该阶。"%[price,Rec.payment_label(mode),item_name],{},mode));b.disabled=not model.token.preview(p,mode,false).ok
		return
	var r=c.state.record
	if r.policy!=model.cfg:
		status.text="本轮真实付款时冻结的本机规则不同；保留实际原令/盘。"
		var retry=model.retry_tune(p)
		if retry.ok:button_(area,"确认仅调整未胜金仙九场难度",func():ask("retune",retry.message))
		return
	label_(area,"已实付%d%s购本轮原%s，当前%s。"%[r.purchase.price,Rec.payment_label(r.purchase.currency),item_name,r.phase])
	match r.phase:
		"token":button_(area,"使用本轮实际金仙法宝",func():ask("use","仅扣这次实际支付的原令或盘一次。尚无下一仙阶。"))
		"ready":button_(area,"开始本机金仙九战",func():ask("start","开始独立本机9场真实原种替代。此非原服务器编队，无普通胜奖励。"))
		"pending":button_(area,"确认本轮金仙晋升",func():ask("ascend","九场真实胜保存后确认原%d，保留真GP、已付法宝与所有旧天仙/地仙点。"%target))
		"failed":status.text="已真实失败锁定。原完整转世及三花金丹、潜力等奖励仍缺，不授阶或赠发。可在资源台查看独立本机兵解恢复（默认关）。"
func ask(op:String,text:String,delta:Dictionary={},mode:String=""):
	pending={"op":op,"snapshot":profile.duplicate(true),"delta":delta.duplicate(true),"payment_mode":mode}
	confirm.title="本机真实金仙操作";confirm.dialog_text=text;confirm.ok_button_text="确认";confirm.popup_centered(Vector2i(400,220))
func _commit():
	if pending.get("op") not in ["points","retune"]:super._commit();return
	if pending.is_empty() or profile!=pending.snapshot or not writer.is_valid():pending={};status.text="确认已过期，不写。";return
	var q=pending;pending={};var r=GoldPoints.preview(profile,model.root_path,q.delta) if q.op=="points" else model.retry_tune(profile)
	if not r.get("ok",false):status.text=str(r.get("message","未就绪，不写。"));return
	var ack=writer.call(r.profile)
	if not ack is Dictionary or not ack.get("ok",false):status.text="实际存档写入失败；原付款、点和旧履历不变。";return
	profile.clear();profile.merge(r.profile,true);status.text=r.message;refresh_requested.emit()
