extends VBoxContainer
## Local flow grounded in official Tianxian flow chart; native battle UI and
## original enemy appearances are separate, not claimed original Tianxian scene.
signal back_requested
signal refresh_requested
signal start_requested
signal later_requested
signal golden_requested
const Rec=preload("res://game/heaven_ascension_record.gd")
const Points=preload("res://game/heaven_points.gd")
const PointDraft=preload("res://app/ascension_point_draft.gd")
var model
var profile:Dictionary
var writer:Callable
var status:Label
var confirm:ConfirmationDialog
var pending={}
var controls={}
func label_(parent:Node,t:String,sz:int=15)->Label:
	var l=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",sz);parent.add_child(l);return l
func button_(parent:Node,t:String,cb:Callable)->Button:
	var b=Button.new();b.text=t;b.custom_minimum_size.y=36;b.pressed.connect(cb);parent.add_child(b);return b
func setup(m,p:Dictionary,w:Callable):
	name="HeavenAscensionPage";model=m;profile=p;writer=w;add_theme_constant_override("separation",8)
	var top=HBoxContainer.new();add_child(top);var title=label_(top,"天仙一阶 · 本机九场晋升",24);title.size_flags_horizontal=SIZE_EXPAND_FILL
	button_(top,"返回资源台",func():back_requested.emit())
	status=label_(self,"原天仙一阶真实原表21、双172；原九场地图与敌阵未证，不冒称官服复刻。")
	confirm=ConfirmationDialog.new();confirm.name="HeavenActionConfirm";add_child(confirm);confirm.confirmed.connect(_commit);confirm.canceled.connect(func():pending={})
	var scroll=ScrollContainer.new();scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(scroll)
	var area=VBoxContainer.new();area.size_flags_horizontal=Control.SIZE_EXPAND_FILL;area.add_theme_constant_override("separation",8);scroll.add_child(area)
	var c=model.context(p)
	if not c.ok:status.text=c.message;return
	label_(area,"当前实际 %s（原%d）  人物 %d / 172　元婴 %d / 172"%( [c.rank.source.name,c.rank.rank,c.hero_level,c.yuan_level]),19)
	label_(area,"前九次真实飞升 → 双172 → 购/兑一件飞升令·天仙 → 真消费一次 → 独立九胜 → 保存待飞升 → 确认原21。原新上限2358、回复列19，现有神力不赠。")
	var icon=model.item_icons.get(Rec.TOKEN,{}).get("texture",null)
	if icon!=null:
		var pic=TextureRect.new();pic.texture=icon;pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;pic.custom_minimum_size=Vector2(54,54);pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;pic.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN;area.add_child(pic)
	else:label_(area,"飞升令原DDS缺源时只显示原物名，不借其它图。")
	if c.rank.rank>=Rec.GRADE:
		label_(area,"已实际获得%s（原%d），保留前次真履历，不重复消费或重发地仙点。"%[c.rank.source.name,c.rank.rank],18)
		if c.rank.rank<29:button_(area,"下一阶天仙晋升",func():later_requested.emit())
		else:
			label_(area,"原天仙九阶已真实完成；原30不存在。")
			button_(area,"金仙 · 本机晋升",func():golden_requested.emit())
		var pt=Points.status(p,model.root_path)
		if not pt.ok:label_(area,pt.message);return
		label_(area,"天仙独立原累计次数 %d/%d、剩%d（不属于地仙20或元婴）"%[pt.spent,pt.limit,pt.remaining],18)
		var draft=PointDraft.new();area.add_child(draft)
		draft.setup(profile,pt,Points.FIELDS,Points.LABEL,"确认天仙独立属性分配","HeavenAllocate",
			func():return Points.status(profile,model.root_path),
			func(delta,old):pending={"op":"points","snapshot":old,"delta":delta,"payment_mode":""};_commit())
		controls=draft.controls
		status.text="下一步：独立天仙次数分配与真实下一阶资格，不重复领取前阶。"
		return
	if not model.cfg.allow_local:
		status.text="严格原链默认关闭。需在本机参数中启用明确九战原种替代；已经真实消费的令、进度与晋升保留。"
		return
	if not c.roster_ready:
		status.text="六种原身体未齐，本页不购买或消耗。可保留合法已购令，待资源实际齐再用。"
		return
	label_(area,"九场独立本机参数：敌人数 "+str(model.cfg.counts)+" / 雷百分比 "+str(model.cfg.lightning)+" / 波间 "+str(model.cfg.between_waves)+"。这些不是原服务器编队或雷击证据。")
	var e=model.token.eligibility(p,model.cfg)
	if not e.ok:status.text=e.message;return
	if not c.state.exists:
		status.text="下一步：选择已证原飞升令交易方式。购入、消耗、挑战、晋升分别确认。";label_(area,"原商城980灵石与独立官网气宗长老等师门200贡献均有证据。原商城贡献列0不等于禁止独立NPC兑换；原地图/完整对话未齐，当前本机等价入口。",18)
		label_(area,"本机参数可选择原双路、原商城、官网师门或明确本机另设价；每次只能购得一个真实令。")
		for mode in Rec.payment_modes(model.cfg):
			var price=Rec.price_for(model.cfg,mode);var ledger=Rec.payment_ledger(p,mode);var balance=int(ledger.get("earned",0))-int(ledger.get("spent",0))
			label_(area,"%s %d / 实际余额%d。"%[Rec.payment_label(mode),price,balance],16)
			var caption="购飞升令（原980灵石）" if mode=="source_spirit" else "师门兑换飞升令（官网200贡献）" if mode=="guide_contribution" else "兑飞升令（本机%d贡献）"%price
			var purchase=button_(area,caption,func():ask("buy","确认扣实际%d%s，购入唯一一件原飞升令并保存付款收据？不领取仙阶。"%[price,Rec.payment_label(mode)],{},mode))
			purchase.name="HeavenBuy_"+mode;var quote=model.token.preview(p,mode,false);purchase.disabled=not quote.ok;purchase.tooltip_text=str(quote.get("message",""))
		return
	var record=c.state.record
	if record.policy!=model.cfg:
		status.text="购得令时的本机参数已变化，恢复原同一参数才能续；既有真实付款/库存不丢。";return
	label_(area,"真实已付款原令；实际 %d %s，原收据序列%s。当前：%s"%[record.purchase.price,Rec.payment_label(str(record.purchase.currency)),str(record.purchase.serial),record.phase])
	match record.phase:
		"token":
			status.text="下一步：使用已付款原天仙飞升令一次（尚未晋升）。"
			var b=button_(area,"使用实际天仙飞升令",func():ask("use","只消耗本次实际购得一件令，确认后才可进入9场本机替代。尚不获资格。"));b.name="HeavenUse"
		"ready":
			status.text="下一步：原令已消费，明确开始九战。失败/离开不授阶。"
			var b=button_(area,"开始独立天仙九战",func():ask("start","使用已消耗的实际资格挑战9场本机原种替代，失败/中途退出不授仙阶，严格无普通奖励。"));b.name="HeavenStart"
		"pending":
			status.text="下一步：九场真实胜已保存，明确确认本轮晋升。"
			var b=button_(area,"确认真实本机天仙晋升",func():ask("ascend","已获并保存真实9胜，确认原天仙一阶21。保持原神力余额/赚取/消耗，新增独立5次数，不重复地仙20。"));b.name="HeavenAscend"
		"failed":status.text="实际失败锁定；原完整转世/雪魄冰晶任务仍缺，不自动升仙。可在资源台查看独立本机兵解恢复（默认关）。"
func ask(op:String,text:String,delta:Dictionary={},mode:String=""):
	pending={"op":op,"snapshot":profile.duplicate(true),"delta":delta.duplicate(true),"payment_mode":mode}
	if op=="start":text+=("\n当前本机败战可重试。" if model.cfg.get("retry_on_defeat",false) else "\n当前配置败战锁定资格，须另走已明确的本机恢复。")
	confirm.title="本机真实天仙操作";confirm.dialog_text=text;confirm.ok_button_text={"buy":"确认交易","use":"确认消耗","start":"开始九战","ascend":"确认晋升","retune":"确认调整"}.get(op,"确认");confirm.popup_centered(Vector2i(400,220))
func _commit():
	if pending.is_empty() or profile!=pending.snapshot or not writer.is_valid():pending={};status.text="确认已过期，未交易。";return
	var q=pending;pending={}
	if q.op=="start":start_requested.emit();return
	var r={}
	match q.op:
		"buy":r=model.buy(profile,str(q.payment_mode))
		"use":r=model.use_token(profile)
		"ascend":r=model.ascend(profile)
		"points":r=Points.preview(profile,model.root_path,q.delta)
	if not r.get("ok",false):status.text=str(r.get("message","原资格不足，未保存。"));return
	var ack=writer.call(r.profile)
	if not ack is Dictionary or not ack.get("ok",false):status.text="实际存档写入失败，原材料、灵石、贡献、配点与资格不变。";return
	profile.clear();profile.merge(r.profile,true)
	status.text=r.message;refresh_requested.emit()
